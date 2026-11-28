import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lab_changelogs/core/parser/semver_analyzer.dart';
import 'package:flutter_lab_changelogs/features/projects/domain/change_category.dart';
import 'package:flutter_lab_changelogs/features/projects/domain/release_entry.dart';

void main() {
  const analyzer = SemVerAnalyzer();

  group('SemVerAnalyzer', () {
    test('classifies major, minor, patch, and prerelease bumps accurately', () {
      expect(
        analyzer.classifyBump('2.0.0', previousVersion: '1.9.4'),
        SemVerBumpType.major,
      );
      expect(
        analyzer.classifyBump('1.10.0', previousVersion: '1.9.4'),
        SemVerBumpType.minor,
      );
      expect(
        analyzer.classifyBump('1.9.5', previousVersion: '1.9.4'),
        SemVerBumpType.patch,
      );
      expect(
        analyzer.classifyBump('2.0.0-rc.1', previousVersion: '1.9.4'),
        SemVerBumpType.prerelease,
      );
    });

    test('detects breaking and security keywords', () {
      expect(
        analyzer.isBreakingText('BREAKING: Removed legacy v1 endpoint'),
        isTrue,
      );
      expect(
        analyzer.isSecurityText('Fix CVE-2026-1234 XSS vulnerability'),
        isTrue,
      );
      expect(analyzer.isBreakingText('Minor UI spacing tweak'), isFalse);
    });

    test('aggregates multi-version upgrade impact and deduplicates items', () {
      final releases = [
        const ReleaseEntry(
          version: '3.0.0',
          changes: [
            ChangeItem(
              category: ChangeCategory.removed,
              description: 'Removed deprecated v1 client',
              isBreaking: true,
            ),
            ChangeItem(
              category: ChangeCategory.security,
              description: 'Patched CVE-2026-5001',
              isSecurityRelated: true,
            ),
          ],
        ),
        const ReleaseEntry(
          version: '2.2.0',
          changes: [
            ChangeItem(
              category: ChangeCategory.added,
              description: 'Added circuit breaker',
            ),
          ],
        ),
        const ReleaseEntry(
          version: '2.1.0',
          changes: [
            ChangeItem(
              category: ChangeCategory.added,
              description: 'Added circuit breaker',
            ),
            ChangeItem(
              category: ChangeCategory.fixed,
              description: 'Fixed cache TTL',
            ),
          ],
        ),
        const ReleaseEntry(
          version: '2.0.0',
          changes: [
            ChangeItem(
              category: ChangeCategory.added,
              description: 'Initial v2 release',
            ),
          ],
        ),
      ];

      final report = analyzer.generateUpgradeImpact(
        projectName: 'SmartExplorer',
        fromVersion: '2.0.0',
        toVersion: '3.0.0',
        releases: releases,
      );

      expect(report.includedVersionCount, 3);
      expect(report.breakingCount, 1);
      expect(report.securityCount, 1);
      expect(report.groupedChanges[ChangeCategory.added]?.length, 1);
      expect(report.totalChanges, 4);
      expect(report.toMarkdown(), contains('**[BREAKING]**'));
    });
  });
}
