enum Block { breath, voice, diction, speech }

enum Variant { full, short, silent }

class Exercise {
  const Exercise({
    required this.id,
    required this.block,
    required this.title,
    required this.durationSec,
    required this.steps,
    required this.feel,
    required this.commonMistake,
    required this.stopWhen,
    required this.evidence,
    required this.silent,
    this.silentAlternative,
  });

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'] as String,
        block: Block.values.byName(j['block'] as String),
        title: j['title'] as String,
        durationSec: j['durationSec'] as int,
        steps: (j['steps'] as List).cast<String>(),
        feel: j['feel'] as String,
        commonMistake: j['commonMistake'] as String,
        stopWhen: j['stopWhen'] as String,
        evidence: j['evidence'] as String,
        silent: j['silent'] as bool,
        silentAlternative: j['silentAlternative'] as String?,
      );

  final String id;
  final Block block;
  final String title;
  final int durationSec;
  final List<String> steps;
  final String feel;
  final String commonMistake;
  final String stopWhen;
  final String evidence;

  /// True if the exercise can be done without using the voice.
  final bool silent;
  final String? silentAlternative;

  Exercise withDuration(int sec) => Exercise(
        id: id, block: block, title: title, durationSec: sec, steps: steps, feel: feel,
        commonMistake: commonMistake, stopWhen: stopWhen, evidence: evidence,
        silent: silent, silentAlternative: silentAlternative,
      );
}

class Lesson {
  const Lesson({required this.id, required this.title, required this.full, required this.short});

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        id: j['id'] as int,
        title: j['title'] as String,
        full: (j['full'] as List).cast<String>(),
        short: (j['short'] as List).cast<String>(),
      );

  final int id;
  final String title;
  final List<String> full;
  final List<String> short;
}

/// Short variant: three exercises of one minute each.
const shortExerciseSec = 60;

class Course {
  Course({required List<Exercise> exercises, required this.lessons})
      : exercises = {for (final e in exercises) e.id: e};

  factory Course.fromJson(Map<String, dynamic> j) {
    final course = Course(
      exercises: (j['exercises'] as List)
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(),
      lessons: (j['lessons'] as List)
          .map((e) => Lesson.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    course._validate();
    return course;
  }

  final Map<String, Exercise> exercises;
  final List<Lesson> lessons;

  void _validate() {
    for (final l in lessons) {
      for (final id in [...l.full, ...l.short]) {
        if (!exercises.containsKey(id)) {
          throw FormatException('Lesson ${l.id} references unknown exercise $id');
        }
      }
    }
    for (final e in exercises.values) {
      final alt = e.silentAlternative;
      if (!e.silent && (alt == null || exercises[alt]?.silent != true)) {
        throw FormatException('Exercise ${e.id} needs a silent alternative');
      }
    }
  }

  /// Exercise sequence for a lesson and variant. In the silent variant
  /// voiced exercises are replaced by their silent alternatives, without
  /// repeating the same exercise twice in a row.
  List<Exercise> plan(Lesson lesson, Variant variant) {
    final ids = variant == Variant.short ? lesson.short : lesson.full;
    final result = <Exercise>[];
    for (final id in ids) {
      var e = exercises[id]!;
      if (variant == Variant.silent && !e.silent) e = exercises[e.silentAlternative]!;
      if (variant == Variant.short) e = e.withDuration(shortExerciseSec);
      if (result.isEmpty || result.last.id != e.id) result.add(e);
    }
    return result;
  }
}
