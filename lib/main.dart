import 'package:flutter/material.dart';

import 'content/course_repository.dart';
import 'content/models.dart';
import 'ui/session_flow.dart';

void main() => runApp(const ZvuchiApp());

class ZvuchiApp extends StatelessWidget {
  const ZvuchiApp({super.key, this.course});

  /// Injected in tests; loaded from assets otherwise.
  final Course? course;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Звучи',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: HomeScreen(course: course),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.course});

  final Course? course;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Future<Course> _course =
      widget.course != null ? Future.value(widget.course) : loadCourse();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Сегодня')),
        body: FutureBuilder<Course>(
          future: _course,
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('Не удалось загрузить курс: ${snap.error}'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final course = snap.data!;
            final lesson = course.lessons.first;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(lesson.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => runSession(context, course, lesson, Variant.full),
                  child: const Text('Начать, 10 минут'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => runSession(context, course, lesson, Variant.short),
                  child: const Text('Коротко, 3 минуты'),
                ),
                const SizedBox(height: 24),
                const Text('Не медицинское изделие. При боли — остановитесь.'),
              ],
            );
          },
        ),
      );
}
