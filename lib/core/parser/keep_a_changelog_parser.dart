import '../../features/projects/domain/change_category.dart';
import '../../features/projects/domain/release_entry.dart';
import 'semver_analyzer.dart';

/// Parses Keep a Changelog and non-standard Markdown release notes into
/// normalized [ReleaseEntry] objects.
class KeepAChangelogParser {
  const KeepAChangelogParser({
    SemVerAnalyzer analyzer = const SemVerAnalyzer(),
  }) : _analyzer = analyzer;

  final SemVerAnalyzer _analyzer;

  static final RegExp _versionHeaderRegex = RegExp(
    r'^#{1,2}\s+\[?([^\s\]\)]+)\]?(?:\s*[-–—(]+\s*(\d{4}-\d{2}-\d{2}))?',
  );

  static final RegExp _subHeadingRegex = RegExp(r'^#{3,4}\s+(.+)$');
  static final RegExp _bulletRegex = RegExp(r'^[-*+]\s+(.+)$');

  /// Parses [markdown] into chronologically ordered [ReleaseEntry] items.
  List<ReleaseEntry> parse(String markdown) {
    if (markdown.trim().isEmpty) return const [];

    final lines = markdown.split(RegExp(r'\r?\n'));
    final rawSections = <_RawReleaseSection>[];

    _RawReleaseSection? currentSection;
    ChangeCategory? currentCategory;
    var sectionForcesBreaking = false;

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final headerMatch = _versionHeaderRegex.firstMatch(line);
      if (headerMatch != null) {
        final candidateVersion = headerMatch.group(1)?.trim() ?? '';
        if (_isValidReleaseHeader(candidateVersion)) {
          currentSection = _RawReleaseSection(
            version: candidateVersion.replaceFirst(RegExp(r'^[vV]'), ''),
            releaseDate: _tryParseDate(headerMatch.group(2)),
          );
          rawSections.add(currentSection);
          currentCategory = null;
          sectionForcesBreaking = false;
          currentSection.rawLines.add(rawLine);
          continue;
        }
      }

      if (currentSection == null) continue;
      currentSection.rawLines.add(rawLine);

      final subMatch = _subHeadingRegex.firstMatch(line);
      if (subMatch != null) {
        final headingText = subMatch.group(1)!.trim();
        currentCategory = _mapHeadingToCategory(headingText);
        sectionForcesBreaking = headingText.toLowerCase().contains('breaking');
        continue;
      }

      final bulletMatch = _bulletRegex.firstMatch(line);
      if (bulletMatch != null) {
        final text = bulletMatch.group(1)!.trim();
        if (text.isEmpty) continue;

        final inferredCategory = currentCategory ?? _inferCategoryFromText(text);
        final isBreaking = sectionForcesBreaking ||
            inferredCategory == ChangeCategory.removed ||
            inferredCategory == ChangeCategory.deprecated ||
            _analyzer.isBreakingText(text);
        final isSecurity = inferredCategory == ChangeCategory.security ||
            _analyzer.isSecurityText(text);

        currentSection.changes.add(
          ChangeItem(
            category: inferredCategory,
            description: text,
            isBreaking: isBreaking,
            isSecurityRelated: isSecurity,
          ),
        );
      } else if (currentSection.changes.isNotEmpty &&
          (rawLine.startsWith('  ') || rawLine.startsWith('\t'))) {
        // Append indented continuation lines to the previous bullet item.
        final last = currentSection.changes.removeLast();
        final merged = '${last.description} $line';
        currentSection.changes.add(
          ChangeItem(
            category: last.category,
            description: merged,
            isBreaking: last.isBreaking || _analyzer.isBreakingText(merged),
            isSecurityRelated:
                last.isSecurityRelated || _analyzer.isSecurityText(merged),
          ),
        );
      }
    }

    final results = <ReleaseEntry>[];
    for (var i = 0; i < rawSections.length; i++) {
      final section = rawSections[i];
      final previousVersion =
          i + 1 < rawSections.length ? rawSections[i + 1].version : null;

      results.add(
        ReleaseEntry(
          version: section.version,
          releaseDate: section.releaseDate,
          bumpType: _analyzer.classifyBump(
            section.version,
            previousVersion: previousVersion,
          ),
          changes: List.unmodifiable(section.changes),
          rawMarkdown: section.rawLines.join('\n'),
          hasBreakingChanges: section.changes.any((c) => c.isBreaking),
          hasSecurityFixes: section.changes.any((c) => c.isSecurityRelated),
        ),
      );
    }

    return results;
  }

  bool _isValidReleaseHeader(String candidate) {
    if (candidate.toLowerCase() == 'unreleased') return true;
    return _analyzer.tryParseVersion(candidate) != null;
  }

  DateTime? _tryParseDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return null;
    return DateTime.tryParse(rawDate);
  }

  ChangeCategory _mapHeadingToCategory(String heading) {
    final normalized = heading.trim().toLowerCase();
    if (normalized.contains('add') ||
        normalized.contains('feature') ||
        normalized == 'new') {
      return ChangeCategory.added;
    }
    if (normalized.contains('deprecat')) return ChangeCategory.deprecated;
    if (normalized.contains('remov')) return ChangeCategory.removed;
    if (normalized.contains('fix') || normalized.contains('bug')) {
      return ChangeCategory.fixed;
    }
    if (normalized.contains('secur')) return ChangeCategory.security;
    return ChangeCategory.changed;
  }

  ChangeCategory _inferCategoryFromText(String text) {
    final lower = text.toLowerCase();
    if (lower.startsWith('feat:') || lower.startsWith('add')) {
      return ChangeCategory.added;
    }
    if (lower.startsWith('fix:') || lower.startsWith('fixed ')) {
      return ChangeCategory.fixed;
    }
    if (_analyzer.isSecurityText(text)) {
      return ChangeCategory.security;
    }
    if (lower.startsWith('deprecat')) {
      return ChangeCategory.deprecated;
    }
    if (lower.startsWith('remove') || lower.startsWith('drop')) {
      return ChangeCategory.removed;
    }
    return ChangeCategory.changed;
  }
}

class _RawReleaseSection {
  _RawReleaseSection({
    required this.version,
    required this.releaseDate,
  });

  final String version;
  final DateTime? releaseDate;
  final List<ChangeItem> changes = [];
  final List<String> rawLines = [];
}
