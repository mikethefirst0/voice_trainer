import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app_deps.dart';
import '../content/models.dart';
import 'extras_screen.dart';
import 'knowledge_screen.dart';
import 'record_panel.dart';
import 'sounds_screens.dart';

/// Block-specific helpers shown under an exercise: drills, prompts, recorder.
/// Shared by course sessions and standalone catalog runs.
Widget exerciseExtra(AppDeps d, Exercise e, DateTime Function() clock) {
  final voice = d.voice;
  final recs = d.recordings;
  if (e.id == 'diction.twisters') {
    return DrillList(
      drills: selectDrills(d.course.drills, d.profile.mySounds, 4, Random()),
    );
  }
  // Improv and performance takes stay out of before/after comparison.
  final improv =
      e.category == Category.improv || e.category == Category.performance;
  final prompt = switch (e.id) {
    'improv.story' => TopicCard(
      topics: d.course.words,
      random: Random(),
      count: 3,
      label: 'Три слова',
      nextLabel: 'Другие слова',
    ),
    _ when improv => TopicCard(topics: d.course.topics, random: Random()),
    _ => null,
  };
  final panel = e.block == Block.speech && voice != null && recs != null
      ? RecordPanel(
          voice: voice,
          pathFor: improv
              ? (now) => recs.newPath(now, prefix: 'imp')
              : recs.newPath,
          clock: clock,
        )
      : null;
  final read = RelatedArticles(exerciseId: e.id, deps: d, clock: clock);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [?prompt, ?panel, read],
  );
}
