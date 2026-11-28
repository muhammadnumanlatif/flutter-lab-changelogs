import 'package:flutter/material.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/circuit_breaker.dart';
import '../../../core/storage/local_cache_store.dart';
import '../../../core/theme/motion_tokens.dart';
import '../../../core/widgets/rive_state_widgets.dart';
import '../../projects/presentation/app_controller.dart';

/// Displays live provider health, routing mode overrides, and flutter-lab.com branding.
class ApiHealthScreen extends StatefulWidget {
  const ApiHealthScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ApiHealthScreen> createState() => _ApiHealthScreenState();
}

class _ApiHealthScreenState extends State<ApiHealthScreen> {
  final TextEditingController _patController = TextEditingController();

  @override
  void dispose() {
    _patController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final snapshots = widget.controller.providerSnapshots;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: MotionTokens.brandDarkSurface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Image.asset(
                      ApiConfig.logoAssetPath,
                      width: 36,
                      height: 36,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ApiConfig.appName,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'Built by ${ApiConfig.authorName}',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ApiHealthRiveOrb(
                      sourceType: widget.controller.activeSource,
                      isScanning: widget.controller.isLoading,
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Routing Mode',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<FetchRoutingMode>(
              initialValue: widget.controller.routingMode,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: FetchRoutingMode.values
                  .map(
                    (mode) => DropdownMenuItem(
                      value: mode,
                      child: Text(mode.label),
                    ),
                  )
                  .toList(),
              onChanged: (mode) {
                if (mode != null) widget.controller.setRoutingMode(mode);
              },
            ),
            const SizedBox(height: 16),
            Text(
              'Free API Providers & Circuit Breakers',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...snapshots.map(
              (snap) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: ApiHealthRiveOrb(
                    sourceType: snap.sourceType,
                    size: 22,
                  ),
                  title: Text(snap.sourceType.displayName),
                  subtitle: Text(
                    'State: ${snap.state.name} • Failures: ${snap.failureCount}'
                    '${snap.lastLatency != null ? ' • ${snap.lastLatency!.inMilliseconds}ms' : ''}',
                  ),
                  trailing: Icon(
                    snap.state == CircuitState.closed
                        ? Icons.check_circle_outline
                        : Icons.pause_circle_outline,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _patController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Optional GitHub PAT (raises rate limit to 5,000/hr)',
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: IconButton(
                  tooltip: 'Save Token',
                  onPressed: () async {
                    await widget.controller.setGithubToken(_patController.text);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('GitHub token updated')),
                      );
                    }
                  },
                  icon: const Icon(Icons.save_outlined),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.controller.resetCircuits,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset Circuits'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.controller.clearCache,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Clear Cache'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
