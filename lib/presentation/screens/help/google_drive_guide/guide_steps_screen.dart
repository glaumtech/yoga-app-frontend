import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/guides/google_drive_guide_content.dart';
import '../../../../data/guides/guide_labels.dart';
import '../../../../data/models/setup_guide_models.dart';
import 'guide_controller.dart';
import 'guide_images.dart';
import 'guide_widgets.dart';

/// One guide section, a step at a time.
class GuideStepsScreen extends StatefulWidget {
  const GuideStepsScreen({super.key, required this.section, required this.controller, this.initialIndex = 0});

  final GuideSection section;
  final GuideController controller;
  final int initialIndex;

  @override
  State<GuideStepsScreen> createState() => _GuideStepsScreenState();
}

class _GuideStepsScreenState extends State<GuideStepsScreen> {
  late int _index = widget.initialIndex;
  final ScrollController _scroll = ScrollController();

  GuideController get c => widget.controller;
  List<GuideStep> get steps => widget.section.steps;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int index) {
    if (index >= steps.length) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _index = index);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => GuideTheme(
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 960;
          final compact = constraints.maxWidth < 600;
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              leading: BackButton(onPressed: () => Navigator.of(context).pop()),
              centerTitle: false,
              title: Text(
                c.t(widget.section.title),
                maxLines: 2,
                style: TextStyle(
                    fontSize: compact ? 14.5 : 18,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontFamilyFallback: guideFontFallback),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: compact
                      ? PopupMenuButton<GuideLanguage>(
                          tooltip: c.t(GuideLabels.language),
                          icon: const Icon(Icons.translate_rounded),
                          onSelected: (l) => c.language = l,
                          itemBuilder: (_) => [
                            for (final l in GuideLanguage.values)
                              CheckedPopupMenuItem(value: l, checked: l == c.language, child: Text(l.label)),
                          ],
                        )
                      : GuideLanguageSwitch(controller: c),
                ),
              ],
            ),
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (wide) SizedBox(width: 310, child: _stepList()),
                Expanded(child: _content(compact)),
              ],
            ),
            bottomNavigationBar: _navigation(compact),
          );
        }),
      ),
    );
  }

  Widget _stepList() {
    return Material(
      color: Colors.white,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (var i = 0; i < steps.length; i++)
            ListTile(
              selected: i == _index,
              selectedTileColor: AppTheme.softTintSurface(),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              horizontalTitleGap: 10,
              leading: _badge(i),
              title: Text(
                c.t(steps[i].title),
                style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: AppColors.textPrimary,
                    fontWeight: i == _index ? FontWeight.w700 : FontWeight.w500),
              ),
              onTap: () => _go(i),
            ),
        ],
      ),
    );
  }

  Widget _badge(int i) {
    final done = c.isDone(steps[i]);
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? const Color(0xFF15803D) : (i == _index ? AppTheme.tintedHeaderText() : AppColors.chipBackground),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
          : Text('${i + 1}',
              style: TextStyle(
                  fontSize: 13,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: i == _index ? Colors.white : AppColors.textSecondary)),
    );
  }

  Widget _content(bool compact) {
    final step = steps[_index];
    final values = [
      ...step.copyValues,
      if (step.showsOrigins)
        for (final o in googleDriveOrigins()) GuideCopyValue(GuideLabels.origin, o),
    ];
    const gap = SizedBox(height: 14);
    return SingleChildScrollView(
      controller: _scroll,
      padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 28, vertical: compact ? 16 : 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            key: ValueKey(step.id),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(c.t(GuideLabels.step(_index + 1, steps.length)),
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.tintedHeaderText())),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (_index + 1) / steps.length,
                  minHeight: 6,
                  backgroundColor: AppColors.border,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 18),
              Semantics(
                header: true,
                child: Text(c.t(step.title),
                    style: TextStyle(
                        fontSize: compact ? 22 : 27,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
              ),
              if (step.path != null) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration:
                        BoxDecoration(color: AppTheme.softTintSurface(), borderRadius: BorderRadius.circular(8)),
                    child: Text(step.path!,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.tintedHeaderText())),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(c.t(step.summary), style: const TextStyle(fontSize: 15.5)),
              const SizedBox(height: 18),
              GuideCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GuideHeading(c.t(GuideLabels.whatToDo)),
                    for (var i = 0; i < step.actions.length; i++) _action(i + 1, c.t(step.actions[i])),
                  ],
                ),
              ),
              gap,
              GuideImageGallery(key: ValueKey('gallery-${step.id}'), images: step.images, controller: c),
              gap,
              if (values.isNotEmpty) ...[
                GuideCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GuideHeading(c.t(GuideLabels.copyThese)),
                      for (final v in values) GuideCopyRow(value: v, controller: c),
                    ],
                  ),
                ),
                gap,
              ],
              if (step.topics.isNotEmpty) ...[
                GuideTopicList(
                    key: ValueKey('topics-${step.id}'),
                    title: GuideLabels.goodToKnow,
                    topics: step.topics,
                    controller: c),
                gap,
              ],
              for (final n in step.notes) GuideNoteBox.note(n, c),
              GuideNoteBox(
                title: c.t(GuideLabels.expected),
                text: c.t(step.expected),
                icon: Icons.check_circle_outline_rounded,
                background: const Color(0xFFDCFCE7),
                color: const Color(0xFF166534),
              ),
              if (step.mistake != null)
                GuideNoteBox(
                  title: c.t(GuideLabels.mistake),
                  text: c.t(step.mistake!),
                  icon: Icons.error_outline_rounded,
                  background: const Color(0xFFFEE2E2),
                  color: const Color(0xFF991B1B),
                ),
              if (step.links.isNotEmpty) ...[
                const SizedBox(height: 4),
                GuideCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GuideHeading(c.t(GuideLabels.official)),
                      for (final l in step.links) GuideLinkRow(link: l, controller: c),
                    ],
                  ),
                ),
              ],
              gap,
              GuideCard(
                padding: EdgeInsets.zero,
                child: CheckboxListTile(
                  key: const ValueKey('guide-step-done'),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: const Color(0xFF15803D),
                  value: c.isDone(step),
                  onChanged: (v) => c.setDone(step, v ?? false),
                  title: Text(c.t(GuideLabels.markDone), style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(int n, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppTheme.softTintSurface(), shape: BoxShape.circle),
            child: Text('$n',
                style: TextStyle(
                    fontSize: 13, height: 1, fontWeight: FontWeight.w700, color: AppTheme.tintedHeaderText())),
          ),
          const SizedBox(width: 12),
          Expanded(child: Padding(padding: const EdgeInsets.only(top: 1), child: Text(text))),
        ],
      ),
    );
  }

  Widget _navigation(bool compact) {
    final last = _index == steps.length - 1;
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 24, vertical: 10),
          child: Row(
            children: [
              if (compact)
                IconButton(
                  tooltip: c.t(GuideLabels.backToGuide),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.menu_book_outlined),
                )
              else
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.menu_book_outlined, size: 20),
                  label: Text(c.t(GuideLabels.backToGuide)),
                ),
              if (compact) const SizedBox(width: 6) else const Spacer(),
              Flexible(
                fit: compact ? FlexFit.tight : FlexFit.loose,
                child: OutlinedButton(
                  onPressed: _index == 0 ? null : () => _go(_index - 1),
                  child: Text(c.t(GuideLabels.previous)),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                fit: compact ? FlexFit.tight : FlexFit.loose,
                child: FilledButton(
                  onPressed: () => _go(_index + 1),
                  child: Text(c.t(last ? GuideLabels.finish : GuideLabels.next)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
