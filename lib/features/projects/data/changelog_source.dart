import '../domain/change_category.dart';
import '../domain/changelog_project.dart';

/// Common contract implemented by Changelogs.md and all free alternative APIs.
abstract class ChangelogSource {
  DataSourceType get sourceType;

  /// Whether this source can handle [query] for the requested [ecosystem].
  bool supports(String query, {String? ecosystem});

  /// Fetches and normalizes a [ChangelogProject], or returns `null` if not found.
  Future<ChangelogProject?> fetchProject(
    String query, {
    String? ecosystem,
    String? githubToken,
  });
}
