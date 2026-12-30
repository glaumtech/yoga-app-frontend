import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/guide_pdf/guide_pdf_service.dart';
import '../../../../data/guides/google_drive_guide_content.dart';
import '../../../../data/guides/guide_labels.dart';
import '../../../../data/models/setup_guide_models.dart';
import '../../../../routes/app_routes.dart';
import 'guide_controller.dart';
import 'guide_steps_screen.dart';
import 'guide_widgets.dart';

/// Address of the guide in this web app (hash routing: `/#/help/...`).
Uri googleDriveGuideUri(Uri base) => Uri.parse('${base.origin}${base.path}#${AppRoutes.googleDriveGuide}');

/// Web: opens the guide in a new browser tab. Mobile app (or if the tab cannot
/// be opened): shows it above the current screen. A half-filled form stays intact.
Future<void> openGoogleDriveGuide(BuildContext context) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  if (kIsWeb) {
    try {
      if (await launchUrl(googleDriveGuideUri(Uri.base), webOnlyWindowName: '_blank')) return;
    } catch (_) {
      // Fall back to showing the guide in this tab.
    }
    if (!navigator.mounted) return;
  }
  await navigator.push(
    MaterialPageRoute<void>(builder: (_) => const GoogleDriveGuideScreen()),
  );
}

class GoogleDriveGuideScreen extends StatelessWidget {
  const GoogleDriveGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        title: const Text('Google Drive Setup Guide',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
      ),
      body: const GoogleDriveGuideHome(),
    );
  }
}

/// Guide start page: the two guides, search, PDF download, FAQ and
/// troubleshooting. Also shown as a tab in Settings.
class GoogleDriveGuideHome extends StatefulWidget {
  const GoogleDriveGuideHome({super.key, this.controller, this.pdfService});

  final GuideController? controller;
  final GuidePdfService? pdfService;

  @override
  State<GoogleDriveGuideHome> createState() => _GoogleDriveGuideHomeState();
}

class _GoogleDriveGuideHomeState extends State<GoogleDriveGuideHome> {
  late final GuideController c = widget.controller ?? GuideController.forCurrentUser();
  late final GuidePdfService _pdf = widget.pdfService ?? GuidePdfService();
  final TextEditingController _search = TextEditingController();
  bool _preparing = false;

  SetupGuide get guide => c.guide;

  @override
  void dispose() {
    _search.dispose();
    if (widget.controller == null) c.dispose();
    super.dispose();
  }

  Future<void> _download(GuidePdfKind kind) async {
    if (_preparing) return;
    setState(() => _preparing = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    SnackBar? result;
    try {
      // Let the progress state paint before the work starts.
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final saved = await _pdf.download(
        guide: guide,
        kind: kind,
        language: c.language,
        origins: googleDriveOrigins().where((o) => o.startsWith('https://')).toList(),
        appName: AppConstants.appName,
      );
      if (saved) result = guideSnackBar('${c.t(GuideLabels.pdfReady)} ${kind.fileName}');
    } catch (e, stack) {
      debugPrint('Guide PDF failed: $e\n$stack');
      result = guideSnackBar(c.t(GuideLabels.pdfFailed), error: true);
    }
    if (mounted) setState(() => _preparing = false);
    if (result != null) messenger?.showSnackBar(result);
  }

  void _open(GuideSection section, int index) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
          builder: (_) => GuideStepsScreen(section: section, controller: c, initialIndex: index)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([c, _search]),
      builder: (context, _) => GuideTheme(
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;
          final query = _search.text.trim();
          const gap = SizedBox(height: 18);
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 28, vertical: compact ? 16 : 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _intro(compact),
                    gap,
                    _searchField(),
                    gap,
                    if (query.isNotEmpty)
                      ..._results(query)
                    else ...[
                      _cards(compact),
                      gap,
                      GuideTopicList(title: GuideLabels.faq, topics: guide.faq, controller: c),
                      gap,
                      GuideTopicList(title: GuideLabels.troubleshooting, topics: guide.troubleshooting, controller: c),
                      gap,
                      _checklist(),
                      gap,
                      _links(),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _intro(bool compact) {
    final kind = c.showAdmin ? GuidePdfKind.complete : GuidePdfKind.user;
    final label = _preparing
        ? GuideLabels.preparing
        : (c.showAdmin ? GuideLabels.downloadComplete : GuideLabels.downloadUser);
    return Container(
      padding: EdgeInsets.all(compact ? 18 : 28),
      decoration: BoxDecoration(
        color: AppTheme.tintedHeaderBackground(),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(c.t(guide.title),
                style: TextStyle(
                    fontSize: compact ? 23 : 30,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
          ),
          const SizedBox(height: 8),
          Text(c.t(guide.description), style: const TextStyle(fontSize: 15.5)),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                key: const ValueKey('guide-download'),
                onPressed: _preparing ? null : () => _download(kind),
                icon: _preparing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.download_rounded, size: 20),
                label: Text(c.t(label)),
              ),
              if (c.showAdmin) ...[
                TextButton(
                  onPressed: _preparing ? null : () => _download(GuidePdfKind.user),
                  child: Text(c.t(GuideLabels.userOnly)),
                ),
                TextButton(
                  onPressed: _preparing ? null : () => _download(GuidePdfKind.admin),
                  child: Text(c.t(GuideLabels.cloudOnly)),
                ),
              ],
              GuideLanguageSwitch(controller: c),
            ],
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      key: const ValueKey('guide-search'),
      controller: _search,
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontFamilyFallback: guideFontFallback),
      decoration: InputDecoration(
        hintText: c.t(GuideLabels.search),
        hintStyle: const TextStyle(color: AppColors.textMuted, fontFamilyFallback: guideFontFallback),
        filled: true,
        fillColor: Colors.white,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: c.t(GuideLabels.clearSearch),
                icon: const Icon(Icons.close_rounded),
                onPressed: _search.clear,
              ),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      ),
    );
  }

  List<Widget> _results(String query) {
    final steps = [
      for (final section in guide.sections(includeAdmin: c.showAdmin))
        for (var i = 0; i < section.steps.length; i++)
          if (section.steps[i].matches(query)) (section, i),
    ];
    final topics = [...guide.faq, ...guide.troubleshooting].where((t) => guideTopicMatches(t, query)).toList();
    if (steps.isEmpty && topics.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Text(c.t(GuideLabels.noResults), textAlign: TextAlign.center),
        ),
      ];
    }
    return [
      if (steps.isNotEmpty)
        GuideCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final (section, i) in steps)
                ListTile(
                  title: Text(c.t(section.steps[i].title),
                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  subtitle: Text('${c.t(section.title)}  •  ${c.t(GuideLabels.step(i + 1, section.steps.length))}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _open(section, i),
                ),
            ],
          ),
        ),
      if (steps.isNotEmpty && topics.isNotEmpty) const SizedBox(height: 18),
      if (topics.isNotEmpty)
        GuideTopicList(key: ValueKey('results-$query'), title: GuideLabels.faq, topics: topics, controller: c),
    ];
  }

  Widget _cards(bool compact) {
    final cards = [
      for (final section in guide.sections(includeAdmin: c.showAdmin)) _sectionCard(section),
      if (!c.showAdmin)
        GuideNoteBox(
          text: c.t(GuideLabels.adminHint),
          icon: Icons.info_outline_rounded,
          background: const Color(0xFFE0F2FE),
          color: const Color(0xFF075985),
        ),
    ];
    if (compact || !c.showAdmin) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[if (i > 0) const SizedBox(height: 14), cards[i]],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Expanded(child: cards[0]), const SizedBox(width: 18), Expanded(child: cards[1])],
      ),
    );
  }

  Widget _sectionCard(GuideSection section) {
    final done = c.doneCount(section);
    final total = section.steps.length;
    const meta = TextStyle(fontSize: 13, color: AppColors.textMuted);
    return GuideCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(section.adminOnly ? Icons.cloud_outlined : Icons.add_to_drive_outlined,
                  size: 30, color: AppTheme.tintedHeaderText()),
              const SizedBox(width: 12),
              if (section.adminOnly)
                Expanded(child: Align(alignment: Alignment.centerRight, child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration:
                      BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(20)),
                  child: Text(c.t(GuideLabels.adminOnly),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF7C3A06))),
                ))),
            ],
          ),
          const SizedBox(height: 14),
          Text(c.t(section.title),
              style: const TextStyle(
                  fontSize: 18.5, height: 1.35, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          Text(c.t(section.description)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 6,
            children: [
              Text(c.t(GuideLabels.steps(total)), style: meta),
              Text(c.t(GuideLabels.minutes(section.minutes)), style: meta),
              if (done > 0) Text(c.t(GuideLabels.progress(done, total)), style: meta),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: done / total,
              minHeight: 5,
              backgroundColor: AppColors.borderLight,
              color: const Color(0xFF15803D),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            key: ValueKey('guide-open-${section.id}'),
            onPressed: () => _open(section, c.resumeIndex(section)),
            child: Text(c.t(done > 0 && done < total ? GuideLabels.continueGuide : GuideLabels.viewGuide)),
          ),
        ],
      ),
    );
  }

  Widget _checklist() {
    return GuideCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GuideHeading(c.t(GuideLabels.checklist)),
          for (final item in guide.checklist)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(Icons.task_alt_rounded, size: 20, color: AppTheme.primaryColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(c.t(item))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _links() {
    return GuideCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GuideHeading(c.t(GuideLabels.official)),
          for (final link in guide.links) GuideLinkRow(link: link, controller: c),
        ],
      ),
    );
  }
}
