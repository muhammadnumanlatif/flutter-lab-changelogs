import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_lab_changelogs/core/network/circuit_breaker.dart';
import 'package:flutter_lab_changelogs/core/network/http_client_factory.dart';
import 'package:flutter_lab_changelogs/core/storage/local_cache_store.dart';
import 'package:flutter_lab_changelogs/features/projects/data/changelogs_md_source.dart';
import 'package:flutter_lab_changelogs/features/projects/data/deps_dev_source.dart';
import 'package:flutter_lab_changelogs/features/projects/data/github_source.dart';
import 'package:flutter_lab_changelogs/features/projects/data/registry_sources.dart';
import 'package:flutter_lab_changelogs/features/projects/data/smart_changelog_repo.dart';
import 'package:flutter_lab_changelogs/features/projects/domain/change_category.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  SmartChangelogRepository buildRepo(MockClient mockClient, CircuitBreaker cb) {
    final httpFactory = HttpClientFactory(client: mockClient);
    return SmartChangelogRepository(
      sources: [
        ChangelogsMdSource(httpClient: httpFactory),
        GitHubSource(httpClient: httpFactory),
        PubDevSource(httpClient: httpFactory),
        NpmSource(httpClient: httpFactory),
        PyPiSource(httpClient: httpFactory),
        DepsDevSource(httpClient: httpFactory),
      ],
      circuitBreaker: cb,
      cacheStore: LocalCacheStore(),
    );
  }

  group('SmartChangelogRepository', () {
    test('switches from failing changelogs.md to GitHub raw CHANGELOG.md',
        () async {
      var changelogsMdCalls = 0;

      final mockClient = MockClient((request) async {
        if (request.url.host == 'changelogs.md') {
          changelogsMdCalls++;
          return http.Response('Service Unavailable', 503);
        }
        if (request.url.host == 'raw.githubusercontent.com' &&
            request.url.path.endsWith('/main/CHANGELOG.md')) {
          return http.Response(
            '## [2.1.0] - 2026-11-20\n### Added\n- Smart fallback support\n',
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final breaker = CircuitBreaker(failureThreshold: 2);
      final repo = buildRepo(mockClient, breaker);

      final project = await repo.fetchProject('flutter-lab/demo');
      expect(project, isNotNull);
      expect(project!.sourceType, DataSourceType.github);
      expect(project.latestVersion, '2.1.0');
      expect(changelogsMdCalls, 1);

      // Second call trips changelogs.md circuit on failure #2.
      final second = await repo.fetchProject(
        'flutter-lab/demo',
        forceRefresh: true,
      );
      expect(second?.sourceType, DataSourceType.github);
      expect(changelogsMdCalls, 2);
      expect(breaker.stateOf(DataSourceType.changelogsMd), CircuitState.open);

      // Third call skips changelogs.md completely while circuit is open.
      await repo.fetchProject('flutter-lab/demo', forceRefresh: true);
      expect(changelogsMdCalls, 2);
    });

    test('switches to pub.dev when changelogs.md fails for Dart package',
        () async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'changelogs.md') {
          return http.Response('Down', 503);
        }
        if (request.url.host == 'pub.dev') {
          return http.Response(
            jsonEncode({
              'name': 'riverpod',
              'latest': {
                'pubspec': {'description': 'Reactive state management'},
              },
              'versions': [
                {'version': '2.5.0', 'published': '2026-10-01T00:00:00Z'},
                {'version': '2.6.1', 'published': '2026-11-15T00:00:00Z'},
              ],
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final repo = buildRepo(mockClient, CircuitBreaker());
      final project = await repo.fetchProject('riverpod', ecosystem: 'pub.dev');

      expect(project, isNotNull);
      expect(project!.sourceType, DataSourceType.pubDev);
      expect(project.latestVersion, '2.6.1');
    });

    test('falls back to local cache when all live providers fail', () async {
      var allowLive = true;
      final mockClient = MockClient((request) async {
        if (allowLive && request.url.host == 'pub.dev') {
          return http.Response(
            jsonEncode({
              'name': 'http',
              'versions': [
                {'version': '1.6.0', 'published': '2026-11-01T00:00:00Z'},
              ],
            }),
            200,
          );
        }
        return http.Response('Offline', 503);
      });

      final repo = buildRepo(mockClient, CircuitBreaker());
      final live = await repo.fetchProject('http', ecosystem: 'pub.dev');
      expect(live?.sourceType, DataSourceType.pubDev);

      allowLive = false;
      final cached = await repo.fetchProject(
        'http',
        ecosystem: 'pub.dev',
        forceRefresh: true,
      );
      expect(cached, isNotNull);
      expect(cached!.sourceType, DataSourceType.localCache);
      expect(cached.latestVersion, '1.6.0');
    });
  });
}
