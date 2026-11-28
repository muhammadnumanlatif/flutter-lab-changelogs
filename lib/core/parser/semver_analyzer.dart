import 'package:pub_semver/pub_semver.dart';

import '../../features/projects/domain/change_category.dart';
import '../../features/projects/domain/release_entry.dart';
import '../../features/projects/domain/upgrade_impact_report.dart';

/// Semantic versioning analysis, risk keyword detection, and upgrade aggregation.
class SemVerAnalyzer {
  const SemVerAnalyzer();

  static final RegExp _breakingPattern = RegExp(
    r'\b(breaking|breaking[\s_-]?change|incompatible|migration required|removed support|dropped support|deprecated)\b',
    caseSensitive: false,
  );

  static final RegExp _securityPattern = RegExp(
    r'\b(cve-\d{4}-\d+|security|vulnerability|exploit|xss|csrf|injection|auth bypass|privilege escalation)\b',
    caseSensitive: false,
  );

  /// Safely parses a version string (e.g. `v1.2.3` or `1.2.3`) into [Version].
  Version? tryParseVersion(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    if (cleaned.isEmpty || cleaned.toLowerCase() == 'unreleased') {
      return null;
    }
    try {
      return Version.parse(cleaned);
    } on FormatException {
      return null;
    }
  }

  /// Classifies the [SemVerBumpType] of [currentVersion], optionally compared
  /// against [previousVersion].
  SemVerBumpType classifyBump(
    String currentVersion, {
    String? previousVersion,
  }) {
    final current = tryParseVersion(currentVersion);
    if (current == null) return SemVerBumpType.unknown;
    if (current.isPreRelease) return SemVerBumpType.prerelease;

    final previous =
        previousVersion != null ? tryParseVersion(previousVersion) : null;
    if (previous != null) {
      if (current.major > previous.major) return SemVerBumpType.major;
      if (current.minor > previous.minor) return SemVerBumpType.minor;
      if (current.patch > previous.patch) return SemVerBumpType.patch;
    }

    if (current.minor == 0 && current.patch == 0) return SemVerBumpType.major;
    if (current.patch == 0) return SemVerBumpType.minor;
    return SemVerBumpType.patch;
  }

  /// Returns `true` if [text] contains breaking-change or deprecation signals.
  bool isBreakingText(String text) => _breakingPattern.hasMatch(text);

  /// Returns `true` if [text] contains security advisory or CVE signals.
  bool isSecurityText(String text) => _securityPattern.hasMatch(text);

  /// Aggregates all changes in [releases] strictly above [fromVersion] and up
  /// to and including [toVersion].
  UpgradeImpactReport generateUpgradeImpact({
    required String projectName,
    required String fromVersion,
    required String toVersion,
    required List<ReleaseEntry> releases,
  }) {
    final fromParsed = tryParseVersion(fromVersion);
    final toParsed = tryParseVersion(toVersion);

    final included = releases.where((release) {
      final v = tryParseVersion(release.version);
      if (v == null || fromParsed == null || toParsed == null) {
        return false;
      }
      return v > fromParsed && v <= toParsed;
    }).toList();

    final grouped = <ChangeCategory, List<ChangeItem>>{};
    final seenDescriptions = <ChangeCategory, Set<String>>{};
    var breakingCount = 0;
    var securityCount = 0;

    for (final release in included) {
      for (final item in release.changes) {
        final seen = seenDescriptions.putIfAbsent(
          item.category,
          () => <String>{},
        );
        final normalized = item.description.trim();
        if (normalized.isEmpty || !seen.add(normalized)) {
          continue;
        }
        grouped.putIfAbsent(item.category, () => <ChangeItem>[]).add(item);
        if (item.isBreaking) breakingCount++;
        if (item.isSecurityRelated) securityCount++;
      }
    }

    return UpgradeImpactReport(
      projectName: projectName,
      fromVersion: fromVersion,
      toVersion: toVersion,
      includedVersionCount: included.length,
      groupedChanges: grouped,
      breakingCount: breakingCount,
      securityCount: securityCount,
    );
  }
}
