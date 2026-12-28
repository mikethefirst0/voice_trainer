import 'dart:math';

enum Block { breath, voice, diction, speech, articulation, relax }

/// Catalog sections, in display order.
enum Category {
  warmup('Разминка перед речью'),
  relax('Расслабление'),
  posture('Осанка и тело'),
  breath('Дыхание'),
  voice('Голос'),
  articulation('Артикуляция'),
  diction('Дикция'),
  speech('Речь'),
  intonation('Интонация'),
  business('Деловая речь'),
  improv('Импровизация'),
  performance('Выступление');

  const Category(this.label);
  final String label;
}

enum Variant { full, short, silent }

/// Same groups as the Yandex speech test report, so manual entry maps 1:1.
enum SoundGroup {
  bilabial('Губно-губные: П, Б, М'),
  labiodental('Губно-зубные: Ф, В'),
  dental('Язычно-зубные: Т, Д, С, З, Ц, Н'),
  alveolar('Р и Л'),
  hushing('Шипящие: Ш, Ж, Ч, Щ'),
  palatal('Звук Й'),
  velar('Заднеязычные: К, Г, Х'),
  clusters('Сочетания согласных');

  const SoundGroup(this.label);
  final String label;
}

class Drill {
  const Drill(this.text, this.group);

  factory Drill.fromJson(Map<String, dynamic> j) {
    final g = j['group'] as String?;
    return Drill(
      j['text'] as String,
      g == null ? null : SoundGroup.values.byName(g),
    );
  }

  final String text;

  /// Null means general material, not targeted at one group.
  final SoundGroup? group;
}

/// FR-5.2: ~60% of drills from the user's groups, the rest general/other.
/// Falls back to whatever is available when one pool is short.
List<Drill> selectDrills(
  List<Drill> all,
  Set<SoundGroup> mine,
  int count,
  Random rnd,
) {
  final targeted =
      all.where((d) => d.group != null && mine.contains(d.group)).toList()
        ..shuffle(rnd);
  final other =
      all.where((d) => d.group == null || !mine.contains(d.group)).toList()
        ..shuffle(rnd);
  final wantTargeted = mine.isEmpty ? 0 : (count * 0.6).round();
  final result = <Drill>[...targeted.take(wantTargeted)];
  result.addAll(other.take(count - result.length));
  if (result.length < count) {
    result.addAll(targeted.skip(wantTargeted).take(count - result.length));
  }
  return result..shuffle(rnd);
}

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
    this.passage,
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
    passage: j['passage'] as String?,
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

  /// Text to read aloud, if the exercise has one.
  final String? passage;

  Category get category {
    if (id.startsWith('improv.') || id == 'speech.improv') {
      return Category.improv;
    }
    if (id.startsWith('perf.')) return Category.performance;
    if (id.startsWith('posture.')) return Category.posture;
    if (id.startsWith('inton.')) return Category.intonation;
    if (id.startsWith('warm.')) return Category.warmup;
    if (id.startsWith('biz.')) return Category.business;
    return switch (block) {
      Block.breath => Category.breath,
      Block.voice => Category.voice,
      Block.diction => Category.diction,
      Block.speech => Category.speech,
      Block.articulation => Category.articulation,
      Block.relax => Category.relax,
    };
  }

  Exercise withDuration(int sec) => Exercise(
    id: id,
    block: block,
    title: title,
    durationSec: sec,
    steps: steps,
    feel: feel,
    commonMistake: commonMistake,
    stopWhen: stopWhen,
    evidence: evidence,
    silent: silent,
    silentAlternative: silentAlternative,
    passage: passage,
  );
}

class CourseTrack {
  const CourseTrack(this.id, this.title, this.lessonIds);

  factory CourseTrack.fromJson(Map<String, dynamic> j) => CourseTrack(
    j['id'] as String,
    j['title'] as String,
    (j['lessons'] as List).cast<int>(),
  );

  final String id;
  final String title;
  final List<int> lessonIds;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.full,
    required this.short,
  });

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
  Course({
    required List<Exercise> exercises,
    required this.lessons,
    this.drills = const [],
    this.extras = const [],
    this.topics = const [],
    this.words = const [],
    List<CourseTrack>? tracks,
  }) : exercises = {for (final e in exercises) e.id: e},
       tracks =
           tracks ??
           [
             CourseTrack('main', 'Курс', [for (final l in lessons) l.id]),
           ];

  factory Course.fromJson(Map<String, dynamic> j) {
    final course = Course(
      exercises: (j['exercises'] as List)
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(),
      lessons: (j['lessons'] as List)
          .map((e) => Lesson.fromJson(e as Map<String, dynamic>))
          .toList(),
      drills: ((j['drills'] as List?) ?? const [])
          .map((e) => Drill.fromJson(e as Map<String, dynamic>))
          .toList(),
      extras: ((j['extras'] as List?) ?? const []).cast<String>(),
      topics: ((j['topics'] as List?) ?? const []).cast<String>(),
      words: ((j['words'] as List?) ?? const []).cast<String>(),
      tracks: (j['courses'] as List?)
          ?.map((e) => CourseTrack.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    course._validate();
    return course;
  }

  final Map<String, Exercise> exercises;
  final List<Lesson> lessons;
  final List<Drill> drills;

  /// Optional exercises outside the course (Should items).
  final List<String> extras;
  final List<String> topics;
  final List<String> words;

  /// Courses in recommended order; defaults to one course with all lessons.
  final List<CourseTrack> tracks;

  List<Lesson> lessonsOf(CourseTrack t) => [
    for (final id in t.lessonIds) lessons.firstWhere((l) => l.id == id),
  ];

  void _validate() {
    for (final l in lessons) {
      for (final id in [...l.full, ...l.short]) {
        if (!exercises.containsKey(id)) {
          throw FormatException(
            'Lesson ${l.id} references unknown exercise $id',
          );
        }
      }
    }
    final lessonIds = {for (final l in lessons) l.id};
    if (lessonIds.length != lessons.length) {
      throw const FormatException('Duplicate lesson id');
    }
    for (final t in tracks) {
      for (final id in t.lessonIds) {
        if (!lessonIds.contains(id)) {
          throw FormatException('Course ${t.id} references unknown lesson $id');
        }
      }
    }
    for (final id in extras) {
      if (!exercises.containsKey(id)) {
        throw FormatException('Unknown extra exercise $id');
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
      if (variant == Variant.silent && !e.silent) {
        e = exercises[e.silentAlternative]!;
      }
      if (variant == Variant.short) e = e.withDuration(shortExerciseSec);
      if (result.isEmpty || result.last.id != e.id) result.add(e);
    }
    return result;
  }
}
