class TemplateWord {
  final String text;
  final String search;
  final String color;
  const TemplateWord(this.text, {String? search, this.color = '#FFFFFF'})
    : search = search ?? text;
}

class TemplateCategory {
  final String title;
  final String search;
  final List<TemplateWord> words;
  const TemplateCategory(this.title, this.words, {String? search})
    : search = search ?? title;
}

class BoardTemplate {
  final String id;
  final String title;
  final String description;
  final List<TemplateWord> core;
  final List<TemplateCategory> categories;
  const BoardTemplate({
    required this.id,
    required this.title,
    required this.description,
    required this.core,
    required this.categories,
  });
  int get total =>
      core.length + categories.fold(0, (n, c) => n + c.words.length + 1);
  Iterable<String> get searches sync* {
    yield* core.map((w) => w.search);
    for (final category in categories) {
      yield category.search;
      yield* category.words.map((w) => w.search);
    }
  }
}
