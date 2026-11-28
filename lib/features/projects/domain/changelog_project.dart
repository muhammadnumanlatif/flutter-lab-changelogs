import 'change_category.dart';
import 'release_entry.dart';

/// Normalized open-source project or package with changelog releases and provenance.
class ChangelogProject {
  const ChangelogProject({
    required this.id,
    required this.name,
    required this.ecosystem,
    required this.description,
    required this.releases,
    required this.sourceType,
    required this.fetchedAt,
    this.repositoryUrl,
    this.latestVersion,
  });

  final String id;
  final String name;
  final String ecosystem;
  final String description;
  final List<ReleaseEntry> releases;
  final DataSourceType sourceType;
  final DateTime fetchedAt;
  final String? repositoryUrl;
  final String? latestVersion;

  String get resolvedLatestVersion =>
      latestVersion ?? (releases.isNotEmpty ? releases.first.version : '0.0.0');

  bool get hasAnyBreakingChanges =>
      releases.any((r) => r.hasBreakingChanges);

  bool get hasAnySecurityFixes =>
      releases.any((r) => r.hasSecurityFixes);

  ChangelogProject copyWith({
    List<ReleaseEntry>? releases,
    DataSourceType? sourceType,
    DateTime? fetchedAt,
    String? latestVersion,
  }) {
    return ChangelogProject(
      id: id,
      name: name,
      ecosystem: ecosystem,
      description: description,
      releases: releases ?? this.releases,
      sourceType: sourceType ?? this.sourceType,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      repositoryUrl: repositoryUrl,
      latestVersion: latestVersion ?? this.latestVersion,
    );
  }

  factory ChangelogProject.fromJson(Map<String, dynamic> json) {
    final parsedReleases = (json['releases'] as List<dynamic>? ?? const [])
        .map((e) => ReleaseEntry.fromJson(e as Map<String, dynamic>))
        .toList();

    return ChangelogProject(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      ecosystem: json['ecosystem'] as String? ?? 'github',
      description: json['description'] as String? ?? '',
      releases: parsedReleases,
      sourceType: DataSourceType.fromString(json['sourceType'] as String? ?? ''),
      fetchedAt: DateTime.tryParse(json['fetchedAt'] as String? ?? '') ??
          DateTime.now(),
      repositoryUrl: json['repositoryUrl'] as String?,
      latestVersion: json['latestVersion'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'ecosystem': ecosystem,
        'description': description,
        'releases': releases.map((r) => r.toJson()).toList(),
        'sourceType': sourceType.name,
        'fetchedAt': fetchedAt.toIso8601String(),
        'repositoryUrl': repositoryUrl,
        'latestVersion': latestVersion,
      };
}
