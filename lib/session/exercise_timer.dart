/// Wall-clock based countdown: survives screen lock and app suspension
/// because remaining time is derived from timestamps, not tick counts.
class ExerciseTimer {
  ExerciseTimer(this.total, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Duration total;
  final DateTime Function() _clock;

  DateTime? _runningSince;
  Duration _accumulated = Duration.zero;

  bool get isRunning => _runningSince != null;

  Duration get elapsed {
    final since = _runningSince;
    final e = since == null
        ? _accumulated
        : _accumulated + _clock().difference(since);
    return e > total ? total : e;
  }

  Duration get remaining => total - elapsed;

  bool get isFinished => elapsed >= total;

  void start() {
    if (isRunning || isFinished) return;
    _runningSince = _clock();
  }

  void pause() {
    final since = _runningSince;
    if (since == null) return;
    _accumulated += _clock().difference(since);
    _runningSince = null;
  }
}
