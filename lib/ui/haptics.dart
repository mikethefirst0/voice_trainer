import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Clear, short haptics mapped to Android HapticFeedbackConstants.
/// Strength follows importance: selection < tap < confirm < success.
abstract final class Haptics {
  /// Chips, tabs, toggles — very frequent, very subtle.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// Ordinary buttons and cards.
  static Future<void> tap() => HapticFeedback.lightImpact();

  /// Starting a session, saving.
  static Future<void> confirm() => HapticFeedback.mediumImpact();

  /// Finished a lesson, timer done.
  static Future<void> success() => HapticFeedback.heavyImpact();
}

/// Springy press feedback: scales down on touch, bounces back on release,
/// with a light haptic tick. Wrap tappable cards and hero elements.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              Haptics.tap();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down && !reduce ? 0.97 : 1,
        duration: Duration(milliseconds: _down ? 90 : 260),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Springy scale for widgets that handle taps themselves (ListTile, Card
/// with InkWell). Uses raw pointer events, so it never steals the gesture.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.scale = 0.97});

  final Widget child;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !reduce ? widget.scale : 1,
        duration: Duration(milliseconds: _down ? 90 : 260),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Star icon that pops with a soft bounce when [selected] flips.
class BouncyStar extends StatefulWidget {
  const BouncyStar({super.key, required this.selected});

  final bool selected;

  @override
  State<BouncyStar> createState() => _BouncyStarState();
}

class _BouncyStarState extends State<BouncyStar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.7,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 20,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.7,
        end: 1.3,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.3,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.elasticOut)),
      weight: 45,
    ),
  ]).animate(_c);

  @override
  void didUpdateWidget(BouncyStar old) {
    super.didUpdateWidget(old);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (old.selected != widget.selected && !reduce) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.selected;
    return ScaleTransition(
      scale: _scale,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        transitionBuilder: (child, a) => RotationTransition(
          turns: Tween(begin: -0.1, end: 0.0).animate(a),
          child: FadeTransition(opacity: a, child: child),
        ),
        child: Icon(
          on ? Icons.star : Icons.star_border,
          key: ValueKey(on),
          color: on ? const Color(0xFFFFB300) : null,
        ),
      ),
    );
  }
}
