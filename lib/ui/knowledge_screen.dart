import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_deps.dart';
import 'haptics.dart';
import 'catalog_screen.dart';

class ArticleSource {
  const ArticleSource(this.title, this.url);
  final String title;
  final String url;
}

class Article {
  const Article({
    required this.id,
    required this.title,
    required this.summary,
    required this.sections,
    required this.sources,
    required this.exercises,
  });

  final String id;
  final String title;
  final String summary;
  final List<(String, String)> sections;
  final List<ArticleSource> sources;
  final List<String> exercises;

  factory Article.fromJson(Map<String, dynamic> j) => Article(
    id: j['id'] as String,
    title: j['title'] as String,
    summary: j['summary'] as String,
    sections: [
      for (final s in j['sections'] as List)
        ((s as Map)['h'] as String, s['p'] as String),
    ],
    sources: [
      for (final s in j['sources'] as List)
        ArticleSource((s as Map)['t'] as String, s['u'] as String),
    ],
    exercises: [for (final e in j['exercises'] as List) e as String],
  );

  String get searchText =>
      '$title $summary ${sections.map((s) => '${s.$1} ${s.$2}').join(' ')}'
          .toLowerCase();
}

List<Article> parseArticles(String raw) => [
  for (final a in (jsonDecode(raw) as Map)['articles'] as List)
    Article.fromJson(a as Map<String, dynamic>),
];

Future<List<Article>> loadArticles([AssetBundle? bundle]) async =>
    parseArticles(
      await (bundle ?? rootBundle).loadString('assets/course/articles.json'),
    );

/// «Знания» tab: searchable list of short evidence-based articles.
class KnowledgeView extends StatefulWidget {
  const KnowledgeView({super.key, required this.deps, required this.clock});

  final AppDeps deps;
  final DateTime Function() clock;

  @override
  State<KnowledgeView> createState() => _KnowledgeViewState();
}

class _KnowledgeViewState extends State<KnowledgeView> {
  late final Future<List<Article>> _future = loadArticles();
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Article>>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(child: Text('Не удалось загрузить статьи'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final q = _q.trim().toLowerCase();
        final list = snap.data!
            .where((a) => q.isEmpty || a.searchText.contains(q))
            .toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Поиск по статьям',
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 8),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Ничего не найдено', textAlign: TextAlign.center),
              ),
            for (final a in list)
              PressScale(
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(a.title),
                    subtitle: Text(a.summary),
                    onTap: () {
                      Haptics.tap();
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ArticleScreen(
                            article: a,
                            deps: widget.deps,
                            clock: widget.clock,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class ArticleScreen extends StatelessWidget {
  const ArticleScreen({
    super.key,
    required this.article,
    required this.deps,
    required this.clock,
  });

  final Article article;
  final AppDeps deps;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final exs = [
      for (final id in article.exercises)
        if (deps.course.exercises[id] != null) deps.course.exercises[id]!,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(article.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(article.summary, style: t.titleMedium),
          for (final (h, p) in article.sections) ...[
            const SizedBox(height: 16),
            Semantics(header: true, child: Text(h, style: t.titleSmall)),
            const SizedBox(height: 4),
            Text(p, style: t.bodyLarge),
          ],
          if (exs.isNotEmpty) ...[
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text('Упражнения по теме', style: t.titleMedium),
            ),
            for (final e in exs)
              ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: Text(e.title),
                onTap: () => runSingle(context, deps, e, clock),
              ),
          ],
          if (article.sources.isNotEmpty) ...[
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text('Источники', style: t.titleMedium),
            ),
            for (final s in article.sources)
              ListTile(
                leading: const Icon(Icons.open_in_new),
                title: Text(s.title),
                onTap: () => launchUrl(
                  Uri.parse(s.url),
                  mode: LaunchMode.externalApplication,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Articles that mention [exerciseId] in their «exercises» list.
List<Article> articlesFor(List<Article> all, String exerciseId) => [
  for (final a in all)
    if (a.exercises.contains(exerciseId)) a,
];

Future<List<Article>>? _cachedArticles;

/// «Почитать» links under an exercise; empty when no article mentions it.
class RelatedArticles extends StatelessWidget {
  const RelatedArticles({
    super.key,
    required this.exerciseId,
    required this.deps,
    required this.clock,
    this.articles,
  });

  final String exerciseId;
  final AppDeps deps;
  final DateTime Function() clock;

  /// Injected in tests; defaults to the bundled articles (loaded once).
  final Future<List<Article>>? articles;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Article>>(
      future: articles ?? (_cachedArticles ??= loadArticles()),
      builder: (context, snap) {
        final list = articlesFor(snap.data ?? const [], exerciseId);
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final a in list)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book_outlined),
                title: Text('Почитать: ${a.title}'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ArticleScreen(article: a, deps: deps, clock: clock),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
