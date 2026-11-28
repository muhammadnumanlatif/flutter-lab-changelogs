import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/motion_tokens.dart';
import '../../../core/widgets/rive_state_widgets.dart';
import '../domain/changelog_project.dart';
import 'app_controller.dart';
import 'project_detail_screen.dart';

/// Search and browse tracked projects with automatic free-API provenance badges.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _selectedEcosystem = 'auto';

  static const List<String> _ecosystems = [
    'auto',
    'github',
    'pub.dev',
    'npm',
    'pypi',
    'go',
    'cargo',
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) return;
    _debounce = Timer(const Duration(milliseconds: 550), () {
      widget.controller.searchProject(value, ecosystem: _selectedEcosystem);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final projects = widget.controller.projects;

        return RefreshIndicator(
          onRefresh: () async {
            if (_searchController.text.trim().isNotEmpty) {
              await widget.controller.searchProject(
                _searchController.text,
                ecosystem: _selectedEcosystem,
                forceRefresh: true,
              );
            } else if (projects.isNotEmpty) {
              await widget.controller.refreshProject(projects.first);
            }
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: GlassSurface(
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          onSubmitted: (value) => widget.controller.searchProject(
                            value,
                            ecosystem: _selectedEcosystem,
                          ),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Search owner/repo or package (e.g. flutter/flutter)',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                    icon: const Icon(Icons.close),
                                  )
                                : null,
                            border: const OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.all(Radius.circular(12)),
                            ),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _ecosystems.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 6),
                            itemBuilder: (_, index) {
                              final eco = _ecosystems[index];
                              return ChoiceChip(
                                label: Text(eco),
                                selected: _selectedEcosystem == eco,
                                onSelected: (_) =>
                                    setState(() => _selectedEcosystem = eco),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.controller.isChangelogsMdDegraded)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: MaterialBanner(
                      content: const Text(
                        'Changelogs.md is currently degraded or bypassed — '
                        'automatically routing via free alternative APIs.',
                      ),
                      leading: const Icon(Icons.swap_horiz),
                      actions: [
                        TextButton(
                          onPressed: widget.controller.resetCircuits,
                          child: const Text('Retry Primary'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (widget.controller.statusMessage != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Text(
                      widget.controller.statusMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ),
                ),
              if (widget.controller.isLoading && projects.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (projects.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExplorerStateRiveGraphic(
                          isSearching: widget.controller.isLoading,
                        ),
                        const SizedBox(height: 12),
                        const Text('Search any open-source repo or package.'),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: projects.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final project = projects[index];
                      final card = _ProjectCard(
                        project: project,
                        isPinned: widget.controller.watchlistIds
                            .contains(project.id),
                        onTogglePin: () {
                          HapticFeedback.lightImpact();
                          widget.controller.toggleWatchlist(project.id);
                        },
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ProjectDetailScreen(
                                project: project,
                                controller: widget.controller,
                              ),
                            ),
                          );
                        },
                      );

                      if (reduceMotion) return card;
                      return card.animate().fadeIn(
                            duration: MotionTokens.fast,
                            delay: Duration(milliseconds: (index * 40).clamp(0, 240)),
                          );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.isPinned,
    required this.onTogglePin,
    required this.onTap,
  });

  final ChangelogProject project;
  final bool isPinned;
  final VoidCallback onTogglePin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Hero(
                      tag: 'project-title-${project.id}',
                      child: Material(
                        type: MaterialType.transparency,
                        child: Text(
                          project.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: isPinned ? 'Unpin' : 'Pin to Watchlist',
                    onPressed: onTogglePin,
                    icon: RiskShieldRiveBadge(
                      isPinned: isPinned,
                      isBreaking: project.hasAnyBreakingChanges,
                      isSecurity: project.hasAnySecurityFixes,
                      size: 24,
                    ),
                  ),
                ],
              ),
              if (project.description.isNotEmpty) ...[
                Text(
                  project.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(project.ecosystem),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('v${project.resolvedLatestVersion}'),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: ApiHealthRiveOrb(
                      sourceType: project.sourceType,
                      size: 14,
                    ),
                    label: Text(project.sourceType.displayName),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
