import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/guides/guide_labels.dart';
import '../../../../data/models/setup_guide_models.dart';
import 'guide_controller.dart';

/// Tamil glyphs come from the bundled font, so nothing is downloaded at runtime.
const guideFontFallback = ['YogaGuideTamil'];

/// Applies the guide's font fallback under the app's own theme.
class GuideTheme extends StatelessWidget {
  const GuideTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme.apply(fontFamilyFallback: guideFontFallback);
    final button = WidgetStatePropertyAll(
        (text.labelLarge ?? const TextStyle()).copyWith(fontWeight: FontWeight.w600, fontSize: 14));
    final shape = WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)));
    const padding = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 14));
    return Theme(
      data: theme.copyWith(
        textTheme: text,
        filledButtonTheme: FilledButtonThemeData(style: ButtonStyle(textStyle: button, shape: shape, padding: padding)),
        outlinedButtonTheme:
            OutlinedButtonThemeData(style: ButtonStyle(textStyle: button, shape: shape, padding: padding)),
        textButtonTheme: TextButtonThemeData(style: ButtonStyle(textStyle: button, shape: shape)),
        segmentedButtonTheme: SegmentedButtonThemeData(style: ButtonStyle(textStyle: button)),
      ),
      child: DefaultTextStyle(
        style: (text.bodyMedium ?? const TextStyle()).copyWith(fontSize: 14.5, height: 1.55, color: AppColors.textBody),
        child: child,
      ),
    );
  }
}

class GuideLanguageSwitch extends StatelessWidget {
  const GuideLanguageSwitch({super.key, required this.controller});

  final GuideController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: controller.t(GuideLabels.language),
      child: SegmentedButton<GuideLanguage>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          backgroundColor: Colors.white,
          selectedBackgroundColor: AppTheme.tintedHeaderText(),
          selectedForegroundColor: Colors.white,
          side: BorderSide(color: AppTheme.tintedHeaderText()),
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        segments: [for (final l in GuideLanguage.values) ButtonSegment(value: l, label: Text(l.label))],
        selected: {controller.language},
        onSelectionChanged: (s) => controller.language = s.first,
      ),
    );
  }
}

/// White surface used for every block of the guide.
class GuideCard extends StatelessWidget {
  const GuideCard({super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class GuideHeading extends StatelessWidget {
  const GuideHeading(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            header: true,
            child: Text(text,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class GuideNoteBox extends StatelessWidget {
  const GuideNoteBox({super.key, required this.text, required this.icon, required this.background, required this.color, this.title});

  factory GuideNoteBox.note(GuideNote note, GuideController c) {
    final warning = note.kind == GuideNoteKind.warning || note.kind == GuideNoteKind.security;
    return GuideNoteBox(
      text: c.t(note.text),
      icon: switch (note.kind) {
        GuideNoteKind.info => Icons.info_outline_rounded,
        GuideNoteKind.tip => Icons.lightbulb_outline_rounded,
        GuideNoteKind.warning => Icons.warning_amber_rounded,
        GuideNoteKind.security => Icons.lock_outline_rounded,
      },
      background: warning ? const Color(0xFFFEF3C7) : const Color(0xFFE0F2FE),
      color: warning ? const Color(0xFF7C3A06) : const Color(0xFF075985),
    );
  }

  final String? title;
  final String text;
  final IconData icon;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) Text(title!, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
                Text(text, style: TextStyle(color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Question / field rows that open and close, with one button for all of them.
class GuideTopicList extends StatefulWidget {
  const GuideTopicList({super.key, required this.title, required this.topics, required this.controller});

  final GuideText title;
  final List<GuideTopic> topics;
  final GuideController controller;

  @override
  State<GuideTopicList> createState() => _GuideTopicListState();
}

class _GuideTopicListState extends State<GuideTopicList> {
  final Set<int> _open = {};

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final allOpen = _open.length == widget.topics.length;
    return GuideCard(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GuideHeading(
            c.t(widget.title),
            trailing: TextButton(
              onPressed: () => setState(() {
                allOpen ? _open.clear() : _open.addAll(Iterable.generate(widget.topics.length));
              }),
              child: Text(c.t(allOpen ? GuideLabels.collapseAll : GuideLabels.expandAll)),
            ),
          ),
          for (var i = 0; i < widget.topics.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.divider),
            _row(i, c),
          ],
        ],
      ),
    );
  }

  Widget _row(int i, GuideController c) {
    final open = _open.contains(i);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => open ? _open.remove(i) : _open.add(i)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(c.t(widget.topics[i].title),
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  ),
                  Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        ),
        if (open) Padding(padding: const EdgeInsets.only(bottom: 14, right: 12), child: Text(c.t(widget.topics[i].body))),
      ],
    );
  }
}

class GuideCopyRow extends StatelessWidget {
  const GuideCopyRow({super.key, required this.value, required this.controller});

  final GuideCopyValue value;
  final GuideController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(controller.t(value.label), style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                SelectableText(value.value,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              ],
            ),
          ),
          IconButton(
            tooltip: controller.t(GuideLabels.copy),
            icon: const Icon(Icons.copy_rounded, size: 20),
            onPressed: () async {
              final messenger = ScaffoldMessenger.maybeOf(context);
              await Clipboard.setData(ClipboardData(text: value.value));
              messenger
                ?..hideCurrentSnackBar()
                ..showSnackBar(guideSnackBar('${controller.t(GuideLabels.copied)}: ${value.value}'));
            },
          ),
        ],
      ),
    );
  }
}

SnackBar guideSnackBar(String text, {bool error = false}) => SnackBar(
      content: Text(text, style: const TextStyle(fontFamilyFallback: guideFontFallback)),
      backgroundColor: error ? const Color(0xFFB91C1C) : null,
    );

class GuideLinkRow extends StatelessWidget {
  const GuideLinkRow({super.key, required this.link, required this.controller});

  final GuideLink link;
  final GuideController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          final messenger = ScaffoldMessenger.maybeOf(context);
          var opened = false;
          try {
            opened = await launchUrl(Uri.parse(link.url),
                mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');
          } catch (_) {}
          if (!opened) messenger?.showSnackBar(guideSnackBar(controller.t(GuideLabels.linkFailed), error: true));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              const Icon(Icons.open_in_new_rounded, size: 18, color: AppColors.textMuted),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(controller.t(link.label),
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                    Text(Uri.parse(link.url).host,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
