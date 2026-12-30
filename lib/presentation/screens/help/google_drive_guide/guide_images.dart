import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/guides/guide_labels.dart';
import '../../../../data/models/setup_guide_models.dart';
import 'guide_controller.dart';
import 'guide_widgets.dart';

String guideImageCaption(GuideImage image, GuideController c) {
  final kind = image.kind == GuideImageKind.appScreenshot ? GuideLabels.screenshot : GuideLabels.illustration;
  return '${c.t(kind)}: ${c.t(image.caption)}';
}

/// The pictures of one step: one at a time, tap for full screen.
class GuideImageGallery extends StatefulWidget {
  const GuideImageGallery({super.key, required this.images, required this.controller});

  final List<GuideImage> images;
  final GuideController controller;

  @override
  State<GuideImageGallery> createState() => _GuideImageGalleryState();
}

class _GuideImageGalleryState extends State<GuideImageGallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final image = widget.images[_index];
    final caption = guideImageCaption(image, c);
    return GuideCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: '${c.t(GuideLabels.enlarge)}. $caption',
            child: InkWell(
              key: const ValueKey('guide-image'),
              onTap: () => showGuideImageViewer(context, images: widget.images, index: _index, controller: c),
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFF1F4F3),
                    constraints: const BoxConstraints(maxHeight: 460),
                    child: Image.asset(image.asset, fit: BoxFit.contain, excludeFromSemantics: true),
                  ),
                  Container(
                    margin: const EdgeInsets.all(10),
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 22),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(child: Text(caption, style: const TextStyle(fontSize: 13, color: AppColors.textMuted))),
                if (widget.images.length > 1) ...[
                  IconButton(
                    tooltip: c.t(GuideLabels.previous),
                    onPressed: _index == 0 ? null : () => setState(() => _index--),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text('${_index + 1} / ${widget.images.length}', style: const TextStyle(fontSize: 13)),
                  IconButton(
                    tooltip: c.t(GuideLabels.next),
                    onPressed: _index == widget.images.length - 1 ? null : () => setState(() => _index++),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showGuideImageViewer(
  BuildContext context, {
  required List<GuideImage> images,
  required int index,
  required GuideController controller,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _GuideImageViewer(images: images, index: index, controller: controller),
  );
}

class _GuideImageViewer extends StatefulWidget {
  const _GuideImageViewer({required this.images, required this.index, required this.controller});

  final List<GuideImage> images;
  final int index;
  final GuideController controller;

  @override
  State<_GuideImageViewer> createState() => _GuideImageViewerState();
}

class _GuideImageViewerState extends State<_GuideImageViewer> {
  late int _index = widget.index;
  final TransformationController _zoom = TransformationController();

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _go(int step) {
    final next = _index + step;
    if (next < 0 || next >= widget.images.length) return;
    setState(() => _index = next);
    _zoom.value = Matrix4.identity();
  }

  void _toggleZoom() {
    _zoom.value = _zoom.value.isIdentity() ? (Matrix4.identity()..scaleByDouble(2.2, 2.2, 1, 1)) : Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final image = widget.images[_index];
    final many = widget.images.length > 1;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _go(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _go(1),
      },
      child: Focus(
        autofocus: true,
        child: Dialog.fullscreen(
          backgroundColor: const Color(0xFF14201B),
          child: GuideTheme(
            child: SafeArea(
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: c.t(GuideLabels.close),
                      color: Colors.white,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onDoubleTap: _toggleZoom,
                      child: InteractiveViewer(
                        transformationController: _zoom,
                        maxScale: 6,
                        child: Center(
                          child: Image.asset(image.asset,
                              fit: BoxFit.contain, semanticLabel: guideImageCaption(image, c)),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
                    child: Row(
                      children: [
                        if (many)
                          IconButton(
                            tooltip: c.t(GuideLabels.previous),
                            color: Colors.white,
                            disabledColor: Colors.white30,
                            onPressed: _index == 0 ? null : () => _go(-1),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                        Expanded(
                          child: Text(guideImageCaption(image, c),
                              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                        ),
                        if (many)
                          IconButton(
                            tooltip: c.t(GuideLabels.next),
                            color: Colors.white,
                            disabledColor: Colors.white30,
                            onPressed: _index == widget.images.length - 1 ? null : () => _go(1),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
