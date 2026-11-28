/// Standardized Keep a Changelog categories.
enum ChangeCategory {
  added('Added'),
  changed('Changed'),
  deprecated('Deprecated'),
  removed('Removed'),
  fixed('Fixed'),
  security('Security');

  const ChangeCategory(this.label);

  /// Human-readable category heading.
  final String label;

  static ChangeCategory fromString(String value) {
    final normalized = value.trim().toLowerCase();
    return ChangeCategory.values.firstWhere(
      (c) => c.name == normalized || c.label.toLowerCase() == normalized,
      orElse: () => ChangeCategory.changed,
    );
  }
}

/// Origin of the fetched changelog payload for live provenance display.
enum DataSourceType {
  changelogsMd('Changelogs.md', isLive: true),
  github('GitHub', isLive: true),
  depsDev('deps.dev', isLive: true),
  pubDev('pub.dev', isLive: true),
  npm('npm Registry', isLive: true),
  pypi('PyPI', isLive: true),
  localCache('Offline Cache', isLive: false),
  bundledSeed('Bundled Seed', isLive: false);

  const DataSourceType(this.displayName, {required this.isLive});

  final String displayName;
  final bool isLive;

  static DataSourceType fromString(String value) {
    return DataSourceType.values.firstWhere(
      (s) => s.name == value,
      orElse: () => DataSourceType.bundledSeed,
    );
  }
}

/// Semantic versioning bump classification.
enum SemVerBumpType {
  major('Major'),
  minor('Minor'),
  patch('Patch'),
  prerelease('Pre-release'),
  unknown('Release');

  const SemVerBumpType(this.label);

  final String label;
}

/// A single bullet item within a release entry.
class ChangeItem {
  const ChangeItem({
    required this.category,
    required this.description,
    this.isBreaking = false,
    this.isSecurityRelated = false,
  });

  final ChangeCategory category;
  final String description;
  final bool isBreaking;
  final bool isSecurityRelated;

  factory ChangeItem.fromJson(Map<String, dynamic> json) {
    return ChangeItem(
      category: ChangeCategory.fromString(json['category'] as String? ?? ''),
      description: json['description'] as String? ?? '',
      isBreaking: json['isBreaking'] as bool? ?? false,
      isSecurityRelated: json['isSecurityRelated'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'category': category.name,
        'description': description,
        'isBreaking': isBreaking,
        'isSecurityRelated': isSecurityRelated,
      };
}
