import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../../core/theme/motion_tokens.dart';
import '../../../core/widgets/rive_state_widgets.dart';
import '../domain/change_category.dart';
import '../domain/changelog_project.dart';
import '../domain/release_entry.dart';
import 'app_controller.dart';
import 'upgrade_impact_sheet.dart';

enum ReleaseFilter {
  all('All'),
  breaking('Breaking'),
  security('Security'),
  added('Added'),
  fixed('Fixed');

  const ReleaseFilter(this.label);

  final String label;
}

/// Chronological release timeline with category filtering and Upgrade Impact trigger.
class ProjectDetailScreen extends StatefulWidget {
  const ProjectDetailScreen({
    super.key,
    required this.project,
    required this.controller,
  });

  final ChangelogProject project;
  final AppController controller;

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen> {
  ReleaseFilter _filter = ReleaseFilter.all;

  List<ReleaseEntry> get _filteredReleases {
    final releases = widget.project.releases;
    switch (_filter) {
      case ReleaseFilter.all:
        return releases;
      case ReleaseFilter.breaking:
        return releases.where((r) => r.hasBreakingChanges).toList();
      case ReleaseFilter.security:
        return releases.where((r) => r.hasSecurityFixes).toList();
      case ReleaseFilter.added:
        return releases
            .where((r) => r.changes.any((c) => c.category == ChangeCategory.added))
            .toList();
      case ReleaseFilter.fixed:
        return releases
            .where((r) => r.changes.any((c) => c.category == ChangeCategory.fixed))
            .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final isPinned =
            widget.controller.watchlistIds.contains(widget.project.id);
        final filtered = _filteredReleases;
        final animDuration =
            MotionTokens.resolveDuration(context, MotionTokens.standard);

        return Scaffold(
          appBar: AppBar(
            title: Hero(
              tag: 'project-title-${widget.project.id}',
              child: Material(
                type: MaterialType.transparency,
                child: Text(
                  widget.project.name,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            actions: [
              IconButton(
                tooltip: isPinned ? 'Remove from Watchlist' : 'Pin to Watchlist',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  widget.controller.toggleWatchlist(widget.project.id);
                },
                icon: RiskShieldRiveBadge(
                  isPinned: isPinned,
                  isBreaking: widget.project.hasAnyBreakingChanges,
                  isSecurity: widget.project.hasAnySecurityFixes,
                ),
              ),
            ],
          ),
          floatingActionButton: widget.project.releases.length > 1
              ? FloatingActionButton.extended(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => UpgradeImpactSheet(
                        project: widget.project,
                        controller: widget.controller,
                      ),
                    );
                  },
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('Compare Versions'),
                )
              : null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Chip(label: Text(widget.project.ecosystem)),
                    Chip(
                      avatar: ApiHealthRiveOrb(
                        sourceType: widget.project.sourceType,
                        size: 16,
                      ),
                      label: Text(widget.project.sourceType.displayName),
                    ),
                    Chip(
                      label: Text('Latest v${widget.project.resolvedLatestVersion}'),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: ReleaseFilter.values.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final f = ReleaseFilter.values[index];
                    return FilterChip(
                      label: Text(f.label),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    );
                  },
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: animDuration,
                  child: filtered.isEmpty
                      ? Center(
                          key: ValueKey(_filter),
                          child: Text(
                            'No releases match "${_filter.label}".',
                          ),
                        )
                      : ListView.builder(
                          key: ValueKey(_filter),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) =>
                              _ReleaseCard(release: filtered[index]),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.release});

  final ReleaseEntry release;

  @override
  Widget build(BuildContext context) {
    final dateText = release.releaseDate != null
        ? '${release.releaseDate!.year}-${release.releaseDate!.month.toString().padLeft(2, '0')}-${release.releaseDate!.day.toString().padLeft(2, '0')}'
        : 'Undated';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'v${release.version}',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Text(
                  '• $dateText • ${release.bumpType.label}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const Spacer(),
                if (release.hasBreakingChanges || release.hasSecurityFixes)
                  RiskShieldRiveBadge(
                    isBreaking: release.hasBreakingChanges,
                    isSecurity: release.hasSecurityFixes,
                    size: 22,
                  ),
              ],
            ),
            const Divider(height: 16),
            if (release.changes.isEmpty && release.rawMarkdown.isNotEmpty)
              MarkdownBody(data: release.rawMarkdown)
            else
              ...release.groupedChanges.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key.label,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      const SizedBox(height: 4),
                      ...entry.value.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• '),
                              Expanded(child: Text(item.description)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
