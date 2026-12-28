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
