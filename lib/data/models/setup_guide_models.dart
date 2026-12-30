/// Structured content of an in-app setup guide. The same objects drive the
/// screens, search, completion status and the PDF, so they never drift apart.
library;

enum GuideLanguage {
  ta('தமிழ்'),
  en('English');

  const GuideLanguage(this.label);

  final String label;

  static GuideLanguage parse(String? name) =>
      GuideLanguage.values.firstWhere((l) => l.name == name, orElse: () => GuideLanguage.ta);
}

/// A text in every guide language.
class GuideText {
  const GuideText({required this.en, required this.ta});

  /// Same text in every language (product names, addresses).
  const GuideText.same(String text)
      : en = text,
        ta = text;

  final String en;
  final String ta;

  String of(GuideLanguage language) => language == GuideLanguage.ta ? ta : en;
}

enum GuideImageKind {
  /// Captured from this application with demo data.
  appScreenshot,

  /// Original drawing; not a screenshot of the real page.
  illustration,
}

class GuideImage {
  const GuideImage(this.asset, this.caption, {this.kind = GuideImageKind.illustration});

  final String asset;
  final GuideText caption;
  final GuideImageKind kind;
}

enum GuideNoteKind { info, tip, warning, security }

class GuideNote {
  const GuideNote(this.kind, this.text);

  final GuideNoteKind kind;
  final GuideText text;
}

/// A value the reader copies into Google Cloud Console.
class GuideCopyValue {
  const GuideCopyValue(this.label, this.value);

  final GuideText label;
  final String value;
}

class GuideLink {
  const GuideLink(this.label, this.url);

  final GuideText label;
  final String url;
}

/// A question and answer, a field explanation, or a problem and its fix.
class GuideTopic {
  const GuideTopic(this.title, this.body);

  final GuideText title;
  final GuideText body;
}

class GuideStep {
  const GuideStep({
    required this.id,
    required this.title,
    required this.summary,
    required this.actions,
    required this.images,
    required this.expected,
    this.path,
    this.mistake,
    this.topics = const [],
    this.notes = const [],
    this.copyValues = const [],
    this.showsOrigins = false,
    this.links = const [],
  });

  /// Stable key for saved progress.
  final String id;
  final GuideText title;
  final GuideText summary;

  /// Menu path, e.g. `Google Auth Platform > Branding`.
  final String? path;
  final List<GuideText> actions;
  final List<GuideImage> images;

  /// Extra details shown as expandable rows.
  final List<GuideTopic> topics;
  final List<GuideNote> notes;
  final List<GuideCopyValue> copyValues;

  /// Also list the app's web addresses (Authorized JavaScript origins).
  final bool showsOrigins;
  final GuideText expected;
  final GuideText? mistake;
  final List<GuideLink> links;

  Iterable<GuideText> get _texts sync* {
    yield title;
    yield summary;
    yield* actions;
    for (final t in topics) {
      yield t.title;
      yield t.body;
    }
    for (final n in notes) {
      yield n.text;
    }
    yield expected;
    if (mistake != null) yield mistake!;
    for (final i in images) {
      yield i.caption;
    }
  }

  /// Searches both languages, so English terms are found in the Tamil guide.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return (path ?? '').toLowerCase().contains(q) ||
        copyValues.any((v) => v.value.toLowerCase().contains(q)) ||
        _texts.any((t) => t.en.toLowerCase().contains(q) || t.ta.toLowerCase().contains(q));
  }

  int get wordCount =>
      _texts.fold(0, (sum, t) => sum + t.en.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length);
}

class GuideSection {
  const GuideSection({
    required this.id,
    required this.title,
    required this.audience,
    required this.description,
    required this.steps,
    this.adminOnly = false,
  });

  final String id;
  final GuideText title;
  final GuideText audience;
  final GuideText description;
  final List<GuideStep> steps;
  final bool adminOnly;

  /// Reading time at 150 words a minute, plus a little for each picture.
  int get minutes {
    final words = steps.fold(0, (sum, s) => sum + s.wordCount);
    final images = steps.fold(0, (sum, s) => sum + s.images.length);
    return (words / 150 + images * 0.1).ceil();
  }
}

class SetupGuide {
  const SetupGuide({
    required this.title,
    required this.description,
    required this.userSection,
    required this.adminSection,
    required this.faq,
    required this.troubleshooting,
    required this.checklist,
    required this.links,
  });

  final GuideText title;
  final GuideText description;
  final GuideSection userSection;
  final GuideSection adminSection;
  final List<GuideTopic> faq;
  final List<GuideTopic> troubleshooting;
  final List<GuideText> checklist;
  final List<GuideLink> links;

  /// In the order they are done: first-time setup, then everyday use.
  List<GuideSection> sections({required bool includeAdmin}) => [if (includeAdmin) adminSection, userSection];
}

bool guideTopicMatches(GuideTopic topic, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  return [topic.title, topic.body].any((t) => t.en.toLowerCase().contains(q) || t.ta.toLowerCase().contains(q));
}
