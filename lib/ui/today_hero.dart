import 'package:material_ui/material_ui.dart';

import 'haptics.dart';

/// «Сегодня» hero: next lesson on a brand gradient, animated progress ring,
/// streak pill and the main actions. The one "hero moment" of the app.
class TodayHero extends StatelessWidget {
  const TodayHero({
    super.key,
    required this.lessonTitle,
    required this.done,
    required this.total,
    required this.streak,
    required this.hint,
    required this.onFull,
    required this.onShort,
    required this.onQuick,
  });

  final String lessonTitle;
  final int done;
  final int total;
  final int streak;
  final String hint;
  final VoidCallback onFull;
  final VoidCallback onShort;
  final VoidCallback onQuick;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final on = s.onPrimary;
    final value = total == 0 ? 0.0 : done / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [s.primary, Color.lerp(s.primary, s.tertiary, 0.55)!],
            ),
            boxShadow: [
              BoxShadow(
                color: s.primary.withValues(alpha: 0.28),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Следующее занятие',
                          style: t.labelLarge?.copyWith(
                            color: on.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          lessonTitle,
                          style: t.headlineSmall?.copyWith(color: on),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _Ring(value: value, color: on, label: '$done/$total'),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Пройдено $done из $total',
                style: t.bodyMedium?.copyWith(color: on),
              ),
              const SizedBox(height: 6),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  color: on,
                  backgroundColor: on.withValues(alpha: 0.25),
                  semanticsLabel: 'Прогресс курса',
                ),
              ),
              const SizedBox(height: 16),
              PressScale(
                scale: 0.94,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: on,
                    foregroundColor: s.primary,
                  ),
                  onPressed: () {
                    Haptics.confirm();
                    onFull();
                  },
                  child: const Text('Начать, 10 минут'),
                ),
              ),
              const SizedBox(height: 8),
              PressScale(
                scale: 0.94,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: on,
                    side: BorderSide(color: on.withValues(alpha: 0.7)),
                  ),
                  onPressed: () {
                    Haptics.tap();
                    onShort();
                  },
                  child: const Text('Коротко, 3 минуты'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _Flame(active: streak > 0),
                    const SizedBox(width: 12),
                    Expanded(child: Text(hint, style: t.bodyLarge)),
                  ],
                ),
                const SizedBox(height: 12),
                PressScale(
                  scale: 0.94,
                  child: FilledButton.tonalIcon(
                    icon: const Icon(Icons.bolt),
                    onPressed: () {
                      Haptics.confirm();
                      onQuick();
                    },
                    label: const Text('Быстрый старт серии, 3 минуты'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.value, required this.color, required this.label});

  final double value;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 64,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutBack,
        builder: (_, v, _) => Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: v.clamp(0, 1),
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: color.withValues(alpha: 0.25),
            ),
            Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: color, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Streak flame that gently "breathes" when a streak is alive.
class _Flame extends StatefulWidget {
  const _Flame({required this.active});
  final bool active;

  @override
  State<_Flame> createState() => _FlameState();
}

class _FlameState extends State<_Flame> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.active && !reduce) {
      _c.repeat(reverse: true);
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: widget.active
              ? s.tertiaryContainer
              : s.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: ScaleTransition(
          scale: Tween(
            begin: 0.9,
            end: 1.08,
          ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
          child: Icon(
            Icons.local_fire_department,
            color: widget.active ? s.onTertiaryContainer : s.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
