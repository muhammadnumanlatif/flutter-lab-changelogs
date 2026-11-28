import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lab_changelogs/core/parser/keep_a_changelog_parser.dart';
import 'package:flutter_lab_changelogs/features/projects/domain/change_category.dart';

void main() {
  const parser = KeepAChangelogParser();

  group('KeepAChangelogParser', () {
    test('parses standard Keep a Changelog with Unreleased and dated versions',
        () {
      const md = '''
# Changelog

## [Unreleased]
### Added
- Dark mode toggle in settings.

## [2.0.0] - 2026-11-20
### Changed
- BREAKING: Renamed `fetchAll()` to `fetchCatalog()`.
### Security
- Patched CVE-2026-9910 in HTTP header parser.

## [1.1.0] - 2026-10-01
### Fixed
- Resolved null crash on startup.
''';

      final releases = parser.parse(md);
      expect(releases.length, 3);

      expect(releases[0].version, 'Unreleased');
      expect(releases[0].releaseDate, isNull);
      expect(releases[0].changes.single.category, ChangeCategory.added);

      expect(releases[1].version, '2.0.0');
      expect(releases[1].releaseDate, DateTime(2026, 11, 20));
      expect(releases[1].bumpType, SemVerBumpType.major);
      expect(releases[1].hasBreakingChanges, isTrue);
      expect(releases[1].hasSecurityFixes, isTrue);

      expect(releases[2].version, '1.1.0');
      expect(releases[2].bumpType, SemVerBumpType.minor);
    });

    test('handles non-standard headers, missing dates, and bullet inference',
        () {
      const md = '''
# Release Notes
## v1.0.1
* fix: Prevent duplicate cache writes
  when offline mode is active
* feat: Support pub.dev package search
''';

      final releases = parser.parse(md);
      expect(releases.length, 1);
      expect(releases.first.version, '1.0.1');
      expect(releases.first.releaseDate, isNull);
      expect(releases.first.changes.length, 2);
      expect(releases.first.changes[0].category, ChangeCategory.fixed);
      expect(
        releases.first.changes[0].description,
        'fix: Prevent duplicate cache writes when offline mode is active',
      );
      expect(releases.first.changes[1].category, ChangeCategory.added);
    });

    test('returns empty list for empty or non-changelog markdown', () {
      expect(parser.parse(''), isEmpty);
      expect(parser.parse('# Just a README\nSome text here.'), isEmpty);
    });
  });
}
