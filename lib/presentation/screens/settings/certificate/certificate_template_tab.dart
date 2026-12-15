import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../data/models/certificate_designer_envelope.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../controllers/certificate_template_controller.dart';
import '../../../widgets/pinned_scroll_views.dart';

const PinnedScrollBarStyle _kCertificateScrollbarStyle = PinnedScrollBarStyle(
  trackColor: Color(0xFFE0E0E0),
  thumbColor: Color(0xFF9E9E9E),
  thumbActiveColor: Color(0xFF757575),
);

/// Light palette for this tab, matching the other Settings tabs: neutral
/// surfaces from [AppColors]; the accent comes from [AppTheme.primaryColor].
const TextStyle _sectionLabelStyle = TextStyle(
  color: _CertColors.textMuted,
  fontSize: 11,
  fontWeight: FontWeight.w600,
  letterSpacing: 0.6,
);

class _CertColors {
  _CertColors._();

  static const Color page = AppColors.background;
  static const Color panel = AppColors.surface;
  static const Color field = AppColors.inputFill;
  static const Color workspace = Color(0xFFE8EBEE);
  static const Color border = AppColors.border;
  static const Color borderStrong = AppColors.chipBorder;
  static const Color text = AppColors.textPrimary;
  static const Color textSecondary = AppColors.textSecondary;
  static const Color textMuted = AppColors.textMuted;
  static const Color textHint = AppColors.textHint;
  static const Color danger = Color(0xFFD32F2F);
  static const Color dangerSoft = Color(0xFFFDECEA);
  static const Color warning = AppColors.warning;
}

enum _LayerKind { text, image }

class _DynamicFieldSpec {
  const _DynamicFieldSpec({
    required this.key,
    required this.label,
    required this.kind,
  });

  final String key;
  final String label;
  final _LayerKind kind;
}

const List<_DynamicFieldSpec> _kDefaultDynamicFields = [
  _DynamicFieldSpec(
    key: 'participantName',
    label: 'Participant name',
    kind: _LayerKind.text,
  ),
  _DynamicFieldSpec(
    key: 'participantNumber',
    label: 'Participant Number',
    kind: _LayerKind.text,
  ),
  _DynamicFieldSpec(key: 'dob', label: 'DOB', kind: _LayerKind.text),
  _DynamicFieldSpec(key: 'age', label: 'Age', kind: _LayerKind.text),
  _DynamicFieldSpec(
    key: 'startDate',
    label: 'Start date',
    kind: _LayerKind.text,
  ),
  _DynamicFieldSpec(key: 'endDate', label: 'End date', kind: _LayerKind.text),
  _DynamicFieldSpec(
    key: 'currentDate',
    label: 'Current date',
    kind: _LayerKind.text,
  ),
  _DynamicFieldSpec(
    key: 'participantPhoto',
    label: 'Participant photo',
    kind: _LayerKind.image,
  ),
  _DynamicFieldSpec(
    key: 'winnerCategory',
    label: 'Winner category',
    kind: _LayerKind.text,
  ),
  _DynamicFieldSpec(key: 'prize', label: 'Prize', kind: _LayerKind.text),
  _DynamicFieldSpec(
    key: 'categoryName',
    label: 'Category name',
    kind: _LayerKind.text,
  ),
  _DynamicFieldSpec(
    key: 'institutionName',
    label: 'Institution name',
    kind: _LayerKind.text,
  ),
  _DynamicFieldSpec(
    key: 'competitionName',
    label: 'Competition name',
    kind: _LayerKind.text,
  ),
  _DynamicFieldSpec(
    key: 'competitionAddrss',
    label: 'Competition address',
    kind: _LayerKind.text,
  ),
];

class _TemplateLayer {
  _TemplateLayer({
    required this.id,
    required this.kind,
    required this.name,
    required this.offset,
    this.text,
    this.imageBytes,
    this.fontSize = 28,
    this.placeholderKey,
  });

  final String id;
  final _LayerKind kind;
  String name;
  Offset offset;
  String? text;
  Uint8List? imageBytes;
  String? placeholderKey;
  double fontSize;
  Color textColor = const Color(0xFF1F2A44);
  FontWeight fontWeight = FontWeight.w700;
  bool isItalic = false;
  bool isUnderlined = false;
  bool hasDashedBottomBorder = false;
  TextAlign textAlign = TextAlign.left;
  double lineHeight = 1.2;
  double letterSpacing = 0;
  String fontFamily = 'Inter';
  double textBoxWidth = 360;
  double imageWidth = 100;
  double imageHeight = 72;
}

/// Settings: certificate template designer (layout similar to admin “create template” UIs).
class CertificateTemplateTab extends StatefulWidget {
  const CertificateTemplateTab({super.key});

  @override
  State<CertificateTemplateTab> createState() => _CertificateTemplateTabState();
}

class _CertificateTemplateTabState extends State<CertificateTemplateTab> {
  static const List<String> _paperOptions = <String>[
    'A4 (794x1123 px)',
    'A3 (1123x1587 px)',
    'A5 (559x794 px)',
    'Letter (816x1056 px)',
    'Square (200x200 px)',
    'Custom',
  ];

  final TextEditingController _canvasNameController = TextEditingController();
  final TextEditingController _layerTextController = TextEditingController();
  final TextEditingController _imageWidthController = TextEditingController();
  final TextEditingController _imageHeightController = TextEditingController();
  final FocusNode _inlineEditFocusNode = FocusNode();
  final TextEditingController _customWidthMmController = TextEditingController(
    text: '1123',
  );
  final TextEditingController _customHeightMmController = TextEditingController(
    text: '794',
  );
  final ScrollController _sidebarScrollController = ScrollController();
  final ScrollController _layersScrollController = ScrollController();
  final ScrollController _defaultFieldsScrollController = ScrollController();

  String _selectedPaper = 'Custom';
  String _selectedTemplateGender = 'Male';
  bool _portrait = false;
  double _customWidthMm = 1123;
  double _customHeightMm = 794;
  String? _backgroundImageUrl;
  Uint8List? _backgroundImageBytes;

  bool _designerHydrated = false;

  /// 0 = configuration (which template, where it applies), 1 = design (canvas).
  int _step = 0;
  late final Worker _loadingWorker;
  String? _inlineEditingLayerId;
  bool? _multiMoveMode = false;
  Set<String>? _multiSelectedLayerIds;
  bool _defaultFieldsMenuOpen = false;
  bool _layersMenuOpen = false;
  bool _canvasSetupOpen = false;

  bool get _isMultiMoveMode => _multiMoveMode ?? false;

  Set<String> get _selectedLayerIds => _multiSelectedLayerIds ??= <String>{};

  int _selectedLayerIndex = 0;
  int _idSeq = 1;
  final List<_TemplateLayer> _layers = <_TemplateLayer>[];

  @override
  void initState() {
    super.initState();
    Get.put(CertificateTemplateController(), permanent: false);
    final c = _c;
    _loadingWorker = ever<bool>(c.isLoading, (loading) {
      if (!loading && mounted) {
        _hydrateFromController(c);
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || c.isLoading.value) return;
      _hydrateFromController(c);
      setState(() {});
    });
    _syncLayerTextEditor();
  }

  @override
  void dispose() {
    _loadingWorker.dispose();
    _canvasNameController.dispose();
    _layerTextController.dispose();
    _imageWidthController.dispose();
    _imageHeightController.dispose();
    _inlineEditFocusNode.dispose();
    _customWidthMmController.dispose();
    _customHeightMmController.dispose();
    _sidebarScrollController.dispose();
    _layersScrollController.dispose();
    _defaultFieldsScrollController.dispose();
    super.dispose();
  }

  CertificateTemplateController get _c =>
      Get.find<CertificateTemplateController>();

  static int _fontWeightToInt(FontWeight w) => w.value;

  static FontWeight _fontWeightFromInt(int v) {
    switch (v) {
      case 100:
        return FontWeight.w100;
      case 200:
        return FontWeight.w200;
      case 300:
        return FontWeight.w300;
      case 400:
        return FontWeight.w400;
      case 500:
        return FontWeight.w500;
      case 600:
        return FontWeight.w600;
      case 700:
        return FontWeight.w700;
      case 800:
        return FontWeight.w800;
      case 900:
        return FontWeight.w900;
      default:
        return FontWeight.w700;
    }
  }

  static String _textAlignToString(TextAlign a) {
    switch (a) {
      case TextAlign.left:
        return 'left';
      case TextAlign.right:
        return 'right';
      case TextAlign.center:
        return 'center';
      case TextAlign.justify:
        return 'justify';
      case TextAlign.start:
        return 'start';
      case TextAlign.end:
        return 'end';
    }
  }

  static TextAlign _textAlignFromString(String? s) {
    switch (s) {
      case 'right':
        return TextAlign.right;
      case 'center':
        return TextAlign.center;
      case 'justify':
        return TextAlign.justify;
      case 'start':
        return TextAlign.start;
      case 'end':
        return TextAlign.end;
      default:
        return TextAlign.left;
    }
  }

  void _hydrateFromController(
    CertificateTemplateController c, {
    bool force = false,
  }) {
    if (c.isLoading.value) return;
    if (_designerHydrated && !force) return;
    _designerHydrated = true;

    final name = c.templateName.text.trim();
    if (name.isEmpty) {
      c.templateName.text = 'Winner Certificate for Female';
    }
    _canvasNameController.text = c.templateName.text;

    final body = c.templateBody.text;
    final envelope = CertificateDesignerEnvelope.tryDecode(body);
    if (envelope != null) {
      _applyDesignerJson(envelope.designer);
      final hasBackground =
          (_backgroundImageBytes != null && _backgroundImageBytes!.isNotEmpty) ||
          (_backgroundImageUrl != null && _backgroundImageUrl!.trim().isNotEmpty);
      if (!hasBackground) {
        _syncBackgroundFromBackend(c);
        final hasBackendBackground =
            (_backgroundImageBytes != null &&
                _backgroundImageBytes!.isNotEmpty) ||
            (_backgroundImageUrl != null &&
                _backgroundImageUrl!.trim().isNotEmpty);
        if (!hasBackendBackground) {
          _syncBackgroundFromTemplateBody(body);
        }
      }
    } else {
      final restoredFromHtml = _applyTemplateHtml(body);
      if (!restoredFromHtml) {
        _clearDesignerCanvas();
        _syncBackgroundFromBackend(c);
        final hasBackground =
            (_backgroundImageBytes != null &&
                _backgroundImageBytes!.isNotEmpty) ||
            (_backgroundImageUrl != null &&
                _backgroundImageUrl!.trim().isNotEmpty);
        if (!hasBackground) {
          _syncBackgroundFromTemplateBody(body);
        }
      }
      _syncTemplateGenderFromPronouns(c);
    }
    _syncLayerTextEditor();
  }

  void _clearDesignerCanvas() {
    _layers.clear();
    _selectedLayerIndex = 0;
    _idSeq = 1;
    _inlineEditingLayerId = null;
    _multiMoveMode = false;
    _selectedLayerIds.clear();
    _backgroundImageBytes = null;
    _backgroundImageUrl = null;
    _layerTextController.clear();
  }

  void _ensureSelectedTemplateBody(CertificateTemplateController c, {int? id}) {
    final selectedId = id ?? c.selectedTemplateId.value;
    if (selectedId == null) return;
    String templateBody = '';
    for (final t in c.templates) {
      if (t.id == selectedId) {
        templateBody = t.templateBody.trim();
        break;
      }
    }
    if (templateBody.isEmpty) return;
    c.templateBody.text = templateBody;
  }

  bool _applyTemplateHtml(String body) {
    final text = body.trim();
    if (text.isEmpty) return false;

    final positionedTextDiv = RegExp(
      r"""<div[^>]*style=["'][^"']*position\s*:\s*absolute[^"']*["'][^>]*>[\s\S]*?<\/div>""",
      caseSensitive: false,
    );
    final positionedImg = RegExp(
      r"""<img[^>]*style=["'][^"']*position\s*:\s*absolute[^"']*["'][^>]*>""",
      caseSensitive: false,
    );
    if (!positionedTextDiv.hasMatch(text) && !positionedImg.hasMatch(text)) {
      return false;
    }

    final rootMatch = RegExp(
      r"""<div[^>]*style=["']([^"']*position\s*:\s*relative[^"']*)["'][^>]*>""",
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(text);
    if (rootMatch != null) {
      final style = rootMatch.group(1) ?? '';
      final width = _styleDouble(style, 'width');
      final height = _styleDouble(style, 'height');
      if (width != null && height != null && width > 0 && height > 0) {
        _selectedPaper = 'Custom';
        _customWidthMm = width;
        _customHeightMm = height;
        _customWidthMmController.text = _fmtNum(width);
        _customHeightMmController.text = _fmtNum(height);
      }
      _syncBackgroundFromRootStyle(style);
    }

    final List<_TemplateLayer> parsed = <_TemplateLayer>[];

    final imageRe = RegExp(
      r"""<img[^>]*src=["']([^"']+)["'][^>]*style=["']([^"']*)["'][^>]*>""",
      caseSensitive: false,
      dotAll: true,
    );
    for (final m in imageRe.allMatches(text)) {
      final src = m.group(1)?.trim() ?? '';
      final style = m.group(2) ?? '';
      if (RegExp(
        r'alt=["'']Background["'']',
        caseSensitive: false,
      ).hasMatch(m.group(0) ?? '')) {
        continue;
      }
      final left = _styleDouble(style, 'left') ?? 0;
      final top = _styleDouble(style, 'top') ?? 0;
      final width = (_styleDouble(style, 'width') ?? 100).clamp(40.0, 1400.0);
      final height = (_styleDouble(style, 'height') ?? 72).clamp(24.0, 1200.0);
      Uint8List? bytes;
      final data = _tryParseDataImageUrl(src);
      if (data != null) {
        bytes = data.$2;
      }
      final placeholderKey = _placeholderKeyFromToken(src);
      parsed.add(
        _TemplateLayer(
          id: 'layer_${_idSeq++}',
          kind: _LayerKind.image,
          name: placeholderKey == null ? 'Image' : '{{$placeholderKey}}',
          offset: Offset(left, top),
          imageBytes: bytes,
          placeholderKey: placeholderKey,
        )
          ..imageWidth = width
          ..imageHeight = height,
      );
    }

    final textRe = RegExp(
      r"""<div[^>]*style=["']([^"']*position\s*:\s*absolute[^"']*)["'][^>]*>([\s\S]*?)<\/div>""",
      caseSensitive: false,
      dotAll: true,
    );
    for (final m in textRe.allMatches(text)) {
      final style = m.group(1) ?? '';
      final raw = m.group(2) ?? '';
      final left = _styleDouble(style, 'left') ?? 0;
      final top = _styleDouble(style, 'top') ?? 0;
      final width = _styleDouble(style, 'width') ?? 360;
      final fontSize = _styleDouble(style, 'font-size') ?? 28;
      final fontWeight = _styleInt(style, 'font-weight') ?? 700;
      final lineHeight = _styleDouble(style, 'line-height') ?? 1.2;
      final letterSpacing = _styleDouble(style, 'letter-spacing') ?? 0;
      final fontFamily =
          _styleString(
            style,
            'font-family',
          )?.split(',').first.replaceAll("'", '').replaceAll('"', '').trim() ??
          'Inter';
      final textAlign = _textAlignFromString(
        _styleString(style, 'text-align') ?? 'left',
      );
      final colorCss = _styleString(style, 'color');
      final color = _colorFromCss(colorCss) ?? const Color(0xFF1F2A44);
      final hasBoldTag = RegExp(
        r'<\s*b\s*>',
        caseSensitive: false,
      ).hasMatch(raw);
      final hasItalicTag = RegExp(
        r'<\s*em\s*>',
        caseSensitive: false,
      ).hasMatch(raw);
      final hasUnderlineTag = RegExp(
        r'<\s*u\s*>',
        caseSensitive: false,
      ).hasMatch(raw);

      final isItalic =
          (_styleString(style, 'font-style') ?? 'normal')
              .toLowerCase()
              .contains('italic') ||
          hasItalicTag;
      final isUnderlined =
          (_styleString(style, 'text-decoration') ?? 'none')
              .toLowerCase()
              .contains('underline') ||
          hasUnderlineTag;
      final hasDashedBottomBorder = (RegExp(
        r'border-bottom\s*:\s*[^;]*dashed',
        caseSensitive: false,
      ).hasMatch(style));

      final layerText = _htmlUnescape(
        raw
            .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
            .replaceAll(RegExp(r'</?b>', caseSensitive: false), '')
            .replaceAll(RegExp(r'</?em>', caseSensitive: false), '')
            .replaceAll(RegExp(r'</?u>', caseSensitive: false), '')
            .replaceAll(RegExp(r'<[^>]+>'), '')
            .trim(),
      );
      final layerName = _htmlUnescape(
        raw
            .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
            .replaceAll(RegExp(r'<[^>]+>'), '')
            .trim(),
      );

      parsed.add(
        _TemplateLayer(
            id: 'layer_${_idSeq++}',
            kind: _LayerKind.text,
            name: layerName.isEmpty ? 'Text layer' : layerName,
            offset: Offset(left, top),
            text: layerText,
            fontSize: fontSize,
            placeholderKey: _placeholderKeyFromToken(layerText),
          )
          ..fontWeight = _fontWeightFromInt(hasBoldTag ? 700 : fontWeight)
          ..isItalic = isItalic
          ..isUnderlined = isUnderlined
          ..hasDashedBottomBorder = hasDashedBottomBorder
          ..textAlign = textAlign
          ..lineHeight = lineHeight
          ..letterSpacing = letterSpacing
          ..fontFamily = fontFamily
          ..textBoxWidth = width
          ..textColor = color,
      );
    }

    if (parsed.isEmpty) return false;
    _layers
      ..clear()
      ..addAll(parsed);
    _recalcIdSeq();
    _selectedLayerIndex = 0;
    return true;
  }

  String _htmlUnescape(String value) {
    return value
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&');
  }

  String? _styleString(String style, String key) {
    final m = RegExp(
      '$key\\s*:\\s*([^;]+)',
      caseSensitive: false,
    ).firstMatch(style);
    return m?.group(1)?.trim();
  }

  double? _styleDouble(String style, String key) {
    final raw = _styleString(style, key);
    if (raw == null || raw.isEmpty) return null;
    final normalized = raw.replaceAll('px', '').trim();
    return double.tryParse(normalized);
  }

  int? _styleInt(String style, String key) {
    final raw = _styleString(style, key);
    if (raw == null || raw.isEmpty) return null;
    return int.tryParse(raw.trim());
  }

  Color? _colorFromCss(String? css) {
    if (css == null) return null;
    final v = css.trim().toLowerCase();
    if (v.isEmpty) return null;
    if (v.startsWith('#')) {
      final hex = v.substring(1);
      if (hex.length == 6) {
        final n = int.tryParse(hex, radix: 16);
        if (n == null) return null;
        return Color(0xFF000000 | n);
      }
    }
    final rgba = RegExp(
      r'rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([0-9.]+))?\s*\)',
      caseSensitive: false,
    ).firstMatch(v);
    if (rgba != null) {
      final r = int.tryParse(rgba.group(1) ?? '0') ?? 0;
      final g = int.tryParse(rgba.group(2) ?? '0') ?? 0;
      final b = int.tryParse(rgba.group(3) ?? '0') ?? 0;
      final a = double.tryParse(rgba.group(4) ?? '1') ?? 1;
      return Color.fromRGBO(r, g, b, a.clamp(0, 1));
    }
    return null;
  }

  void _syncBackgroundFromRootStyle(String rootStyle) {
    final match = RegExp(
      r'background-image\s*:\s*url\((.*?)\)',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(rootStyle);

    if (match == null) {
      _backgroundImageUrl = null;
      _backgroundImageBytes = null;
      return;
    }

    var raw = (match.group(1) ?? '').trim();
    if (raw.isEmpty) {
      _backgroundImageUrl = null;
      _backgroundImageBytes = null;
      return;
    }

    if ((raw.startsWith('"') && raw.endsWith('"')) ||
        (raw.startsWith("'") && raw.endsWith("'"))) {
      raw = raw.substring(1, raw.length - 1).trim();
    }

    raw = raw
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&');

    final parsedData = _tryParseDataImageUrl(raw);
    if (parsedData != null) {
      _backgroundImageBytes = parsedData.$2;
      _backgroundImageUrl = null;
      return;
    }

    _backgroundImageUrl = raw;
    _backgroundImageBytes = null;
  }

  void _syncBackgroundFromBackend(CertificateTemplateController c) {
    final url = c.backgroundImageUrl.text.trim();
    if (url.isEmpty) {
      _backgroundImageUrl = null;
      _backgroundImageBytes = null;
      return;
    }
    final data = _tryParseDataImageUrl(url);
    if (data != null) {
      _backgroundImageBytes = data.$2;
      _backgroundImageUrl = null;
      return;
    }
    _backgroundImageUrl = url;
    _backgroundImageBytes = null;
  }

  void _syncBackgroundFromTemplateBody(String body) {
    final text = body.trim();
    if (text.isEmpty) return;

    final match = RegExp(
      r'background-image\s*:\s*url\((.*?)\)',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(text);
    if (match == null) return;

    var raw = (match.group(1) ?? '').trim();
    if (raw.isEmpty) return;
    if ((raw.startsWith('"') && raw.endsWith('"')) ||
        (raw.startsWith("'") && raw.endsWith("'"))) {
      raw = raw.substring(1, raw.length - 1).trim();
    }
    raw = raw
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&');
    if (raw.isEmpty) return;

    final parsedData = _tryParseDataImageUrl(raw);
    if (parsedData != null) {
      _backgroundImageBytes = parsedData.$2;
      _backgroundImageUrl = null;
      return;
    }

    _backgroundImageUrl = raw;
    _backgroundImageBytes = null;
  }

  (String mime, Uint8List bytes)? _tryParseDataImageUrl(String url) {
    final prefix = RegExp(r'^data:([^;]+);base64,(.+)$');
    final m = prefix.firstMatch(url.trim());
    if (m == null) return null;
    final mime = m.group(1) ?? 'image/png';
    final b64 = m.group(2);
    if (b64 == null) return null;
    try {
      return (mime, base64Decode(b64));
    } catch (_) {
      return null;
    }
  }

  void _syncTemplateGenderFromPronouns(CertificateTemplateController c) {
    final d = c.subjectPronounDefault.text.trim().toLowerCase();
    _selectedTemplateGender = (d == 'she' || d == 'her') ? 'Female' : 'Male';
  }

  void _applyDesignerJson(Map<String, dynamic> d) {
    final paper = (d['selectedPaper'] ?? d['paper'])?.toString();
    if (paper != null && paper.isNotEmpty) {
      _selectedPaper = _normalizedPaper(paper);
    }
    _portrait = d['portrait'] == true;
    final cw =
        ((d['customWidthMm'] as num?) ?? (d['customWidthPx'] as num?))
            ?.toDouble();
    final ch =
        ((d['customHeightMm'] as num?) ?? (d['customHeightPx'] as num?))
            ?.toDouble();
    if (cw != null && cw > 0) {
      _customWidthMm = cw;
      _customWidthMmController.text = _fmtNum(cw);
    }
    if (ch != null && ch > 0) {
      _customHeightMm = ch;
      _customHeightMmController.text = _fmtNum(ch);
    }
    final gender = d['templateGender']?.toString();
    if (gender == 'Female' || gender == 'Male') {
      _selectedTemplateGender = gender!;
    }

    final bg = d['background'];
    String? b64 = d['backgroundImageBase64']?.toString();
    if ((b64 == null || b64.isEmpty) && bg is Map) {
      b64 = bg['base64']?.toString();
    }
    if (b64 != null && b64.isNotEmpty) {
      try {
        _backgroundImageBytes = base64Decode(b64);
        _backgroundImageUrl = null;
      } catch (_) {
        _backgroundImageBytes = null;
      }
    } else {
      _backgroundImageBytes = null;
      _backgroundImageUrl = d['backgroundImageUrl']?.toString();
      if (_backgroundImageUrl != null && _backgroundImageUrl!.isEmpty) {
        _backgroundImageUrl = null;
      }
    }

    final layersJson = d['layers'];
    if (layersJson is List && layersJson.isNotEmpty) {
      _layers
        ..clear()
        ..addAll(
          layersJson.whereType<Map>().map(
            (e) => _layerFromJson(Map<String, dynamic>.from(e)),
          ),
        );
      _recalcIdSeq();
      if (_selectedLayerIndex >= _layers.length) {
        _selectedLayerIndex = _layers.isEmpty ? 0 : _layers.length - 1;
      }
    } else {
      _layers.clear();
      _selectedLayerIndex = 0;
      _idSeq = 1;
      _inlineEditingLayerId = null;
      _selectedLayerIds.clear();
    }
  }

  String _fmtNum(double v) {
    if (v == v.roundToDouble()) return v.toStringAsFixed(0);
    return v.toString();
  }

  void _recalcIdSeq() {
    var maxId = 0;
    for (final layer in _layers) {
      final m = RegExp(r'^layer_(\d+)$').firstMatch(layer.id);
      if (m != null) {
        final n = int.tryParse(m.group(1) ?? '');
        if (n != null && n > maxId) maxId = n;
      }
    }
    _idSeq = maxId + 1;
  }

  _TemplateLayer _layerFromJson(Map<String, dynamic> m) {
    final id = m['id']?.toString() ?? 'layer_unknown';
    final kind = m['kind']?.toString() == 'image'
        ? _LayerKind.image
        : _LayerKind.text;
    final name = m['name']?.toString() ?? '';
    final off = m['offset'];
    double dx = 0;
    double dy = 0;
    if (off is Map) {
      dx = (off['dx'] as num?)?.toDouble() ?? 0;
      dy = (off['dy'] as num?)?.toDouble() ?? 0;
    }
    if (kind == _LayerKind.image) {
      Uint8List? bytes;
      final b64 = m['imageBase64']?.toString();
      if (b64 != null && b64.isNotEmpty) {
        try {
          bytes = base64Decode(b64);
        } catch (_) {}
      }
      return _TemplateLayer(
        id: id,
        kind: _LayerKind.image,
        name: name,
        imageBytes: bytes,
        offset: Offset(dx, dy),
        placeholderKey: m['placeholderKey']?.toString(),
      )
        ..imageWidth = (m['imageWidth'] as num?)?.toDouble() ?? 100
        ..imageHeight = (m['imageHeight'] as num?)?.toDouble() ?? 72;
    }

    final layer =
        _TemplateLayer(
            id: id,
            kind: _LayerKind.text,
            name: name,
            text: m['text']?.toString(),
            offset: Offset(dx, dy),
            fontSize: (m['fontSize'] as num?)?.toDouble() ?? 28,
            placeholderKey:
                m['placeholderKey']?.toString() ??
                _placeholderKeyFromToken(m['text']?.toString()),
          )
          ..fontWeight = _fontWeightFromInt(
            (m['fontWeight'] as num?)?.toInt() ?? 700,
          )
          ..isItalic = m['isItalic'] == true
          ..isUnderlined = m['isUnderlined'] == true
          ..hasDashedBottomBorder = m['hasDashedBottomBorder'] == true
          ..textAlign = _textAlignFromString(m['textAlign']?.toString())
          ..lineHeight = (m['lineHeight'] as num?)?.toDouble() ?? 1.2
          ..letterSpacing = (m['letterSpacing'] as num?)?.toDouble() ?? 0
          ..fontFamily = m['fontFamily']?.toString() ?? 'Inter'
          ..textBoxWidth = (m['textBoxWidth'] as num?)?.toDouble() ?? 360;

    final tc = (m['textColor'] as num?)?.toInt();
    if (tc != null) {
      layer.textColor = Color(tc);
    }
    return layer;
  }

  String _htmlEscape(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  String? _placeholderKeyFromToken(String? value) {
    if (value == null) return null;
    final m = RegExp(r'^\{\{\s*([A-Za-z][A-Za-z0-9]*)\s*\}\}$').firstMatch(
      value.trim(),
    );
    return m?.group(1);
  }

  String _dynamicFieldToken(_DynamicFieldSpec field) => '{{${field.key}}}';

  bool _layerUsesField(_TemplateLayer layer, _DynamicFieldSpec field) {
    if (layer.placeholderKey == field.key) return true;
    if (layer.text == _dynamicFieldToken(field)) return true;
    if (layer.name == _dynamicFieldToken(field)) return true;
    return false;
  }

  String _colorToCss(Color c) {
    final argb = c.toARGB32();
    final aInt = (argb >> 24) & 0xFF;
    final rInt = (argb >> 16) & 0xFF;
    final gInt = (argb >> 8) & 0xFF;
    final bInt = argb & 0xFF;
    final r = rInt.toRadixString(16).padLeft(2, '0');
    final g = gInt.toRadixString(16).padLeft(2, '0');
    final b = bInt.toRadixString(16).padLeft(2, '0');
    final a = aInt / 255.0;
    if (a >= 0.999) {
      return '#$r$g$b';
    }
    return 'rgba($rInt, $gInt, $bInt, ${a.toStringAsFixed(3)})';
  }

  String? _backgroundImageDataUrl() {
    if (_backgroundImageBytes != null && _backgroundImageBytes!.isNotEmpty) {
      return 'data:image/png;base64,${base64Encode(_backgroundImageBytes!)}';
    }
    if (_backgroundImageUrl != null && _backgroundImageUrl!.trim().isNotEmpty) {
      return _backgroundImageUrl!.trim();
    }
    return null;
  }

  String _cssMm(double px) => '${(px * 25.4 / 96.0).toStringAsFixed(4)}mm';

  Size? _bitmapSize(Uint8List bytes) {
    if (bytes.length >= 24 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      final w =
          (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
      final h =
          (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
      if (w > 0 && h > 0) return Size(w.toDouble(), h.toDouble());
    }
    if (bytes.length > 10 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      var i = 2;
      while (i + 8 < bytes.length) {
        if (bytes[i] != 0xFF) {
          i++;
          continue;
        }
        final marker = bytes[i + 1];
        if (marker == 0xD9 || marker == 0xDA) break;
        if (i + 3 >= bytes.length) break;
        final len = (bytes[i + 2] << 8) | bytes[i + 3];
        if (marker >= 0xC0 && marker <= 0xC3) {
          final h = (bytes[i + 5] << 8) | bytes[i + 6];
          final w = (bytes[i + 7] << 8) | bytes[i + 8];
          if (w > 0 && h > 0) return Size(w.toDouble(), h.toDouble());
          break;
        }
        i += 2 + len;
      }
    }
    return null;
  }

  String _coverFittedImageHtml({
    required String src,
    required String alt,
    required double boxLeft,
    required double boxTop,
    required double boxWidth,
    required double boxHeight,
    Uint8List? bytes,
  }) {
    var imgLeft = boxLeft;
    var imgTop = boxTop;
    var imgWidth = boxWidth;
    var imgHeight = boxHeight;
    if (bytes != null && bytes.isNotEmpty) {
      final natural = _bitmapSize(bytes);
      if (natural != null && natural.width > 0 && natural.height > 0) {
        final scale = math.max(
          boxWidth / natural.width,
          boxHeight / natural.height,
        );
        imgWidth = natural.width * scale;
        imgHeight = natural.height * scale;
        imgLeft = boxLeft + (boxWidth - imgWidth) / 2;
        imgTop = boxTop + (boxHeight - imgHeight) / 2;
      }
    }
    return '''
<div style="position:absolute;left:${_cssMm(boxLeft)};top:${_cssMm(boxTop)};width:${_cssMm(boxWidth)};height:${_cssMm(boxHeight)};overflow:hidden;margin:0;padding:0;">
<img src="$src" alt="${_htmlEscape(alt)}" width="${boxWidth.round()}" height="${boxHeight.round()}" style="position:absolute;left:${_cssMm(imgLeft - boxLeft)};top:${_cssMm(imgTop - boxTop)};width:${_cssMm(imgWidth)};height:${_cssMm(imgHeight)};display:block;margin:0;padding:0;border:0;"/>
</div>''';
  }

  String _buildTemplateHtml() {
    final paper = _paperDimensionsPx();
    final shortSide = paper.width < paper.height ? paper.width : paper.height;
    final longSide = paper.width > paper.height ? paper.width : paper.height;
    final widthPx = _portrait ? shortSide : longSide;
    final heightPx = _portrait ? longSide : shortSide;
    final bgUrl = _backgroundImageDataUrl();
    final pageW = _cssMm(widthPx);
    final pageH = _cssMm(heightPx);

    final layerHtml = _layers
        .map((layer) {
          final left = layer.offset.dx;
          final top = layer.offset.dy;
          if (layer.kind == _LayerKind.image) {
            final iw = layer.imageWidth.clamp(40.0, 1400.0);
            final ih = layer.imageHeight.clamp(24.0, 1200.0);
            final photoKey = layer.placeholderKey;
            if (photoKey != null && photoKey.isNotEmpty) {
              return '''
<div style="position:absolute;left:${_cssMm(left)};top:${_cssMm(top)};width:${_cssMm(iw)};height:${_cssMm(ih)};overflow:hidden;margin:0;padding:0;">
<img src="{{$photoKey}}" alt="${_htmlEscape(layer.name)}" width="${iw.round()}" height="${ih.round()}" style="position:absolute;left:0;top:0;width:${_cssMm(iw)};height:${_cssMm(ih)};display:block;margin:0;padding:0;border:0;object-fit:cover;"/>
</div>''';
            }
            if (layer.imageBytes == null || layer.imageBytes!.isEmpty) {
              return '';
            }
            final imgData =
                'data:image/png;base64,${base64Encode(layer.imageBytes!)}';
            return _coverFittedImageHtml(
              src: imgData,
              alt: layer.name,
              boxLeft: left,
              boxTop: top,
              boxWidth: iw,
              boxHeight: ih,
              bytes: layer.imageBytes,
            );
          }
          final text = (layer.text ?? '').replaceAll('\n', '<br/>');
          final fw = _fontWeightToInt(layer.fontWeight);
          final fs = layer.fontSize;
          final lhPx = math.max(fs * layer.lineHeight, fs);
          final ls = layer.letterSpacing;
          final ta = _textAlignToString(layer.textAlign);
          final color = _colorToCss(layer.textColor);
          final ff = _htmlEscape(layer.fontFamily);
          final tw = layer.textBoxWidth;
          final italic = layer.isItalic ? 'italic' : 'normal';
          final decoration = layer.isUnderlined ? 'underline' : 'none';
          final borderBottom = layer.hasDashedBottomBorder
              ? 'border-bottom:0.2mm dashed $color;'
              : '';
          return '''
<div style="position:absolute;left:${_cssMm(left)};top:${_cssMm(top)};width:${_cssMm(tw)};margin:0;padding:0;border:0;box-sizing:border-box;white-space:nowrap;overflow:visible;font-size:${_cssMm(fs)};font-weight:${fw};font-style:$italic;text-decoration:$decoration;text-align:$ta;line-height:${_cssMm(lhPx)};letter-spacing:${_cssMm(ls)};color:$color;font-family:'$ff',sans-serif;$borderBottom">$text</div>''';
        })
        .join('\n');

    final backgroundCss = 'background:#ffffff;overflow:hidden;';
    String backgroundLayerHtml = '';
    if (bgUrl != null) {
      backgroundLayerHtml = _coverFittedImageHtml(
        src: _htmlEscape(bgUrl),
        alt: 'Background',
        boxLeft: 0,
        boxTop: 0,
        boxWidth: widthPx,
        boxHeight: heightPx,
        bytes: _backgroundImageBytes,
      );
    }

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8"/>
  <style id="cursor-pdf-page-size">
    @page { size: $pageW $pageH; margin: 0; }
    html, body { margin: 0; padding: 0; width: $pageW; height: $pageH; overflow: hidden; }
  </style>
</head>
<body style="margin:0;padding:0;">
  <div style="position:relative;width:$pageW;height:$pageH;$backgroundCss">
    $backgroundLayerHtml
    $layerHtml
  </div>
</body>
</html>
''';
  }

  Map<String, dynamic> _buildDesignerSnapshot() {
    final designer = <String, dynamic>{
      'selectedPaper': _selectedPaper,
      'portrait': _portrait,
      'customWidthMm': _customWidthMm,
      'customHeightMm': _customHeightMm,
      'layers': _layers.map((layer) {
        final map = <String, dynamic>{
          'id': layer.id,
          'kind': layer.kind == _LayerKind.image ? 'image' : 'text',
          'name': layer.name,
          'offset': {
            'dx': layer.offset.dx,
            'dy': layer.offset.dy,
          },
        };
        if (layer.placeholderKey != null && layer.placeholderKey!.isNotEmpty) {
          map['placeholderKey'] = layer.placeholderKey;
        }
        if (layer.kind == _LayerKind.image) {
          map['imageBase64'] = layer.imageBytes == null
              ? null
              : base64Encode(layer.imageBytes!);
          map['imageWidth'] = layer.imageWidth;
          map['imageHeight'] = layer.imageHeight;
        } else {
          map['text'] = layer.text;
          map['fontSize'] = layer.fontSize;
          map['fontWeight'] = _fontWeightToInt(layer.fontWeight);
          map['isItalic'] = layer.isItalic;
          map['isUnderlined'] = layer.isUnderlined;
          map['hasDashedBottomBorder'] = layer.hasDashedBottomBorder;
          map['textAlign'] = _textAlignToString(layer.textAlign);
          map['lineHeight'] = layer.lineHeight;
          map['letterSpacing'] = layer.letterSpacing;
          map['fontFamily'] = layer.fontFamily;
          map['textColor'] = layer.textColor.toARGB32();
          map['textBoxWidth'] = layer.textBoxWidth;
        }
        return map;
      }).toList(),
    };

    if (_backgroundImageBytes != null && _backgroundImageBytes!.isNotEmpty) {
      designer['backgroundImageBase64'] = base64Encode(_backgroundImageBytes!);
    } else if (_backgroundImageUrl != null &&
        _backgroundImageUrl!.trim().isNotEmpty) {
      designer['backgroundImageUrl'] = _backgroundImageUrl!.trim();
    }
    return designer;
  }

  void _persistDesignerToBackendModel(CertificateTemplateController c) {
    c.templateName.text = _canvasNameController.text.trim();
    final html = _buildTemplateHtml();
    final wrapped = <String, dynamic>{
      'templateBody': html,
      'designer': _buildDesignerSnapshot(),
    };
    c.templateBody.text = jsonEncode(wrapped);

    if (_backgroundImageBytes != null && _backgroundImageBytes!.isNotEmpty) {
      c.backgroundPreset.value = 'CUSTOM_IMAGE';
      c.backgroundImageUrl.text =
          'data:image/png;base64,${base64Encode(_backgroundImageBytes!)}';
    } else if (_backgroundImageUrl != null &&
        _backgroundImageUrl!.trim().isNotEmpty) {
      c.backgroundPreset.value = 'CUSTOM_IMAGE';
      c.backgroundImageUrl.text = _backgroundImageUrl!.trim();
    }

    if (_selectedTemplateGender == 'Female') {
      c.subjectPronounDefault.text = 'She';
      c.possessivePronounDefault.text = 'Her';
    } else {
      c.subjectPronounDefault.text = 'He';
      c.possessivePronounDefault.text = 'His';
    }
  }

  Future<void> _onSave() async {
    if (_canvasNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Template name is required')),
      );
      return;
    }
    _persistDesignerToBackendModel(_c);
    await _c.save();
    if (mounted) {
      _designerHydrated = false;
      _hydrateFromController(_c, force: true);
      setState(() {});
    }
  }

  Future<void> _onCancel() async {
    _designerHydrated = false;
    await _c.load();
    if (mounted) {
      _hydrateFromController(_c, force: true);
      _canvasNameController.text = _c.templateName.text;
      setState(() {});
    }
  }

  String _normalizedPaper(String value) {
    switch (value) {
      case 'A4 (210x297 mm)':
      case 'A4 (210x297 px)':
        return 'A4 (794x1123 px)';
      case 'A3 (297x420 mm)':
      case 'A3 (297x420 px)':
        return 'A3 (1123x1587 px)';
      case 'A5 (148x210 mm)':
      case 'A5 (148x210 px)':
        return 'A5 (559x794 px)';
      case 'Letter (215.9x279.4 mm)':
      case 'Letter (215.9x279.4 px)':
        return 'Letter (816x1056 px)';
      case 'Square (200x200 mm)':
        return 'Square (200x200 px)';
      default:
        return _paperOptions.contains(value) ? value : 'A4 (794x1123 px)';
    }
  }

  Size _paperDimensionsPx() {
    switch (_normalizedPaper(_selectedPaper)) {
      case 'A3 (1123x1587 px)':
        return const Size(1123, 1587);
      case 'A5 (559x794 px)':
        return const Size(559, 794);
      case 'Letter (816x1056 px)':
        return const Size(816, 1056);
      case 'Square (200x200 px)':
        return const Size(200, 200);
      case 'Custom':
        if (_customWidthMm <= 0 || _customHeightMm <= 0) {
          return const Size(794, 1123);
        }
        return Size(_customWidthMm, _customHeightMm);
      default:
        return const Size(794, 1123);
    }
  }

  /// Full oriented canvas size in design pixels.
  Size _paperOrientedCanvasSize() {
    final base = _paperDimensionsPx();
    final shortSide = base.width < base.height ? base.width : base.height;
    final longSide = base.width > base.height ? base.width : base.height;
    final rawWidth = _portrait ? shortSide : longSide;
    final rawHeight = _portrait ? longSide : shortSide;
    return Size(rawWidth, rawHeight);
  }

  Widget _buildCertificateCanvas({
    required Size canvasSize,
    required ImageProvider<Object>? backgroundImageProvider,
  }) {
    return Container(
      width: canvasSize.width,
      height: canvasSize.height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: const Color(0xFFCFD8DC),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            blurRadius: 24,
            color: Color(0x33000000),
            offset: Offset(0, 12),
          ),
        ],
        image: backgroundImageProvider == null
            ? null
            : DecorationImage(
                image: backgroundImageProvider,
                fit: BoxFit.cover,
              ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < _layers.length; i++)
            _buildLayerItem(
              _layers[i],
              canvasSize,
              i == _selectedLayerIndex ||
                  _selectedLayerIds.contains(_layers[i].id),
            ),
        ],
      ),
    );
  }

  /// Scales the canvas to the full preview width; scrolls vertically when needed.
  Widget _buildScaledCertificatePreview({
    required Size canvasSize,
    required ImageProvider<Object>? backgroundImageProvider,
    required double viewW,
    required double viewH,
  }) {
    if (viewW <= 0 || viewH <= 0 || canvasSize.width <= 0) {
      return const SizedBox.shrink();
    }

    final scaledHeight = canvasSize.height * (viewW / canvasSize.width);
    final preview = SizedBox(
      width: viewW,
      height: scaledHeight,
      child: FittedBox(
        fit: BoxFit.fitWidth,
        alignment: Alignment.topCenter,
        child: _buildCertificateCanvas(
          canvasSize: canvasSize,
          backgroundImageProvider: backgroundImageProvider,
        ),
      ),
    );

    if (scaledHeight <= viewH) {
      return Align(alignment: Alignment.topCenter, child: preview);
    }

    return SingleChildScrollView(
      primary: false,
      child: preview,
    );
  }

  String _resolveTemplateText(String value) {
    final subjectPronoun = _selectedTemplateGender == 'Female' ? 'She' : 'He';
    final possessivePronoun = _selectedTemplateGender == 'Female'
        ? 'Her'
        : 'His';
    final dateOnly = DateTime.now()
        .toLocal()
        .toIso8601String()
        .split('T')
        .first;
    return value
        .replaceAll('{{date}}', dateOnly)
        .replaceAll('{{subjectPronoun}}', subjectPronoun)
        .replaceAll('{{possessivePronoun}}', possessivePronoun);
  }

  Future<void> _pickBackgroundImage() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (!mounted || picked == null || picked.files.isEmpty) return;

    final file = picked.files.first;
    if (file.bytes == null || file.bytes!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load selected image')),
      );
      return;
    }

    setState(() {
      _backgroundImageBytes = file.bytes;
      _backgroundImageUrl = null;
    });
  }

  void _addTextLayer() {
    setState(() {
      final id = 'layer_${_idSeq++}';
      _layers.add(
        _TemplateLayer(
          id: id,
          kind: _LayerKind.text,
          name: '{{dynamic_field}}',
          text: '{{dynamic_field}}',
          offset: Offset(
            80 + (_layers.length * 14),
            90 + (_layers.length * 12),
          ),
          fontSize: 32,
        ),
      );
      _selectedLayerIndex = _layers.length - 1;
      _syncLayerTextEditor();
    });
  }

  Future<void> _addImageLayer() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (!mounted || picked == null || picked.files.isEmpty) return;
    final file = picked.files.first;
    if (file.bytes == null || file.bytes!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load selected image')),
      );
      return;
    }

    setState(() {
      final id = 'layer_${_idSeq++}';
      _layers.add(
        _TemplateLayer(
          id: id,
          kind: _LayerKind.image,
          name: 'Image ${_layers.length + 1}',
          imageBytes: file.bytes,
          offset: Offset(
            100 + (_layers.length * 16),
            130 + (_layers.length * 10),
          ),
        ),
      );
      _selectedLayerIndex = _layers.length - 1;
      _syncLayerTextEditor();
    });
  }

  void _addDynamicField(_DynamicFieldSpec field) {
    final existingIndex = _layers.indexWhere(
      (layer) => _layerUsesField(layer, field),
    );
    if (existingIndex >= 0) {
      setState(() {
        _selectedLayerIndex = existingIndex;
        _syncLayerTextEditor();
      });
      return;
    }

    setState(() {
      final id = 'layer_${_idSeq++}';
      final token = _dynamicFieldToken(field);
      if (field.kind == _LayerKind.image) {
        _layers.add(
          _TemplateLayer(
            id: id,
            kind: _LayerKind.image,
            name: token,
            offset: Offset(
              80 + (_layers.length * 12),
              90 + (_layers.length * 10),
            ),
            placeholderKey: field.key,
          )
            ..imageWidth = 120
            ..imageHeight = 150,
        );
      } else {
        _layers.add(
          _TemplateLayer(
            id: id,
            kind: _LayerKind.text,
            name: token,
            text: token,
            offset: Offset(
              80 + (_layers.length * 14),
              90 + (_layers.length * 12),
            ),
            fontSize: 24,
            placeholderKey: field.key,
          )
            ..fontWeight = FontWeight.w700
            ..textColor = const Color(0xFF111827)
            ..textBoxWidth = 280,
        );
      }
      _selectedLayerIndex = _layers.length - 1;
      _syncLayerTextEditor();
    });
  }

  _TemplateLayer? get _selectedLayerOrNull {
    if (_layers.isEmpty) return null;
    if (_selectedLayerIndex < 0 || _selectedLayerIndex >= _layers.length) {
      return null;
    }
    return _layers[_selectedLayerIndex];
  }

  void _syncLayerTextEditor() {
    final layer = _selectedLayerOrNull;
    if (layer == null) {
      _inlineEditingLayerId = null;
      _imageWidthController.clear();
      _imageHeightController.clear();
      return;
    }
    if (layer.kind == _LayerKind.image) {
      _inlineEditingLayerId = null;
      _imageWidthController.text = layer.imageWidth.round().toString();
      _imageHeightController.text = layer.imageHeight.round().toString();
      return;
    }
    _imageWidthController.clear();
    _imageHeightController.clear();
    _layerTextController.text = layer.text ?? '';
    _layerTextController.selection = TextSelection.collapsed(
      offset: _layerTextController.text.length,
    );
  }

  void _toggleMultiLayerSelection(_TemplateLayer layer) {
    setState(() {
      if (_selectedLayerIds.contains(layer.id)) {
        _selectedLayerIds.remove(layer.id);
      } else {
        _selectedLayerIds.add(layer.id);
      }
      _selectedLayerIndex = _layers.indexOf(layer);
      _syncLayerTextEditor();
    });
  }

  bool get _allLayersSelected =>
      _layers.isNotEmpty &&
      _layers.every((layer) => _selectedLayerIds.contains(layer.id));

  bool get _someLayersSelected =>
      _layers.any((layer) => _selectedLayerIds.contains(layer.id));

  void _toggleSelectAllLayers() {
    setState(() {
      if (_allLayersSelected) {
        _selectedLayerIds.clear();
      } else {
        _selectedLayerIds
          ..clear()
          ..addAll(_layers.map((layer) => layer.id));
      }
    });
  }

  void _startInlineEdit(_TemplateLayer layer) {
    if (layer.kind != _LayerKind.text) return;
    _layerTextController.text = layer.text ?? '';
    _layerTextController.selection = TextSelection.collapsed(
      offset: _layerTextController.text.length,
    );
    _inlineEditingLayerId = layer.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _inlineEditFocusNode.requestFocus();
    });
  }

  void _stopInlineEdit() {
    _inlineEditingLayerId = null;
    _inlineEditFocusNode.unfocus();
  }

  void _applyTagToSelectedText(
    _TemplateLayer layer, {
    required String openTag,
    required String closeTag,
  }) {
    final text = _layerTextController.text;
    final selection = _layerTextController.selection;
    if (selection.start < 0 ||
        selection.end < 0 ||
        selection.start == selection.end) {
      return;
    }
    final start = selection.start < selection.end
        ? selection.start
        : selection.end;
    final end = selection.start < selection.end
        ? selection.end
        : selection.start;
    final selected = text.substring(start, end);
    final updated =
        text.substring(0, start) +
        openTag +
        selected +
        closeTag +
        text.substring(end);
    setState(() {
      _layerTextController.text = updated;
      _layerTextController.selection = TextSelection.collapsed(
        offset: start + openTag.length + selected.length + closeTag.length,
      );
      layer.text = updated;
      layer.name = updated.isEmpty ? 'Text layer' : updated;
    });
  }

  List<TextSpan> _buildInlineStyledSpans(String input, TextStyle baseStyle) {
    final spans = <TextSpan>[];
    final stack = <TextStyle>[baseStyle];
    final token = RegExp(
      r'(<\/?(?:strong|b|em|i|u)\s*>|<br\s*\/?>)',
      caseSensitive: false,
    );

    int cursor = 0;
    for (final match in token.allMatches(input)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(
            text: input.substring(cursor, match.start),
            style: stack.last,
          ),
        );
      }
      final tag = (match.group(0) ?? '').toLowerCase();
      if (tag.startsWith('<br')) {
        spans.add(TextSpan(text: '\n', style: stack.last));
      } else if (tag == '<b>' || tag == '<strong>') {
        stack.add(
          stack.last.merge(const TextStyle(fontWeight: FontWeight.w900)),
        );
      } else if (tag == '<i>' || tag == '<em>') {
        stack.add(
          stack.last.merge(const TextStyle(fontStyle: FontStyle.italic)),
        );
      } else if (tag == '<u>') {
        stack.add(
          stack.last.merge(
            const TextStyle(decoration: TextDecoration.underline),
          ),
        );
      } else if (tag == '</b>' ||
          tag == '</strong>' ||
          tag == '</i>' ||
          tag == '</em>' ||
          tag == '</u>') {
        if (stack.length > 1) {
          stack.removeLast();
        }
      }
      cursor = match.end;
    }
    if (cursor < input.length) {
      spans.add(TextSpan(text: input.substring(cursor), style: stack.last));
    }
    return spans;
  }

  void _deleteSelectedLayer() {
    if (_layers.isEmpty) return;
    setState(() {
      _layers.removeAt(_selectedLayerIndex);
      if (_layers.isEmpty) {
        _selectedLayerIndex = 0;
      } else if (_selectedLayerIndex >= _layers.length) {
        _selectedLayerIndex = _layers.length - 1;
      }
      _syncLayerTextEditor();
    });
  }

  void _duplicateSelectedLayer() {
    final source = _selectedLayerOrNull;
    if (source == null) return;

    final id = 'layer_${_idSeq++}';
    final duplicate =
        _TemplateLayer(
            id: id,
            kind: source.kind,
            name: '${source.name} copy',
            offset: Offset(source.offset.dx + 16, source.offset.dy + 16),
            text: source.text,
            imageBytes: source.imageBytes == null
                ? null
                : Uint8List.fromList(source.imageBytes!),
            fontSize: source.fontSize,
            placeholderKey: source.placeholderKey,
          )
          ..textColor = source.textColor
          ..fontWeight = source.fontWeight
          ..isItalic = source.isItalic
          ..isUnderlined = source.isUnderlined
          ..hasDashedBottomBorder = source.hasDashedBottomBorder
          ..textAlign = source.textAlign
          ..lineHeight = source.lineHeight
          ..letterSpacing = source.letterSpacing
          ..fontFamily = source.fontFamily
          ..textBoxWidth = source.textBoxWidth
          ..imageWidth = source.imageWidth
          ..imageHeight = source.imageHeight;

    setState(() {
      _layers.add(duplicate);
      _selectedLayerIndex = _layers.length - 1;
      _syncLayerTextEditor();
    });
  }

  Widget _photoPlaceholderBox(
    _TemplateLayer layer,
    double width,
    double height,
  ) {
    final label = layer.placeholderKey == 'participantPhoto'
        ? 'Participant photo'
        : (layer.name.trim().isEmpty ? 'Photo' : layer.name);
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFE8EEF6),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_outline,
            size: (height * 0.28).clamp(18, 42),
            color: const Color(0xFF64748B),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF475569),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _adjustSelectedImageSize({
    double widthDelta = 0,
    double heightDelta = 0,
  }) {
    final layer = _selectedLayerOrNull;
    if (layer == null || layer.kind != _LayerKind.image) return;
    setState(() {
      layer.imageWidth = (layer.imageWidth + widthDelta).clamp(40, 1000);
      layer.imageHeight = (layer.imageHeight + heightDelta).clamp(24, 700);
      _syncLayerTextEditor();
    });
  }

  void _applyImageSizeFromFields(_TemplateLayer layer) {
    final width = double.tryParse(_imageWidthController.text.trim());
    final height = double.tryParse(_imageHeightController.text.trim());
    setState(() {
      if (width != null) {
        layer.imageWidth = width.clamp(40, 1000);
      }
      if (height != null) {
        layer.imageHeight = height.clamp(24, 700);
      }
      _syncLayerTextEditor();
    });
  }

  /// "Applies to": optional competition + categories for this template.
  /// No competition = every competition; no categories = every other category.
  Widget _buildCategoryScopeSection(CertificateTemplateController c) {
    return Obx(() {
      final selected = c.selectedCategoryIds.toList();
      final compId = c.selectedCompetitionId.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'APPLIES TO COMPETITION',
            style: _sectionLabelStyle,
          ),
          const SizedBox(height: 6),
          _buildCompetitionField(c, compId),
          const SizedBox(height: 12),
          Text(
            'APPLIES TO CATEGORIES',
            style: _sectionLabelStyle,
          ),
          const SizedBox(height: 6),
          if (selected.isEmpty)
            Text(
              compId == null
                  ? 'All categories (general template)'
                  : 'All categories of this competition',
              style: TextStyle(color: _CertColors.textMuted, fontSize: 12),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: selected
                  .map(
                    (id) => InputChip(
                      label: Text(
                        c.categoryName(id),
                        style: TextStyle(
                          color: AppTheme.softTintText(),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: AppTheme.softTintSurface(),
                      side: BorderSide(color: AppTheme.accentBorder(0.4)),
                      deleteIconColor: AppTheme.softTintText(),
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onDeleted: () => c.toggleCategory(id, false),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _openCategoryPicker(c),
            icon: const Icon(Icons.category_outlined, size: 16),
            label: Text(
              selected.isEmpty ? 'Choose categories' : 'Edit categories',
              style: const TextStyle(fontSize: 12),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
              side: BorderSide(color: AppTheme.accentBorder(0.6)),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            compId == null
                ? 'Certificates for these categories use this design. '
                      'Click Save to apply.'
                : 'Only this competition uses this design; it takes '
                      'priority over all-competition templates. '
                      'Click Save to apply.',
            style: TextStyle(color: _CertColors.textHint, fontSize: 10),
          ),
        ],
      );
    });
  }

  /// Compact field that shows the chosen competition; tapping opens a
  /// searchable picker (a plain dropdown is unusable with many competitions).
  Widget _buildCompetitionField(CertificateTemplateController c, int? compId) {
    final label = compId == null
        ? 'All competitions'
        : c.competitionName(compId);
    return Material(
      color: _CertColors.field,
      shape: _headerShape(),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () => _openCompetitionPicker(c),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
          child: Row(
            children: [
              Icon(
                Icons.emoji_events_outlined,
                size: 18,
                color: _CertColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _CertColors.text, fontSize: 13),
                ),
              ),
              if (compId != null)
                IconButton(
                  tooltip: 'Use for all competitions',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close,
                    size: 16,
                    color: _CertColors.textMuted,
                  ),
                  onPressed: () => c.setSelectedCompetition(null),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    Icons.search,
                    size: 18,
                    color: _CertColors.textMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static String _fmtDate(DateTime? d) {
    if (d == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final l = d.toLocal();
    return '${l.day.toString().padLeft(2, '0')} ${months[l.month - 1]} ${l.year}';
  }

  Future<void> _openCompetitionPicker(CertificateTemplateController c) async {
    if (c.competitions.isEmpty) {
      await c.loadCompetitions();
    }
    if (!mounted) return;
    final current = c.selectedCompetitionId.value;
    final primary = AppTheme.primaryColor;
    var query = '';

    // Returns: null = dismissed, -1 = all competitions, otherwise competition id.
    final picked = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final q = query.trim().toLowerCase();
          final rows = c.competitions
              .where((e) => q.isEmpty || e.name.toLowerCase().contains(q))
              .toList();

          Widget tile({
            required int value,
            required String title,
            String? subtitle,
            IconData icon = Icons.emoji_events_outlined,
          }) {
            final selected = value == -1 ? current == null : current == value;
            return Material(
              color: selected
                  ? AppTheme.softTintSurface(primary)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => Navigator.of(ctx).pop(value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        size: 18,
                        color: selected ? primary : _CertColors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _CertColors.text,
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                            if (subtitle != null && subtitle.isNotEmpty)
                              Text(
                                subtitle,
                                style: TextStyle(
                                  color: _CertColors.textHint,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (selected)
                        Icon(Icons.check_circle, size: 18, color: primary),
                    ],
                  ),
                ),
              ),
            );
          }

          return Dialog(
            backgroundColor: _CertColors.panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480, maxHeight: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Select competition',
                            style: TextStyle(
                              color: _CertColors.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close,
                            color: _CertColors.textMuted,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      autofocus: true,
                      style: const TextStyle(color: _CertColors.text),
                      decoration: _darkFieldDecoration().copyWith(
                        prefixIcon: Icon(
                          Icons.search,
                          color: _CertColors.textMuted,
                        ),
                        hintText: 'Search competitions',
                        hintStyle: TextStyle(color: _CertColors.textHint),
                      ),
                      onChanged: (v) => setLocal(() => query = v),
                    ),
                    const SizedBox(height: 10),
                    if (q.isEmpty)
                      tile(
                        value: -1,
                        title: 'All competitions',
                        subtitle: 'Use this template for any competition',
                        icon: Icons.public,
                      ),
                    if (q.isEmpty)
                      Divider(color: _CertColors.border, height: 12),
                    Flexible(
                      child: rows.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                c.competitions.isEmpty
                                    ? 'No competitions found.'
                                    : 'No competition matches "$query".',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _CertColors.textMuted,
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: rows.length,
                              itemBuilder: (_, i) {
                                final e = rows[i];
                                final start = _fmtDate(e.startDate);
                                final end = _fmtDate(e.endDate);
                                final dates = start.isEmpty
                                    ? ''
                                    : (end.isEmpty || end == start
                                          ? start
                                          : '$start – $end');
                                return tile(
                                  value: e.id,
                                  title: e.name,
                                  subtitle: dates,
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (picked == null) return;
    await c.setSelectedCompetition(picked == -1 ? null : picked);
  }

  Future<void> _openCategoryPicker(CertificateTemplateController c) async {
    if (c.categories.isEmpty) {
      await c.loadCategories();
    }
    if (!mounted) return;
    final options = c.pickableCategories.toList();
    final compId = c.selectedCompetitionId.value;
    final draft = c.selectedCategoryIds.toSet();
    final result = await showDialog<Set<int>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          // Other templates already linked to each category (for a hint).
          final usedBy = <int, List<String>>{};
          for (final t in c.templates) {
            if (t.id == null || t.id == c.selectedTemplateId.value) continue;
            if (t.competitionId != compId) continue;
            for (final id in t.categoryIds) {
              usedBy.putIfAbsent(id, () => []).add(t.templateName);
            }
          }
          return AlertDialog(
            backgroundColor: _CertColors.panel,
            title: Text(
              compId == null
                  ? 'Applies to categories'
                  : 'Categories of ${c.competitionName(compId)}',
              style: const TextStyle(color: _CertColors.text, fontSize: 16),
            ),
            content: SizedBox(
              width: 380,
              height: 420,
              child: options.isEmpty
                  ? Center(
                      child: Text(
                        'No categories found.',
                        style: TextStyle(color: _CertColors.textMuted),
                      ),
                    )
                  : ListView(
                      children: options.map((cat) {
                        final others = usedBy[cat.id] ?? const [];
                        return CheckboxListTile(
                          dense: true,
                          value: draft.contains(cat.id),
                          activeColor: AppTheme.primaryColor,
                          checkColor: Colors.white,
                          side: BorderSide(color: _CertColors.textHint),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            cat.name,
                            style: const TextStyle(color: _CertColors.text),
                          ),
                          subtitle: others.isEmpty
                              ? null
                              : Text(
                                  'Also used by: ${others.join(', ')}',
                                  style: TextStyle(
                                    color: _CertColors.warning,
                                    fontSize: 11,
                                  ),
                                ),
                          onChanged: (v) => setLocal(() {
                            if (v == true) {
                              draft.add(cat.id);
                            } else {
                              draft.remove(cat.id);
                            }
                          }),
                        );
                      }).toList(),
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => setLocal(draft.clear),
                child: const Text('All categories'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(draft),
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null) {
      c.setSelectedCategories(result);
    }
  }

  Widget _buildDefaultFieldsDropdown() {
    const itemHeight = 40.0;
    const visibleCount = 5;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: _CertColors.field,
          shape: _headerShape(_defaultFieldsMenuOpen),
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () => setState(
              () => _defaultFieldsMenuOpen = !_defaultFieldsMenuOpen,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Select a field',
                      style: TextStyle(
                        color: _CertColors.textHint,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Icon(
                    _defaultFieldsMenuOpen
                        ? Icons.expand_less
                        : Icons.expand_more,
                    color: _CertColors.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_defaultFieldsMenuOpen) ...[
          const SizedBox(height: 4),
          Container(
            height: itemHeight * visibleCount,
            decoration: BoxDecoration(
              color: _CertColors.panel,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: _CertColors.border),
            ),
            child: PinnedVerticalScrollViewport(
              controller: _defaultFieldsScrollController,
              alwaysShowScrollbar: true,
              style: _kCertificateScrollbarStyle,
              child: ListView.builder(
                controller: _defaultFieldsScrollController,
                primary: false,
                itemExtent: itemHeight,
                itemCount: _kDefaultDynamicFields.length,
                itemBuilder: (context, index) {
                  final field = _kDefaultDynamicFields[index];
                  final onCanvas = _layers.any(
                    (layer) => _layerUsesField(layer, field),
                  );
                  return InkWell(
                    onTap: () {
                      _addDynamicField(field);
                      setState(() => _defaultFieldsMenuOpen = false);
                    },
                    child: Container(
                      color: onCanvas
                          ? AppTheme.softTintSurface()
                          : Colors.transparent,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        onCanvas ? '${field.label} (added)' : field.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: onCanvas
                              ? AppTheme.softTintText()
                              : _CertColors.text,
                          fontSize: 12,
                          fontWeight:
                              onCanvas ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Collapsed "Canvas setup" bar, e.g. "Custom · 1123 × 794 · Landscape";
  /// tap to show paper size, custom size and orientation.
  Widget _buildCanvasSetupHeader() {
    final paper = _normalizedPaper(_selectedPaper).split(' (').first;
    final size = _paperOrientedCanvasSize();
    final summary =
        '$paper · ${size.width.round()} × ${size.height.round()} · '
        '${_portrait ? 'Portrait' : 'Landscape'}';
    return Material(
      color: _CertColors.field,
      shape: _headerShape(_canvasSetupOpen),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () => setState(() => _canvasSetupOpen = !_canvasSetupOpen),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                _portrait ? Icons.crop_portrait : Icons.crop_landscape,
                size: 16,
                color: _CertColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  summary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _CertColors.text, fontSize: 12),
                ),
              ),
              Icon(
                _canvasSetupOpen ? Icons.expand_less : Icons.expand_more,
                color: _CertColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Dropdown-style header for the layers list: shows the selected layer and
  /// the layer count; tap to open/close the list.
  Widget _buildLayersDropdownHeader() {
    final selected = _selectedLayerOrNull;
    final IconData icon = selected == null
        ? Icons.layers_outlined
        : selected.kind == _LayerKind.image
        ? (selected.placeholderKey == 'participantPhoto'
              ? Icons.person_outline
              : Icons.image_outlined)
        : Icons.text_fields;
    return Material(
      color: _CertColors.field,
      shape: _headerShape(_layersMenuOpen),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () => setState(() => _layersMenuOpen = !_layersMenuOpen),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 16, color: _CertColors.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isMultiMoveMode
                      ? '${_selectedLayerIds.length} layers selected'
                      : (selected == null
                            ? 'Select a layer'
                            : _layerDisplayName(selected)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected == null
                        ? _CertColors.textHint
                        : _CertColors.text,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.chipBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_layers.length}',
                  style: TextStyle(
                    color: _CertColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                _layersMenuOpen ? Icons.expand_less : Icons.expand_more,
                color: _CertColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _layerDisplayName(_TemplateLayer layer) {
    if (layer.placeholderKey != null) {
      for (final field in _kDefaultDynamicFields) {
        if (field.key == layer.placeholderKey) return field.label;
      }
    }
    return layer.name;
  }

  Widget _buildImageSizePanel(_TemplateLayer layer) {
    final isPhoto = layer.placeholderKey == 'participantPhoto';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: _CertColors.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _CertColors.border),
        boxShadow: _floatingShadow,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
        children: [
          Text(
            isPhoto ? 'PHOTO SIZE' : 'IMAGE SIZE',
            style: const TextStyle(
              color: _CertColors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'W',
            style: TextStyle(color: _CertColors.textMuted, fontSize: 12),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 72,
            child: TextField(
              controller: _imageWidthController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: _CertColors.text, fontSize: 12),
              decoration: _panelFieldDecoration().copyWith(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
              ),
              onSubmitted: (_) => _applyImageSizeFromFields(layer),
              onEditingComplete: () => _applyImageSizeFromFields(layer),
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'H',
            style: TextStyle(color: _CertColors.textMuted, fontSize: 12),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 72,
            child: TextField(
              controller: _imageHeightController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: _CertColors.text, fontSize: 12),
              decoration: _panelFieldDecoration().copyWith(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
              ),
              onSubmitted: (_) => _applyImageSizeFromFields(layer),
              onEditingComplete: () => _applyImageSizeFromFields(layer),
            ),
          ),
          const SizedBox(width: 8),
          _styleIconButton(
            icon: Icons.remove,
            selected: false,
            onTap: () => _adjustSelectedImageSize(widthDelta: -10, heightDelta: -8),
          ),
          const SizedBox(width: 4),
          _styleIconButton(
            icon: Icons.add,
            selected: false,
            onTap: () => _adjustSelectedImageSize(widthDelta: 10, heightDelta: 8),
          ),
          const SizedBox(width: 8),
          Text(
            '${layer.imageWidth.round()} × ${layer.imageHeight.round()} px',
            style: const TextStyle(
              color: _CertColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _styleIconButton({
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    String? tooltip,
    bool outlined = false,
    Color? iconColor,
  }) {
    final button = InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: Container(
        width: 28,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primaryColor
              : (outlined ? Colors.transparent : _CertColors.field),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected
                ? AppTheme.primaryColor
                : (outlined ? _CertColors.borderStrong : _CertColors.border),
          ),
        ),
        child: Icon(
          icon,
          size: 15,
          color: selected
              ? Colors.white
              : (iconColor ?? _CertColors.textSecondary),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  Widget _buildTextStylePanel(_TemplateLayer layer) {
    const divider = SizedBox(
      height: 26,
      child: VerticalDivider(width: 14, thickness: 1, color: _CertColors.border),
    );
    const gap = SizedBox(width: 3);

    Future<void> pickColor() async {
      final picked = await showDialog<Color>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Pick text color'),
          content: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: const [
              Color(0xFF1F2A44),
              Color(0xFFFFFFFF),
              Color(0xFF0EA5E9),
              Color(0xFFEF4444),
              Color(0xFF16A34A),
              Color(0xFFF59E0B),
            ].map((c) => _ColorDot(color: c)).toList(),
          ),
        ),
      );
      if (picked != null) setState(() => layer.textColor = picked);
    }

    void changeSize(double delta) => setState(() {
      layer.fontSize = (layer.fontSize + delta).clamp(10, 120);
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      decoration: BoxDecoration(
        color: _CertColors.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _CertColors.border),
        boxShadow: _floatingShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 0,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Content + font
              SizedBox(
                width: 170,
                height: 28,
                child: TextField(
                  controller: _layerTextController,
                  onChanged: (v) {
                    setState(() {
                      layer.text = v;
                      layer.name = v.isEmpty ? 'Text layer' : v;
                    });
                  },
                  style: const TextStyle(color: _CertColors.text, fontSize: 12),
                  decoration: _panelFieldDecoration().copyWith(
                    hintText: 'Text',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 92,
                height: 28,
                child: DropdownButtonFormField<String>(
                  initialValue: layer.fontFamily,
                  isExpanded: true,
                  isDense: true,
                  iconSize: 16,
                  dropdownColor: _CertColors.panel,
                  style: const TextStyle(color: _CertColors.text, fontSize: 12),
                  decoration: _panelFieldDecoration().copyWith(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Inter', child: Text('Inter')),
                    DropdownMenuItem(value: 'Roboto', child: Text('Roboto')),
                    DropdownMenuItem(value: 'Serif', child: Text('Serif')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => layer.fontFamily = v);
                  },
                ),
              ),
              divider,
              // Whole-layer styles
              _styleIconButton(
                icon: Icons.format_align_left,
                tooltip: 'Align left',
                selected: layer.textAlign == TextAlign.left,
                onTap: () => setState(() => layer.textAlign = TextAlign.left),
              ),
              gap,
              _styleIconButton(
                icon: Icons.format_align_center,
                tooltip: 'Align center',
                selected: layer.textAlign == TextAlign.center,
                onTap: () =>
                    setState(() => layer.textAlign = TextAlign.center),
              ),
              gap,
              _styleIconButton(
                icon: Icons.format_align_right,
                tooltip: 'Align right',
                selected: layer.textAlign == TextAlign.right,
                onTap: () => setState(() => layer.textAlign = TextAlign.right),
              ),
              divider,
              _styleIconButton(
                icon: Icons.format_bold,
                tooltip: 'Bold (whole text)',
                selected: layer.fontWeight == FontWeight.w700,
                onTap: () => setState(() {
                  layer.fontWeight = layer.fontWeight == FontWeight.w700
                      ? FontWeight.w500
                      : FontWeight.w700;
                }),
              ),
              gap,
              _styleIconButton(
                icon: Icons.format_italic,
                tooltip: 'Italic (whole text)',
                selected: layer.isItalic,
                onTap: () => setState(() => layer.isItalic = !layer.isItalic),
              ),
              gap,
              _styleIconButton(
                icon: Icons.format_underlined,
                tooltip: 'Underline (whole text)',
                selected: layer.isUnderlined,
                onTap: () =>
                    setState(() => layer.isUnderlined = !layer.isUnderlined),
              ),
              gap,
              _styleIconButton(
                icon: Icons.border_bottom,
                tooltip: 'Dotted line under text',
                selected: layer.hasDashedBottomBorder,
                onTap: () => setState(
                  () => layer.hasDashedBottomBorder =
                      !layer.hasDashedBottomBorder,
                ),
              ),
              divider,
              // Selected-text formatting (wraps the selection in tags)
              _styleIconButton(
                icon: Icons.format_bold,
                tooltip: 'Bold selected words',
                selected: false,
                outlined: true,
                onTap: () => _applyTagToSelectedText(
                  layer,
                  openTag: '<b>',
                  closeTag: '</b>',
                ),
              ),
              gap,
              _styleIconButton(
                icon: Icons.format_italic,
                tooltip: 'Italic selected words',
                selected: false,
                outlined: true,
                onTap: () => _applyTagToSelectedText(
                  layer,
                  openTag: '<em>',
                  closeTag: '</em>',
                ),
              ),
              gap,
              _styleIconButton(
                icon: Icons.format_underlined,
                tooltip: 'Underline selected words',
                selected: false,
                outlined: true,
                onTap: () => _applyTagToSelectedText(
                  layer,
                  openTag: '<u>',
                  closeTag: '</u>',
                ),
              ),
              divider,
              // Color + size
              Tooltip(
                message: 'Text color',
                child: InkWell(
                  onTap: pickColor,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: layer.textColor,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _CertColors.borderStrong),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _styleIconButton(
                icon: Icons.remove,
                tooltip: 'Smaller',
                selected: false,
                onTap: () => changeSize(-1),
              ),
              Container(
                width: 34,
                alignment: Alignment.center,
                child: Text(
                  '${layer.fontSize.toInt()}',
                  style: const TextStyle(
                    color: _CertColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _styleIconButton(
                icon: Icons.add,
                tooltip: 'Bigger',
                selected: false,
                onTap: () => changeSize(1),
              ),
              divider,
              _styleIconButton(
                icon: Icons.copy_outlined,
                tooltip: 'Duplicate layer',
                selected: false,
                iconColor: _CertColors.textSecondary,
                onTap: _duplicateSelectedLayer,
              ),
              gap,
              _styleIconButton(
                icon: Icons.delete_outline,
                tooltip: 'Delete layer',
                selected: false,
                iconColor: _CertColors.danger,
                onTap: _deleteSelectedLayer,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: _compactSlider(
                  label: 'Line height',
                  value: layer.lineHeight,
                  min: 0.9,
                  max: 2.0,
                  display: layer.lineHeight.toStringAsFixed(1),
                  onChanged: (v) => setState(() => layer.lineHeight = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _compactSlider(
                  label: 'Spacing',
                  value: layer.letterSpacing,
                  min: 0,
                  max: 20,
                  display: '${layer.letterSpacing.toStringAsFixed(0)}px',
                  onChanged: (v) => setState(() => layer.letterSpacing = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _compactSlider(
                  label: 'Width',
                  value: layer.textBoxWidth.clamp(80.0, 1400.0),
                  min: 80,
                  max: 1400,
                  display: '${layer.textBoxWidth.toStringAsFixed(0)}px',
                  onChanged: (v) => setState(() => layer.textBoxWidth = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Label + thin slider + value on one short line.
  Widget _compactSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required String display,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: _CertColors.textMuted,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 26,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppTheme.primaryColor,
                inactiveTrackColor: _CertColors.border,
                thumbColor: AppTheme.primaryColor,
                overlayColor: AppTheme.accentHover(),
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              ),
              child: Slider(
                min: min,
                max: max,
                value: value.clamp(min, max),
                onChanged: onChanged,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(
            display,
            textAlign: TextAlign.right,
            style: const TextStyle(color: _CertColors.textMuted, fontSize: 11),
          ),
        ),
      ],
    );
  }

  Widget _buildLayerItem(_TemplateLayer layer, Size canvasSize, bool selected) {
    final boxWidth = layer.kind == _LayerKind.image
        ? layer.imageWidth
        : layer.textBoxWidth;
    final boxHeight = layer.kind == _LayerKind.image ? layer.imageHeight : 40.0;
    final maxLeft = (canvasSize.width - boxWidth).clamp(0.0, canvasSize.width);
    final maxTop = (canvasSize.height - boxHeight).clamp(0.0, canvasSize.height);
    return Positioned(
      left: layer.offset.dx.clamp(0.0, maxLeft),
      top: layer.offset.dy.clamp(0.0, maxTop),
      child: GestureDetector(
        onPanUpdate: (d) {
          setState(() {
            if (_inlineEditingLayerId == layer.id) {
              _stopInlineEdit();
            }
            final moveIds = <String>{
              if (_isMultiMoveMode &&
                  _selectedLayerIds.contains(layer.id) &&
                  _selectedLayerIds.isNotEmpty)
                ..._selectedLayerIds
              else
                layer.id,
            };
            for (final id in moveIds) {
              final idx = _layers.indexWhere((l) => l.id == id);
              if (idx < 0) continue;
              final current = _layers[idx];
              final itemWidth = current.kind == _LayerKind.image
                  ? current.imageWidth
                  : current.textBoxWidth;
              final itemHeight = current.kind == _LayerKind.image
                  ? current.imageHeight
                  : 40.0;
              current.offset = Offset(
                (current.offset.dx + d.delta.dx).clamp(
                  0.0,
                  (canvasSize.width - itemWidth).clamp(0.0, canvasSize.width),
                ),
                (current.offset.dy + d.delta.dy).clamp(
                  0.0,
                  (canvasSize.height - itemHeight).clamp(0.0, canvasSize.height),
                ),
              );
            }
          });
        },
        onTap: () {
          if (_isMultiMoveMode) {
            _toggleMultiLayerSelection(layer);
            return;
          }
          setState(() {
            _selectedLayerIndex = _layers.indexOf(layer);
            _syncLayerTextEditor();
          });
        },
        onDoubleTap: layer.kind == _LayerKind.text
            ? () => setState(() {
                _selectedLayerIndex = _layers.indexOf(layer);
                _startInlineEdit(layer);
              })
            : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            layer.kind == _LayerKind.text
                ? _buildTextLayerContent(layer, selected)
                : _buildImageLayerContent(layer),
            if (selected)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppTheme.primaryColor,
                        width: 1.6,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            if (selected && layer.kind == _LayerKind.image)
              Positioned(
                right: 0,
                top: 0,
                child: _buildImageLayerToolbar(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextLayerContent(_TemplateLayer layer, bool selected) {
    final textStyle = TextStyle(
      fontSize: layer.fontSize,
      fontWeight: layer.fontWeight,
      fontStyle: layer.isItalic ? FontStyle.italic : FontStyle.normal,
      decoration: layer.isUnderlined
          ? TextDecoration.underline
          : TextDecoration.none,
      color: layer.textColor,
      fontFamily: layer.fontFamily,
      height: layer.lineHeight,
      leadingDistribution: TextLeadingDistribution.even,
      letterSpacing: layer.letterSpacing,
    );
    return SizedBox(
      width: layer.textBoxWidth,
      child: selected && _inlineEditingLayerId == layer.id
          ? TextField(
              controller: _layerTextController,
              focusNode: _inlineEditFocusNode,
              autofocus: true,
              maxLines: 1,
              textAlign: layer.textAlign,
              onChanged: (v) {
                setState(() {
                  layer.text = v;
                  layer.name = v.isEmpty ? 'Text layer' : v;
                });
              },
              onSubmitted: (_) => setState(_stopInlineEdit),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isCollapsed: true,
              ),
              style: textStyle,
            )
          : Stack(
              fit: StackFit.passthrough,
              children: [
                Text.rich(
                  TextSpan(
                    children: _buildInlineStyledSpans(
                      _resolveTemplateText(layer.text ?? ''),
                      textStyle,
                    ),
                  ),
                  textAlign: layer.textAlign,
                  softWrap: false,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                ),
                if (layer.hasDashedBottomBorder)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final count = (constraints.maxWidth / 8).floor();
                        return Row(
                          children: List.generate(count, (i) {
                            return Container(
                              width: 4,
                              height: 1,
                              margin: const EdgeInsets.only(right: 4),
                              color: layer.textColor,
                            );
                          }),
                        );
                      },
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildImageLayerContent(_TemplateLayer layer) {
    final imageWidth = layer.imageWidth.clamp(40.0, 1000.0);
    final imageHeight = layer.imageHeight.clamp(24.0, 700.0);
    return SizedBox(
      width: imageWidth,
      height: imageHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: (layer.imageBytes == null || layer.imageBytes!.isEmpty)
            ? _photoPlaceholderBox(layer, imageWidth, imageHeight)
            : Image.memory(
                layer.imageBytes!,
                width: imageWidth,
                height: imageHeight,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) =>
                    _photoPlaceholderBox(layer, imageWidth, imageHeight),
              ),
      ),
    );
  }

  Widget _buildImageLayerToolbar() {
    return Material(
      color: _CertColors.panel,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _CertColors.border),
          boxShadow: _floatingShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _styleIconButton(
              icon: Icons.width_normal,
              selected: false,
              onTap: () => _adjustSelectedImageSize(widthDelta: -10),
            ),
            const SizedBox(width: 4),
            _styleIconButton(
              icon: Icons.height,
              selected: false,
              onTap: () => _adjustSelectedImageSize(heightDelta: -8),
            ),
            const SizedBox(width: 4),
            _styleIconButton(
              icon: Icons.add,
              selected: false,
              onTap: () => _adjustSelectedImageSize(
                widthDelta: 10,
                heightDelta: 8,
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: _deleteSelectedLayer,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                width: 34,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _CertColors.dangerSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.delete_outline,
                  size: 16,
                  color: _CertColors.danger,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 760;
    final primary = AppTheme.primaryColor;

    return Obx(() {
      if (c.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      final canvasSize = _paperOrientedCanvasSize();
      final selectedLayer = _selectedLayerOrNull;
      final ImageProvider<Object>? backgroundImageProvider =
          _backgroundImageBytes != null
          ? MemoryImage(_backgroundImageBytes!)
          : (_backgroundImageUrl == null || _backgroundImageUrl!.isEmpty)
          ? null
          : NetworkImage(_backgroundImageUrl!);

      final Widget designer = Container(
        color: _CertColors.page,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: isMobile ? 200 : 250,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              decoration: const BoxDecoration(
                color: _CertColors.panel,
                border: Border(right: BorderSide(color: _CertColors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: PinnedVerticalScrollViewport(
                      controller: _sidebarScrollController,
                      style: _kCertificateScrollbarStyle,
                      child: SingleChildScrollView(
                        controller: _sidebarScrollController,
                        primary: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                  Text(
                    'CANVAS SETUP',
                    style: _sectionLabelStyle,
                  ),
                  const SizedBox(height: 8),
                  _buildCanvasSetupHeader(),
                  if (_canvasSetupOpen) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _normalizedPaper(_selectedPaper),
                    dropdownColor: _CertColors.panel,
                    decoration: _darkFieldDecoration(),
                    style: const TextStyle(color: _CertColors.text),
                    items: const [
                      DropdownMenuItem(
                        value: 'A4 (794x1123 px)',
                        child: Text('A4 (794x1123 px)'),
                      ),
                      DropdownMenuItem(
                        value: 'A3 (1123x1587 px)',
                        child: Text('A3 (1123x1587 px)'),
                      ),
                      DropdownMenuItem(
                        value: 'A5 (559x794 px)',
                        child: Text('A5 (559x794 px)'),
                      ),
                      DropdownMenuItem(
                        value: 'Letter (816x1056 px)',
                        child: Text('Letter (816x1056 px)'),
                      ),
                      DropdownMenuItem(
                        value: 'Square (200x200 px)',
                        child: Text('Square (200x200 px)'),
                      ),
                      DropdownMenuItem(value: 'Custom', child: Text('Custom')),
                    ],
                    onChanged: (v) => setState(
                      () => _selectedPaper = _normalizedPaper(
                        v ?? _selectedPaper,
                      ),
                    ),
                  ),
                  if (_normalizedPaper(_selectedPaper) == 'Custom') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _customWidthMmController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}$'),
                              ),
                            ],
                            style: const TextStyle(
                              color: _CertColors.text,
                              fontSize: 13,
                            ),
                            decoration: _darkFieldDecoration().copyWith(
                              labelText: 'WIDTH (PX)',
                              labelStyle: TextStyle(
                                color: _CertColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                            onChanged: (value) {
                              final parsed = double.tryParse(value);
                              if (parsed == null || parsed <= 0) return;
                              setState(() => _customWidthMm = parsed);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _customHeightMmController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}$'),
                              ),
                            ],
                            style: const TextStyle(
                              color: _CertColors.text,
                              fontSize: 13,
                            ),
                            decoration: _darkFieldDecoration().copyWith(
                              labelText: 'HEIGHT (PX)',
                              labelStyle: TextStyle(
                                color: _CertColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                            onChanged: (value) {
                              final parsed = double.tryParse(value);
                              if (parsed == null || parsed <= 0) return;
                              setState(() => _customHeightMm = parsed);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: _CertColors.field,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: _CertColors.border),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => setState(() => _portrait = true),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              backgroundColor: _portrait
                                  ? AppTheme.primaryColor
                                  : Colors.transparent,
                              foregroundColor: _portrait
                                  ? Colors.white
                                  : _CertColors.textSecondary,
                            ),
                            child: const Text(
                              'Portrait',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => setState(() => _portrait = false),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              backgroundColor: !_portrait
                                  ? AppTheme.primaryColor
                                  : Colors.transparent,
                              foregroundColor: !_portrait
                                  ? Colors.white
                                  : _CertColors.textSecondary,
                            ),
                            child: const Text(
                              'Landscape',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'ADD ELEMENTS',
                    style: _sectionLabelStyle,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _addTextLayer,
                          icon: const Icon(Icons.text_fields, size: 18),
                          label: const Text('Text'),
                          style: _darkButtonStyle(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _addImageLayer,
                          icon: const Icon(Icons.image_outlined, size: 18),
                          label: const Text('Image'),
                          style: _darkButtonStyle(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'BACKGROUND IMAGE',
                    style: _sectionLabelStyle,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _pickBackgroundImage,
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: const Text('Upload Background'),
                    style: _darkButtonStyle(),
                  ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'DEFAULT FIELDS',
                    style: _sectionLabelStyle,
                  ),
                  const SizedBox(height: 8),
                  _buildDefaultFieldsDropdown(),
                  const SizedBox(height: 12),
                  Text(
                    'LAYERS',
                    style: _sectionLabelStyle,
                  ),
                  const SizedBox(height: 8),
                  _buildLayersDropdownHeader(),
                  if (_layersMenuOpen) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Switch(
                        value: _isMultiMoveMode,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppTheme.primaryColor,
                        onChanged: (v) => setState(() {
                          _multiMoveMode = v;
                          if (!v) {
                            _selectedLayerIds.clear();
                          }
                        }),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Multi move',
                        style: TextStyle(
                          color: _CertColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_isMultiMoveMode) ...[
                        const SizedBox(width: 8),
                        Text(
                          '(${_selectedLayerIds.length} selected)',
                          style: TextStyle(
                            color: _CertColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: _CertColors.panel,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _CertColors.border),
                      ),
                      child: _layers.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                'Click a default field to add it to the template.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _CertColors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : Column(
                              children: [
                                if (_isMultiMoveMode)
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      4,
                                      4,
                                      0,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Select all',
                                            style: TextStyle(
                                              color: _CertColors.textSecondary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        Checkbox(
                                          tristate: true,
                                          value: _allLayersSelected
                                              ? true
                                              : (_someLayersSelected
                                                    ? null
                                                    : false),
                                          onChanged: (_) =>
                                              _toggleSelectAllLayers(),
                                          activeColor: AppTheme.primaryColor,
                                          side: BorderSide(
                                            color: _CertColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                Expanded(
                                  child: PinnedVerticalScrollViewport(
                                    controller: _layersScrollController,
                                    alwaysShowScrollbar: true,
                                    style: _kCertificateScrollbarStyle,
                                    child: ListView.builder(
                                      controller: _layersScrollController,
                                      primary: false,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      itemCount: _layers.length,
                                      itemBuilder: (_, i) {
                                        final layer = _layers[i];
                                        final selected =
                                            i == _selectedLayerIndex;
                                        return ListTile(
                                          dense: true,
                                          selected: selected,
                                          selectedTileColor: AppTheme.softTintSurface(),
                                          leading: Icon(
                                            layer.kind == _LayerKind.image
                                                ? (layer.placeholderKey ==
                                                          'participantPhoto'
                                                      ? Icons.person_outline
                                                      : Icons.image_outlined)
                                                : Icons.text_fields,
                                            color: selected
                                                ? AppTheme.primaryColor
                                                : _CertColors.textMuted,
                                            size: 18,
                                          ),
                                          title: Text(
                                            _layerDisplayName(layer),
                                            style: TextStyle(
                                              color: selected
                                                  ? _CertColors.text
                                                  : _CertColors.textSecondary,
                                              fontSize: 12,
                                              fontWeight: selected
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                            ),
                                          ),
                                          trailing: _isMultiMoveMode
                                              ? Checkbox(
                                                  activeColor:
                                                      AppTheme.primaryColor,
                                                  value: _selectedLayerIds
                                                      .contains(layer.id),
                                                  onChanged: (_) =>
                                                      _toggleMultiLayerSelection(
                                                        layer,
                                                      ),
                                                )
                                              : null,
                                          onTap: () {
                                            if (_isMultiMoveMode) {
                                              _toggleMultiLayerSelection(
                                                layer,
                                              );
                                              return;
                                            }
                                            setState(() {
                                              _selectedLayerIndex = i;
                                              _syncLayerTextEditor();
                                              _layersMenuOpen = false;
                                            });
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: Container(
                color: _CertColors.workspace,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (selectedLayer?.kind == _LayerKind.text) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: _buildTextStylePanel(selectedLayer!),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (selectedLayer?.kind == _LayerKind.image) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                        child: _buildImageSizePanel(selectedLayer!),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, previewConstraints) {
                          return _buildScaledCertificatePreview(
                            canvasSize: canvasSize,
                            backgroundImageProvider: backgroundImageProvider,
                            viewW: previewConstraints.maxWidth,
                            viewH: previewConstraints.maxHeight,
                          );
                        },
                      ),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        color: _CertColors.panel,
                        border: Border(
                          top: BorderSide(color: _CertColors.border),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: _BottomActions(
                        c: c,
                        onSave: _onSave,
                        onCancel: _onCancel,
                        primary: primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

      return Container(
        color: _CertColors.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStepBar(c, primary, isMobile),
            Expanded(
              child: _step == 0
                  ? _buildConfigurationStep(
                      c,
                      canvasSize: canvasSize,
                      backgroundImageProvider: backgroundImageProvider,
                      isMobile: isMobile,
                      primary: primary,
                    )
                  : designer,
            ),
          ],
        ),
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Step 1: configuration
  // ---------------------------------------------------------------------------

  void _goToStep(int step) {
    if (_step == step) return;
    if (step == 0) {
      // Keep canvas edits in the model while the user is on the config step.
      _persistDesignerToBackendModel(_c);
    }
    setState(() => _step = step);
  }

  Future<void> _selectTemplate(CertificateTemplateController c, int id) async {
    if (c.selectedTemplateId.value == id) return;
    await c.selectTemplateById(id);
    _ensureSelectedTemplateBody(c, id: id);
    _designerHydrated = false;
    _hydrateFromController(c, force: true);
    if (mounted) setState(() {});
  }

  void _startNewTemplate(CertificateTemplateController c) {
    c.createNewTemplateDraft();
    _clearDesignerCanvas();
    _designerHydrated = true;
    _canvasNameController.text = c.templateName.text;
    _persistDesignerToBackendModel(c);
    _syncLayerTextEditor();
    setState(() {});
  }

  void _duplicateTemplate(CertificateTemplateController c) {
    _persistDesignerToBackendModel(c);
    c.createDuplicateTemplateDraft(sourceName: _canvasNameController.text);
    _canvasNameController.text = c.templateName.text;
    setState(() {});
  }

  Future<void> _deleteTemplate(CertificateTemplateController c) async {
    final name = _canvasNameController.text.trim();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete template?'),
        content: Text(
          '"${name.isEmpty ? 'This template' : name}" will be removed. '
          'Certificates it covered will fall back to another matching template.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await c.deleteSelectedTemplate();
    _designerHydrated = false;
    _hydrateFromController(c, force: true);
    if (mounted) setState(() {});
  }

  Widget _buildStepBar(
    CertificateTemplateController c,
    Color primary,
    bool isMobile,
  ) {
    Widget pill(int index, String title, String subtitle) {
      final active = _step == index;
      final done = _step > index;
      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _goToStep(index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: active ? AppTheme.softTintSurface(primary) : _CertColors.panel,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? primary : _CertColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: active || done
                    ? primary
                    : AppColors.chipBackground,
                child: done
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: active ? Colors.white : _CertColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: active ? _CertColors.text : _CertColors.textMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (!isMobile)
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: _CertColors.textHint,
                        fontSize: 10,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: _CertColors.panel,
        border: Border(bottom: BorderSide(color: _CertColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          pill(0, 'Configuration', 'Template, competition & categories'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.chevron_right, color: _CertColors.borderStrong),
          ),
          pill(1, 'Design', 'Background, fields & layout'),
          const SizedBox(width: 16),
          if (_step == 1)
            Expanded(
              child: Obx(
                () => Text(
                  'Editing: ${_scopeTitle(c)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: _CertColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            const Spacer(),
          if (_step == 1) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => _goToStep(0),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Configuration'),
              style: TextButton.styleFrom(
                foregroundColor: _CertColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// "Gold Winner · 108 Days Challenge · 108 ASANAS" for the template being edited.
  String _scopeTitle(CertificateTemplateController c) {
    final name = c.templateName.text.trim().isEmpty
        ? 'Untitled template'
        : c.templateName.text.trim();
    final compId = c.selectedCompetitionId.value;
    final comp = compId == null
        ? 'All competitions'
        : c.competitionName(compId);
    final cats = c.selectedCategoryIds.isEmpty
        ? 'All categories'
        : c.selectedCategoryIds.map(c.categoryName).join(', ');
    return '$name · $comp · $cats';
  }

  Widget _buildConfigurationStep(
    CertificateTemplateController c, {
    required Size canvasSize,
    required ImageProvider<Object>? backgroundImageProvider,
    required bool isMobile,
    required Color primary,
  }) {
    final list = _buildTemplateListPanel(c, primary);
    final details = _buildTemplateDetailsPanel(
      c,
      canvasSize: canvasSize,
      backgroundImageProvider: backgroundImageProvider,
      primary: primary,
    );
    final body = isMobile
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 230, child: list),
              Expanded(child: details),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 320, child: list),
              Expanded(child: details),
            ],
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: body),
        Container(
          decoration: const BoxDecoration(
            color: _CertColors.panel,
            border: Border(top: BorderSide(color: _CertColors.border)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Obx(
            () => Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: c.isSaving.value ? null : _onCancel,
                  style: TextButton.styleFrom(
                    foregroundColor: _CertColors.textMuted,
                  ),
                  child: const Text('Cancel'),
                ),
                OutlinedButton.icon(
                  onPressed: c.isSaving.value ? null : _onSave,
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: const Text('Save'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _goToStep(1),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Next: Design certificate'),
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _downloadLabel(bool participation, bool winner) {
    if (participation && winner) return 'Download: All participants + Winners';
    if (participation) return 'Download: All participants';
    if (winner) return 'Download: Winners only';
    return 'Download: Off';
  }

  /// Who can download a certificate made with this template.
  Widget _buildDownloadOptionsSection(
    CertificateTemplateController c,
    Color primary,
  ) {
    Widget option({
      required IconData icon,
      required String title,
      required String subtitle,
      required RxBool value,
    }) {
      final on = value.value;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
        decoration: BoxDecoration(
          color: on ? AppTheme.softTintSurface(primary) : _CertColors.panel,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: on ? primary.withValues(alpha: 0.6) : _CertColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: on ? primary : _CertColors.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _CertColors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: _CertColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Transform.scale(
              scale: 0.8,
              child: Switch(
                value: on,
                activeThumbColor: Colors.white,
                activeTrackColor: primary,
                onChanged: (v) {
                  value.value = v;
                  // Refresh the card's download line in the list.
                  setState(() {});
                },
              ),
            ),
          ],
        ),
      );
    }

    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'CERTIFICATE DOWNLOAD',
            style: _sectionLabelStyle,
          ),
          const SizedBox(height: 6),
          option(
            icon: Icons.groups_outlined,
            title: 'Participation certificate · All participants',
            subtitle:
                'Participants of the competition/categories above can download '
                'it once results are published (count categories: after the last day).',
            value: c.participationCertificateEnabled,
          ),
          option(
            icon: Icons.emoji_events_outlined,
            title: 'Winner certificate · Prize winners only',
            subtitle:
                'Top participants (prize winners) can download their own prize '
                'certificate once results are published.',
            value: c.winnerCertificateEnabled,
          ),
          Text(
            'Turn on one or both. Use separate templates for a different '
            'participation and winner design. Click Save to apply.',
            style: TextStyle(color: _CertColors.textHint, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateListPanel(
    CertificateTemplateController c,
    Color primary,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: _CertColors.panel,
        border: Border(right: BorderSide(color: _CertColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Obx(() {
        final rows = c.templates.where((t) => t.id != null).toList();
        final selectedId = c.selectedTemplateId.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'TEMPLATES (${rows.length})',
                    style: TextStyle(
                      color: _CertColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _startNewTemplate(c),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('New', style: TextStyle(fontSize: 12)),
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                children: [
                  if (selectedId == null)
                    _templateCard(
                      c,
                      primary: primary,
                      selected: true,
                      name: c.templateName.text.trim().isEmpty
                          ? 'New template'
                          : c.templateName.text.trim(),
                      unsaved: true,
                      competitionLabel: c.selectedCompetitionId.value == null
                          ? 'All competitions'
                          : c.competitionName(c.selectedCompetitionId.value!),
                      categoryLabel: c.selectedCategoryIds.isEmpty
                          ? 'All categories'
                          : c.selectedCategoryIds
                                .map(c.categoryName)
                                .join(', '),
                      downloadLabel: _downloadLabel(
                        c.participationCertificateEnabled.value,
                        c.winnerCertificateEnabled.value,
                      ),
                      onTap: null,
                    ),
                  ...rows.map((t) {
                    final compLabel = t.competitionId == null
                        ? 'All competitions'
                        : (t.competitionName.isNotEmpty
                              ? t.competitionName
                              : c.competitionName(t.competitionId!));
                    final catLabel = t.categoryIds.isEmpty
                        ? 'All categories'
                        : (t.categoryNames.isNotEmpty
                                  ? t.categoryNames
                                  : t.categoryIds.map(c.categoryName).toList())
                              .join(', ');
                    return _templateCard(
                      c,
                      primary: primary,
                      selected: t.id == selectedId,
                      name: t.templateName,
                      unsaved: false,
                      competitionLabel: compLabel,
                      categoryLabel: catLabel,
                      downloadLabel: _downloadLabel(
                        t.participationCertificateEnabled,
                        t.winnerCertificateEnabled,
                      ),
                      onTap: () => _selectTemplate(c, t.id!),
                    );
                  }),
                  if (rows.isEmpty && selectedId != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'No templates yet. Click New to create one.',
                        style: TextStyle(color: _CertColors.textMuted),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _templateCard(
    CertificateTemplateController c, {
    required Color primary,
    required bool selected,
    required String name,
    required bool unsaved,
    required String competitionLabel,
    required String categoryLabel,
    required String downloadLabel,
    required VoidCallback? onTap,
  }) {
    Widget meta(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 13, color: _CertColors.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: _CertColors.textMuted, fontSize: 11),
            ),
          ),
        ],
      ),
    );

    Widget badge(String text, Color color) => Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppTheme.softTintSurface(primary) : _CertColors.panel,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? primary : _CertColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _CertColors.text,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (unsaved) badge('UNSAVED', _CertColors.warning),
                  ],
                ),
                meta(Icons.emoji_events_outlined, competitionLabel),
                meta(Icons.category_outlined, categoryLabel),
                meta(Icons.download_outlined, downloadLabel),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTemplateDetailsPanel(
    CertificateTemplateController c, {
    required Size canvasSize,
    required ImageProvider<Object>? backgroundImageProvider,
    required Color primary,
  }) {
    Widget sectionLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: _sectionLabelStyle,
      ),
    );

    final form = Obx(() {
      final id = c.selectedTemplateId.value;
      final isSaved = id != null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isSaved ? 'Template details' : 'New template',
            style: const TextStyle(
              color: _CertColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Choose where this certificate is used, then design it in step 2.',
            style: TextStyle(color: _CertColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 20),
          sectionLabel('TEMPLATE NAME'),
          TextField(
            controller: _canvasNameController,
            style: const TextStyle(color: _CertColors.text),
            decoration: _darkFieldDecoration().copyWith(
              hintText: 'e.g. Winner certificate – Girls',
              hintStyle: TextStyle(
                color: _CertColors.textHint,
                fontSize: 12,
              ),
            ),
            onChanged: (v) {
              _c.templateName.text = v;
              // Refresh the "unsaved" card title in the list.
              if (c.selectedTemplateId.value == null) setState(() {});
            },
          ),
          const SizedBox(height: 4),
          const SizedBox(height: 18),
          _buildCategoryScopeSection(c),
          const SizedBox(height: 18),
          _buildDownloadOptionsSection(c, primary),
          const SizedBox(height: 18),
          sectionLabel('ACTIONS'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: isSaved ? () => _duplicateTemplate(c) : null,
                icon: const Icon(Icons.copy_outlined, size: 16),
                label: const Text('Duplicate', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _CertColors.text,
                  side: BorderSide(color: _CertColors.borderStrong),
                ),
              ),
              OutlinedButton.icon(
                onPressed: isSaved && !c.isDeleting.value
                    ? () => _deleteTemplate(c)
                    : null,
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('Delete', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _CertColors.danger,
                  side: BorderSide(color: _CertColors.danger),
                ),
              ),
            ],
          ),
        ],
      );
    });

    final preview = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: sectionLabel('PREVIEW')),
            TextButton.icon(
              onPressed: () => _goToStep(1),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Edit design'),
              style: TextButton.styleFrom(foregroundColor: primary),
            ),
          ],
        ),
        AspectRatio(
          aspectRatio: canvasSize.height <= 0
              ? 1.414
              : canvasSize.width / canvasSize.height,
          child: Container(
            decoration: BoxDecoration(
              color: _CertColors.workspace,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _CertColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: IgnorePointer(
              child: FittedBox(
                fit: BoxFit.contain,
                child: _buildCertificateCanvas(
                  canvasSize: canvasSize,
                  backgroundImageProvider: backgroundImageProvider,
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 380, child: form),
                    const SizedBox(width: 28),
                    Expanded(child: preview),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [form, const SizedBox(height: 24), preview],
                ),
        );
      },
    );
  }

  InputDecoration _panelFieldDecoration() {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: _CertColors.field,
      border: _fieldBorder(8, _CertColors.border),
      enabledBorder: _fieldBorder(8, _CertColors.border),
      focusedBorder: _fieldBorder(8, AppTheme.primaryColor, 1.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    );
  }

  /// Border for the collapsible sidebar headers; accent while expanded.
  ShapeBorder _headerShape([bool open = false]) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(9),
      side: BorderSide(
        color: open ? AppTheme.accentBorder(0.6) : _CertColors.border,
      ),
    );
  }

  /// Soft elevation for panels that float over the grey workspace.
  static const List<BoxShadow> _floatingShadow = [
    BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 3)),
  ];

  OutlineInputBorder _fieldBorder(double radius, Color color, [double w = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: color, width: w),
    );
  }

  InputDecoration _darkFieldDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: _CertColors.field,
      border: _fieldBorder(9, _CertColors.border),
      enabledBorder: _fieldBorder(9, _CertColors.border),
      focusedBorder: _fieldBorder(9, AppTheme.primaryColor, 1.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );
  }

  ButtonStyle _darkButtonStyle() {
    return OutlinedButton.styleFrom(
      foregroundColor: _CertColors.textSecondary,
      iconColor: AppTheme.primaryColor,
      overlayColor: AppTheme.primaryColor,
      side: const BorderSide(color: _CertColors.border),
      backgroundColor: _CertColors.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).pop(color),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black12),
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  final CertificateTemplateController c;
  final Future<void> Function() onSave;
  final Future<void> Function() onCancel;
  final Color primary;

  const _BottomActions({
    required this.c,
    required this.onSave,
    required this.onCancel,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: c.isSaving.value ? null : () => onCancel(),
            style: TextButton.styleFrom(
              foregroundColor: _CertColors.textMuted,
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: c.isSaving.value ? null : () => onSave(),
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            ),
            child: c.isSaving.value
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
