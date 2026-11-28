import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart' hide Image;

import '../../features/projects/domain/change_category.dart';
import '../theme/motion_tokens.dart';

/// Frosted-glass container used for floating headers and summary cards.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 16,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = Theme.of(context).colorScheme.surface.withValues(
          alpha: isDark
              ? MotionTokens.darkGlassOpacity
              : MotionTokens.lightGlassOpacity,
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: MotionTokens.glassBlurSigma,
          sigmaY: MotionTokens.glassBlurSigma,
        ),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: Theme.of(context)
                  .colorScheme
                  .outlineVariant
                  .withValues(alpha: 0.45),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Manages Rive state-machine loading with automatic pure-Flutter fallback
/// when `.riv` assets are not bundled or OS Reduce Motion is enabled.
class RiveStateController extends StatefulWidget {
  const RiveStateController({
    super.key,
    required this.assetPath,
    required this.stateMachineName,
    required this.size,
    required this.fallbackBuilder,
    this.onInitInputs,
  });

  final String assetPath;
  final String stateMachineName;
  final double size;
  final Widget Function(BuildContext context, bool reduceMotion) fallbackBuilder;
  final void Function(StateMachineController controller)? onInitInputs;

  @override
  State<RiveStateController> createState() => _RiveStateControllerState();
}

class _RiveStateControllerState extends State<RiveStateController> {
  bool _hasRiveAsset = false;

  @override
  void initState() {
    super.initState();
    _probeAsset();
  }

  Future<void> _probeAsset() async {
    try {
      await rootBundle.load(widget.assetPath);
      if (mounted) {
        setState(() => _hasRiveAsset = true);
      }
    } catch (_) {
      // Gracefully use pure-Flutter animated fallback until .riv is bundled.
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (!_hasRiveAsset || reduceMotion) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: widget.fallbackBuilder(context, reduceMotion),
      );
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RiveAnimation.asset(
        widget.assetPath,
        stateMachines: [widget.stateMachineName],
        fit: BoxFit.contain,
        onInit: (artboard) {
          final controller = StateMachineController.fromArtboard(
            artboard,
            widget.stateMachineName,
          );
          if (controller != null) {
            artboard.addController(controller);
            widget.onInitInputs?.call(controller);
          }
        },
      ),
    );
  }
}

/// Interactive Rive orb reflecting live API provider status and scanning state.
class ApiHealthRiveOrb extends StatefulWidget {
  const ApiHealthRiveOrb({
    super.key,
    required this.sourceType,
    this.isScanning = false,
    this.size = 24,
  });

  final DataSourceType sourceType;
  final bool isScanning;
  final double size;

  @override
  State<ApiHealthRiveOrb> createState() => _ApiHealthRiveOrbState();
}

class _ApiHealthRiveOrbState extends State<ApiHealthRiveOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  SMINumber? _statusInput;
  SMIBool? _scanningInput;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  int get _statusValue {
    if (widget.sourceType == DataSourceType.changelogsMd) return 0;
    if (widget.sourceType.isLive) return 1;
    return 2;
  }

  Color get _statusColor {
    switch (_statusValue) {
      case 0:
        return const Color(0xFF10B981);
      case 1:
        return Colors.amber;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  void didUpdateWidget(covariant ApiHealthRiveOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    _statusInput?.value = _statusValue.toDouble();
    _scanningInput?.value = widget.isScanning;
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RiveStateController(
      assetPath: 'assets/animations/api_health_rig.riv',
      stateMachineName: 'ApiHealthMachine',
      size: widget.size,
      onInitInputs: (controller) {
        _statusInput = controller.findInput<double>('status') as SMINumber?;
        _scanningInput = controller.findInput<bool>('isScanning') as SMIBool?;
        _statusInput?.value = _statusValue.toDouble();
        _scanningInput?.value = widget.isScanning;
      },
      fallbackBuilder: (context, reduceMotion) {
        if (reduceMotion) {
          return CustomPaint(
            painter: _OrbPainter(color: _statusColor, progress: 0.4),
          );
        }
        return AnimatedBuilder(
          animation: _pulseController,
          builder: (_, __) => CustomPaint(
            painter: _OrbPainter(
              color: _statusColor,
              progress: widget.isScanning
                  ? _pulseController.value
                  : _pulseController.value * 0.5,
            ),
          ),
        );
      },
    );
  }
}

class _OrbPainter extends CustomPainter {
  const _OrbPainter({required this.color, required this.progress});

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerRadius = (size.shortestSide / 2) * (0.72 + progress * 0.28);
    final innerRadius = size.shortestSide * 0.28;

    final haloPaint = Paint()
      ..color = color.withValues(alpha: 0.25 + (1 - progress) * 0.15);
    canvas.drawCircle(center, outerRadius, haloPaint);

    final corePaint = Paint()..color = color;
    canvas.drawCircle(center, innerRadius, corePaint);
  }

  @override
  bool shouldRepaint(covariant _OrbPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progress != progress;
}

/// Interactive Rive shield/pin rig for Breaking, Security, and Watchlist states.
class RiskShieldRiveBadge extends StatelessWidget {
  const RiskShieldRiveBadge({
    super.key,
    this.isBreaking = false,
    this.isSecurity = false,
    this.isPinned = false,
    this.size = 28,
  });

  final bool isBreaking;
  final bool isSecurity;
  final bool isPinned;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = isSecurity
        ? Theme.of(context).colorScheme.error
        : isBreaking
            ? Colors.orange
            : isPinned
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline;

    return RiveStateController(
      assetPath: 'assets/animations/risk_shield_rig.riv',
      stateMachineName: 'RiskShieldMachine',
      size: size,
      onInitInputs: (controller) {
        (controller.findInput<bool>('isBreaking') as SMIBool?)?.value =
            isBreaking;
        (controller.findInput<bool>('isSecurity') as SMIBool?)?.value =
            isSecurity;
        (controller.findInput<bool>('isPinned') as SMIBool?)?.value = isPinned;
      },
      fallbackBuilder: (context, reduceMotion) {
        final icon = isSecurity
            ? Icons.verified_user
            : isBreaking
                ? Icons.warning_amber_rounded
                : isPinned
                    ? Icons.bookmark
                    : Icons.bookmark_border;
        return AnimatedScale(
          scale: isPinned || isBreaking || isSecurity ? 1.05 : 1.0,
          duration: MotionTokens.resolveDuration(context, MotionTokens.fast),
          curve: MotionTokens.standardCurve,
          child: Icon(icon, size: size * 0.85, color: color),
        );
      },
    );
  }
}

/// Interactive Rive graphic for empty/offline Explore and Watchlist states.
class ExplorerStateRiveGraphic extends StatefulWidget {
  const ExplorerStateRiveGraphic({
    super.key,
    this.isOffline = false,
    this.isSearching = false,
    this.size = 96,
  });

  final bool isOffline;
  final bool isSearching;
  final double size;

  @override
  State<ExplorerStateRiveGraphic> createState() =>
      _ExplorerStateRiveGraphicState();
}

class _ExplorerStateRiveGraphicState extends State<ExplorerStateRiveGraphic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isOffline
        ? Theme.of(context).colorScheme.secondary
        : Theme.of(context).colorScheme.primary;

    return RiveStateController(
      assetPath: 'assets/animations/explorer_state_rig.riv',
      stateMachineName: 'ExplorerStateMachine',
      size: widget.size,
      onInitInputs: (controller) {
        (controller.findInput<bool>('isOffline') as SMIBool?)?.value =
            widget.isOffline;
        (controller.findInput<bool>('isSearching') as SMIBool?)?.value =
            widget.isSearching;
      },
      fallbackBuilder: (context, reduceMotion) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (_, __) {
            final angle = reduceMotion ? 0.0 : _controller.value * 2 * math.pi;
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: angle,
                  child: Container(
                    width: widget.size * 0.78,
                    height: widget.size * 0.78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color.withValues(alpha: 0.25),
                        width: 2,
                      ),
                    ),
                  ),
                ),
                Icon(
                  widget.isOffline ? Icons.cloud_off : Icons.travel_explore,
                  size: widget.size * 0.42,
                  color: color,
                ),
              ],
            );
          },
        );
      },
    );
  }
}
