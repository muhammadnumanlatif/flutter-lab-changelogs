import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/rive_state_widgets.dart';
import '../../projects/domain/changelog_project.dart';
import '../../projects/presentation/app_controller.dart';
import '../../projects/presentation/project_detail_screen.dart';

/// Displays pinned repositories/packages with release cadence and risk alerts.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key, required this.controller});

  final AppController controller;

  String _cadenceSummary(ChangelogProject project) {
    final dated = project.releases
        .where((r) => r.releaseDate != null)
        .map((r) => r.releaseDate!)
        .toList();
    if (dated.length < 2) return '${project.releases.length} release(s) tracked';
    dated.sort((a, b) => b.compareTo(a));
    final totalDays = dated.first.difference(dated.last).inDays.abs();
    final avgDays = (totalDays / (dated.length - 1)).round();
    return 'Avg cadence: ~$avgDays days/release';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final pinned = controller.watchlistProjects;

        if (pinned.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ExplorerStateRiveGraphic(isOffline: false),
                  const SizedBox(height: 12),
                  Text(
                    'Your Watchlist is empty',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pin any repository or package from Explore to track '
                    'breaking changes and release cadence.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: pinned.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final project = pinned[index];
            return Card(
              child: ListTile(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProjectDetailScreen(
                        project: project,
                        controller: controller,
                      ),
                    ),
                  );
                },
                leading: RiskShieldRiveBadge(
                  isPinned: true,
                  isBreaking: project.hasAnyBreakingChanges,
                  isSecurity: project.hasAnySecurityFixes,
                ),
                title: Text(
                  '${project.name} (v${project.resolvedLatestVersion})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${project.ecosystem} • ${_cadenceSummary(project)}',
                ),
                trailing: IconButton(
                  tooltip: 'Unpin',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    controller.toggleWatchlist(project.id);
                  },
                  icon: const Icon(Icons.bookmark_remove_outlined),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
