import 'change_category.dart';

/// Aggregated cross-version diff summarizing changes between [fromVersion] and [toVersion].
class UpgradeImpactReport {
  const UpgradeImpactReport({
    required this.projectName,
    required this.fromVersion,
    required this.toVersion,
    required this.includedVersionCount,
    required this.groupedChanges,
    required this.breakingCount,
    required this.securityCount,
  });

  final String projectName;
  final String fromVersion;
  final String toVersion;
  final int includedVersionCount;
  final Map<ChangeCategory, List<ChangeItem>> groupedChanges;
  final int breakingCount;
  final int securityCount;

  int get totalChanges =>
      groupedChanges.values.fold(0, (sum, list) => sum + list.length);

  /// Exports the aggregated upgrade report as clean Keep-a-Changelog Markdown.
  String toMarkdown() {
    final buffer = StringBuffer()
      ..writeln('# Upgrade Impact: $projectName ($fromVersion -> $toVersion)')
      ..writeln(
        'Releases included: $includedVersionCount | '
        'Breaking: $breakingCount | Security: $securityCount',
      )
      ..writeln();

    for (final category in ChangeCategory.values) {
      final items = groupedChanges[category];
      if (items == null || items.isEmpty) continue;
      buffer.writeln('## ${category.label}');
      for (final item in items) {
        final prefix = item.isBreaking ? '**[BREAKING]** ' : '';
        buffer.writeln('- $prefix${item.description}');
      }
      buffer.writeln();
    }
    return buffer.toString().trimRight();
  }
}
