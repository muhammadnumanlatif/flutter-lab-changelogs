import 'change_category.dart';

/// A single versioned release parsed from Changelogs.md, GitHub, or registry APIs.
class ReleaseEntry {
  const ReleaseEntry({
    required this.version,
    required this.changes,
    this.releaseDate,
    this.bumpType = SemVerBumpType.unknown,
    this.rawMarkdown = '',
    this.hasBreakingChanges = false,
    this.hasSecurityFixes = false,
  });

  final String version;
  final DateTime? releaseDate;
  final SemVerBumpType bumpType;
  final List<ChangeItem> changes;
  final String rawMarkdown;
  final bool hasBreakingChanges;
  final bool hasSecurityFixes;

  /// Groups change items by [ChangeCategory] for UI rendering.
  Map<ChangeCategory, List<ChangeItem>> get groupedChanges {
    final map = <ChangeCategory, List<ChangeItem>>{};
    for (final item in changes) {
      map.putIfAbsent(item.category, () => <ChangeItem>[]).add(item);
    }
    return map;
  }

  factory ReleaseEntry.fromJson(Map<String, dynamic> json) {
    final rawDate = json['releaseDate'] as String?;
    final parsedChanges = (json['changes'] as List<dynamic>? ?? const [])
        .map((e) => ChangeItem.fromJson(e as Map<String, dynamic>))
        .toList();

    return ReleaseEntry(
      version: json['version'] as String? ?? '0.0.0',
      releaseDate: rawDate != null ? DateTime.tryParse(rawDate) : null,
      bumpType: SemVerBumpType.values.firstWhere(
        (b) => b.name == json['bumpType'],
        orElse: () => SemVerBumpType.unknown,
      ),
      changes: parsedChanges,
      rawMarkdown: json['rawMarkdown'] as String? ?? '',
      hasBreakingChanges: json['hasBreakingChanges'] as bool? ??
          parsedChanges.any((c) => c.isBreaking),
      hasSecurityFixes: json['hasSecurityFixes'] as bool? ??
          parsedChanges.any((c) => c.isSecurityRelated),
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'releaseDate': releaseDate?.toIso8601String(),
        'bumpType': bumpType.name,
        'changes': changes.map((c) => c.toJson()).toList(),
        'rawMarkdown': rawMarkdown,
        'hasBreakingChanges': hasBreakingChanges,
        'hasSecurityFixes': hasSecurityFixes,
      };
}
