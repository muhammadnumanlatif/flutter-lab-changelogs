import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/motion_tokens.dart';
import '../../../core/widgets/rive_state_widgets.dart';
import '../domain/change_category.dart';
import '../domain/changelog_project.dart';
import '../domain/upgrade_impact_report.dart';
import 'app_controller.dart';

/// Physics-driven DraggableScrollableSheet summarizing cross-version upgrade impact.
class UpgradeImpactSheet extends StatefulWidget {
  const UpgradeImpactSheet({
    super.key,
    required this.project,
    required this.controller,
  });

  final ChangelogProject project;
  final AppController controller;

  @override
  State<UpgradeImpactSheet> createState() => _UpgradeImpactSheetState();
}

class _UpgradeImpactSheetState extends State<UpgradeImpactSheet> {
  late String _fromVersion;
  late String _toVersion;

  List<String> get _versions =>
      widget.project.releases.map((r) => r.version).toList();

  @override
  void initState() {
    super.initState();
    final versions = _versions;
    _toVersion = versions.isNotEmpty ? versions.first : '0.0.0';
    _fromVersion = versions.length > 1 ? versions.last : _toVersion;
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.controller.buildUpgradeImpact(
      project: widget.project,
      fromVersion: _fromVersion,
      toVersion: _toVersion,
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            GlassSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      RiskShieldRiveBadge(
                        isBreaking: report.breakingCount > 0,
                        isSecurity: report.securityCount > 0,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Upgrade Impact: ${widget.project.name}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _VersionDropdown(
                          label: 'From',
                          value: _fromVersion,
                          versions: _versions,
                          onChanged: (v) => setState(() => _fromVersion = v),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward),
                      ),
                      Expanded(
                        child: _VersionDropdown(
                          label: 'To',
                          value: _toVersion,
                          versions: _versions,
                          onChanged: (v) => setState(() => _toVersion = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _AnimatedCounter(
                        label: 'Releases',
                        target: report.includedVersionCount,
                      ),
                      _AnimatedCounter(
                        label: 'Breaking',
                        target: report.breakingCount,
                        highlightColor:
                            report.breakingCount > 0 ? Colors.orange : null,
                      ),
                      _AnimatedCounter(
                        label: 'Security',
                        target: report.securityCount,
                        highlightColor: report.securityCount > 0
                            ? Theme.of(context).colorScheme.error
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: report.toMarkdown()),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Upgrade Markdown copied'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copy Markdown'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Share.share(report.toMarkdown()),
                    icon: const Icon(Icons.ios_share, size: 18),
                    label: const Text('Share Digest'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (report.totalChanges == 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Select an older "From" version to compare intermediate changes.',
                  ),
                ),
              )
            else
              ..._buildCategorySections(context, report),
          ],
        );
      },
    );
  }

  List<Widget> _buildCategorySections(
    BuildContext context,
    UpgradeImpactReport report,
  ) {
    final widgets = <Widget>[];
    for (final category in ChangeCategory.values) {
      final items = report.groupedChanges[category];
      if (items == null || items.isEmpty) continue;
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 6),
          child: Text(
            '${category.label} (${items.length})',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      );
      for (final item in items) {
        widgets.add(
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              item.isBreaking
                  ? Icons.warning_amber_rounded
                  : item.isSecurityRelated
                      ? Icons.shield_outlined
                      : Icons.circle,
              size: item.isBreaking || item.isSecurityRelated ? 18 : 8,
              color: item.isSecurityRelated
                  ? Theme.of(context).colorScheme.error
                  : item.isBreaking
                      ? Colors.orange
                      : Theme.of(context).colorScheme.primary,
            ),
            title: Text(item.description),
          ),
        );
      }
    }
    return widgets;
  }
}

class _VersionDropdown extends StatelessWidget {
  const _VersionDropdown({
    required this.label,
    required this.value,
    required this.versions,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> versions;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: versions.contains(value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      items: versions
          .map((v) => DropdownMenuItem(value: v, child: Text('v$v')))
          .toList(),
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }
}

class _AnimatedCounter extends StatelessWidget {
  const _AnimatedCounter({
    required this.label,
    required this.target,
    this.highlightColor,
  });

  final String label;
  final int target;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final duration =
        MotionTokens.resolveDuration(context, MotionTokens.emphasized);

    return Column(
      children: [
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: target),
          duration: duration,
          builder: (_, value, __) => Text(
            '$value',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: highlightColor,
                ),
          ),
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
