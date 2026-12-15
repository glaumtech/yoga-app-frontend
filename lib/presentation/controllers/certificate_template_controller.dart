import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/navigation/root_scaffold_messenger_key.dart';
import '../../data/models/certificate_template_model.dart';
import '../../data/models/competition_option_model.dart';
import '../../data/repositories/certificate_template_repository.dart';
import '../../data/repositories/competition_repository.dart';

/// Preset keys sent to the server for PDF background / frame styling.
/// Matches “Test type” style dropdown on template creation screens.
const List<({String value, String label})> kCertificateTypes = [
  (value: 'prize_winner', label: 'Prize winner'),
  (value: 'participation', label: 'Participation'),
  (value: 'bonafide', label: 'Bonafide'),
  (value: 'custom', label: 'Custom'),
];

const List<({String value, String label})> kCertificateBackgroundPresets = [
  (value: 'DEFAULT', label: 'Default (built-in layout)'),
  (value: 'GRADIENT_GOLD', label: 'Gold gradient frame'),
  (value: 'GRADIENT_BLUE', label: 'Blue gradient frame'),
  (value: 'MINIMAL_WHITE', label: 'Minimal white'),
  (value: 'DARK_FRAME', label: 'Dark border frame'),
  (value: 'CUSTOM_IMAGE', label: 'Custom image (URL below)'),
];

/// A competition the template can be limited to (for the competition picker).
class CertificateCompetitionOption {
  final int id;
  final String name;
  final DateTime? startDate;
  final DateTime? endDate;

  const CertificateCompetitionOption({
    required this.id,
    required this.name,
    this.startDate,
    this.endDate,
  });
}

class CertificateTemplateController extends GetxController {
  final CertificateTemplateRepository _repo = CertificateTemplateRepository();
  final CompetitionRepository _competitionRepo = CompetitionRepository();

  /// All master categories (for the "Applies to categories" picker).
  final RxList<CompetitionOptionModel> categories =
      <CompetitionOptionModel>[].obs;

  /// Categories the template being edited is linked to. Empty = general template.
  final RxList<int> selectedCategoryIds = <int>[].obs;

  /// Competitions for the optional "Competition" filter.
  final RxList<CertificateCompetitionOption> competitions =
      <CertificateCompetitionOption>[].obs;

  /// Download options of the template being edited.
  final RxBool participationCertificateEnabled = true.obs;
  final RxBool winnerCertificateEnabled = false.obs;

  /// Competition the template being edited is limited to. Null = all competitions.
  final RxnInt selectedCompetitionId = RxnInt();

  /// Categories configured for [selectedCompetitionId] (empty when none chosen).
  final RxList<CompetitionOptionModel> competitionCategories =
      <CompetitionOptionModel>[].obs;
  final RxBool isLoadingCompetitionCategories = false.obs;

  /// Categories to offer in the picker: the competition's own when one is chosen.
  List<CompetitionOptionModel> get pickableCategories =>
      selectedCompetitionId.value != null && competitionCategories.isNotEmpty
      ? competitionCategories
      : categories;

  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxBool isDeleting = false.obs;
  final RxString error = ''.obs;
  final RxList<CertificateTemplateModel> templates =
      <CertificateTemplateModel>[].obs;
  final RxnInt selectedTemplateId = RxnInt();

  final RxBool includeStageInWinLine = true.obs;
  final RxBool showDedicatedStageLine = false.obs;

  final TextEditingController subtitle = TextEditingController();
  final TextEditingController organizedByLine = TextEditingController();
  final TextEditingController organizerAssociationLine =
      TextEditingController();
  final TextEditingController coordinatedIntro = TextEditingController();
  final TextEditingController coordinatedName = TextEditingController();
  final TextEditingController signatureLabel1 = TextEditingController();
  final TextEditingController signatureLabel2 = TextEditingController();
  final TextEditingController signatureLabel3 = TextEditingController();
  final TextEditingController signatureLabel4 = TextEditingController();
  final TextEditingController footerText = TextEditingController();

  final TextEditingController subjectPronounMale = TextEditingController();
  final TextEditingController subjectPronounFemale = TextEditingController();
  final TextEditingController subjectPronounOther = TextEditingController();
  final TextEditingController subjectPronounDefault = TextEditingController();

  final TextEditingController possessivePronounMale = TextEditingController();
  final TextEditingController possessivePronounFemale = TextEditingController();
  final TextEditingController possessivePronounOther = TextEditingController();
  final TextEditingController possessivePronounDefault =
      TextEditingController();

  final TextEditingController stageLinePrefix = TextEditingController();

  final TextEditingController backgroundImageUrl = TextEditingController();
  final TextEditingController accentColorHex = TextEditingController();
  final TextEditingController logoImageUrl = TextEditingController();

  final RxString backgroundPreset = 'DEFAULT'.obs;

  final TextEditingController templateName = TextEditingController();
  final RxString certificateType = 'prize_winner'.obs;
  final TextEditingController templateBody = TextEditingController();

  CertificateTemplateModel? _firstTemplateWhere(
    bool Function(CertificateTemplateModel) test,
  ) {
    for (final t in templates) {
      if (test(t)) return t;
    }
    return null;
  }

  @override
  void onInit() {
    super.onInit();
    load();
    loadCategories();
    loadCompetitions();
  }

  Future<void> loadCompetitions() async {
    final res = await _competitionRepo.getAllCompetitions(
      limit: 500,
      sortBy: 'createdAt',
      order: 'desc',
    );
    if (!res.success || res.data == null) return;
    final rows = <CertificateCompetitionOption>[];
    for (final comp in res.data!.competitions) {
      final id = int.tryParse(comp.id ?? '');
      if (id != null) {
        rows.add(
          CertificateCompetitionOption(
            id: id,
            name: comp.competitionName,
            startDate: comp.eventStartDate,
            endDate: comp.eventEndDate,
          ),
        );
      }
    }
    competitions.assignAll(rows);
  }

  String competitionName(int id) {
    for (final c in competitions) {
      if (c.id == id) return c.name;
    }
    for (final t in templates) {
      if (t.competitionId == id && t.competitionName.isNotEmpty) {
        return t.competitionName;
      }
    }
    return '#$id';
  }

  Future<void> _loadCompetitionCategories(int? competitionId) async {
    if (competitionId == null) {
      competitionCategories.clear();
      return;
    }
    isLoadingCompetitionCategories.value = true;
    try {
      final res = await _competitionRepo.getCategoriesByCompetition(
        competitionId,
      );
      // Ignore a late answer for a competition that is no longer selected.
      if (selectedCompetitionId.value != competitionId) return;
      if (res.success && res.data != null) {
        final seen = <int>{};
        competitionCategories.assignAll(
          res.data!.where((c) => seen.add(c.id)).toList()..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          ),
        );
      } else {
        competitionCategories.clear();
      }
    } finally {
      isLoadingCompetitionCategories.value = false;
    }
  }

  /// Limits the template to one competition (null = all competitions).
  /// Categories that the competition does not have are dropped.
  Future<void> setSelectedCompetition(int? competitionId) async {
    selectedCompetitionId.value = competitionId;
    await _loadCompetitionCategories(competitionId);
    if (competitionId != null && competitionCategories.isNotEmpty) {
      final allowed = competitionCategories.map((c) => c.id).toSet();
      selectedCategoryIds.removeWhere((id) => !allowed.contains(id));
    }
  }

  Future<void> loadCategories() async {
    final res = await _competitionRepo.getAllCategories();
    if (res.success && res.data != null) {
      final rows = [...res.data!]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      categories.assignAll(rows);
    }
  }

  String categoryName(int id) {
    for (final c in categories) {
      if (c.id == id) return c.name;
    }
    for (final c in competitionCategories) {
      if (c.id == id) return c.name;
    }
    return '#$id';
  }

  void toggleCategory(int id, bool selected) {
    if (selected) {
      if (!selectedCategoryIds.contains(id)) selectedCategoryIds.add(id);
    } else {
      selectedCategoryIds.remove(id);
    }
  }

  void setSelectedCategories(Iterable<int> ids) {
    selectedCategoryIds.assignAll(ids.toSet().toList()..sort());
  }

  /// Label for a template in the picker,
  /// e.g. "Gold · 108 Days Challenge · Under 10, Under 12".
  String templateLabel(CertificateTemplateModel t) {
    final parts = <String>[
      t.templateName,
    ];
    if (t.competitionId != null) {
      parts.add(
        t.competitionName.isNotEmpty
            ? t.competitionName
            : competitionName(t.competitionId!),
      );
    }
    if (t.categoryIds.isEmpty) {
      parts.add(
        t.competitionId == null ? 'All categories' : 'All its categories',
      );
    } else {
      final names = t.categoryNames.isNotEmpty
          ? t.categoryNames
          : t.categoryIds.map(categoryName).toList();
      parts.add(names.join(', '));
    }
    return parts.join(' · ');
  }

  @override
  void onClose() {
    subtitle.dispose();
    organizedByLine.dispose();
    organizerAssociationLine.dispose();
    coordinatedIntro.dispose();
    coordinatedName.dispose();
    signatureLabel1.dispose();
    signatureLabel2.dispose();
    signatureLabel3.dispose();
    signatureLabel4.dispose();
    footerText.dispose();
    subjectPronounMale.dispose();
    subjectPronounFemale.dispose();
    subjectPronounOther.dispose();
    subjectPronounDefault.dispose();
    possessivePronounMale.dispose();
    possessivePronounFemale.dispose();
    possessivePronounOther.dispose();
    possessivePronounDefault.dispose();
    stageLinePrefix.dispose();
    backgroundImageUrl.dispose();
    accentColorHex.dispose();
    logoImageUrl.dispose();
    templateName.dispose();
    templateBody.dispose();
    super.onClose();
  }

  void _toastError(String message) {
    final m = message.trim();
    if (m.isEmpty) return;
    final messenger = rootScaffoldMessengerKey.currentState;
    if (messenger == null) return;

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(m),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.all(12),
        ),
      );
  }

  void _toastOk(String message) {
    final m = message.trim();
    if (m.isEmpty) return;
    final messenger = rootScaffoldMessengerKey.currentState;
    if (messenger == null) return;

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(m),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.all(12),
        ),
      );
  }

  void _applyModel(CertificateTemplateModel m) {
    subtitle.text = m.subtitle;
    organizedByLine.text = m.organizedByLine;
    organizerAssociationLine.text = m.organizerAssociationLine;
    coordinatedIntro.text = m.coordinatedIntro;
    coordinatedName.text = m.coordinatedName;
    signatureLabel1.text = m.signatureLabel1;
    signatureLabel2.text = m.signatureLabel2;
    signatureLabel3.text = m.signatureLabel3;
    signatureLabel4.text = m.signatureLabel4;
    footerText.text = m.footerText;

    subjectPronounMale.text = m.subjectPronounMale;
    subjectPronounFemale.text = m.subjectPronounFemale;
    subjectPronounOther.text = m.subjectPronounOther;
    subjectPronounDefault.text = m.subjectPronounDefault;

    possessivePronounMale.text = m.possessivePronounMale;
    possessivePronounFemale.text = m.possessivePronounFemale;
    possessivePronounOther.text = m.possessivePronounOther;
    possessivePronounDefault.text = m.possessivePronounDefault;

    stageLinePrefix.text = m.stageLinePrefix;

    includeStageInWinLine.value = m.includeStageInWinLine;
    showDedicatedStageLine.value = m.showDedicatedStageLine;

    backgroundPreset.value = m.backgroundPreset;
    backgroundImageUrl.text = m.backgroundImageUrl;
    accentColorHex.text = m.accentColorHex;
    logoImageUrl.text = m.logoImageUrl;

    templateName.text = m.templateName;
    certificateType.value =
        kCertificateTypes.any((e) => e.value == m.certificateType)
        ? m.certificateType
        : 'prize_winner';
    if (m.templateGender.toUpperCase() == 'FEMALE') {
      subjectPronounDefault.text = 'She';
      possessivePronounDefault.text = 'Her';
    }
    templateBody.text = m.templateBody;
    selectedCategoryIds.assignAll(m.categoryIds);
    selectedCompetitionId.value = m.competitionId;
    participationCertificateEnabled.value = m.participationCertificateEnabled;
    winnerCertificateEnabled.value = m.winnerCertificateEnabled;
    _loadCompetitionCategories(m.competitionId);
  }

  CertificateTemplateModel _readModel() {
    final selected = _firstTemplateWhere(
      (t) => t.id == selectedTemplateId.value,
    );
    return CertificateTemplateModel(
      id: selectedTemplateId.value,
      branchId: selected?.branchId,
      isActive: selected?.isActive ?? true,
      deleted: false,
      isDefault: selected?.isDefault ?? false,
      subtitle: subtitle.text.trim(),
      organizedByLine: organizedByLine.text.trim(),
      organizerAssociationLine: organizerAssociationLine.text.trim(),
      coordinatedIntro: coordinatedIntro.text.trim(),
      coordinatedName: coordinatedName.text.trim(),
      signatureLabel1: signatureLabel1.text.trim(),
      signatureLabel2: signatureLabel2.text.trim(),
      signatureLabel3: signatureLabel3.text.trim(),
      signatureLabel4: signatureLabel4.text.trim(),
      footerText: footerText.text.trim(),
      subjectPronounMale: subjectPronounMale.text.trim(),
      subjectPronounFemale: subjectPronounFemale.text.trim(),
      subjectPronounOther: subjectPronounOther.text.trim(),
      subjectPronounDefault: subjectPronounDefault.text.trim(),
      possessivePronounMale: possessivePronounMale.text.trim(),
      possessivePronounFemale: possessivePronounFemale.text.trim(),
      possessivePronounOther: possessivePronounOther.text.trim(),
      possessivePronounDefault: possessivePronounDefault.text.trim(),
      includeStageInWinLine: includeStageInWinLine.value,
      showDedicatedStageLine: showDedicatedStageLine.value,
      stageLinePrefix: stageLinePrefix.text.trim(),
      backgroundPreset: backgroundPreset.value,
      backgroundImageUrl: backgroundImageUrl.text.trim(),
      accentColorHex: accentColorHex.text.trim(),
      logoImageUrl: logoImageUrl.text.trim(),
      templateName: templateName.text.trim(),
      certificateType: certificateType.value,
      templateGender: subjectPronounDefault.text.trim().toLowerCase() == 'she'
          ? 'FEMALE'
          : 'MALE',
      templateBody: templateBody.text,
      categoryIds: selectedCategoryIds.toList(),
      competitionId: selectedCompetitionId.value,
      participationCertificateEnabled: participationCertificateEnabled.value,
      winnerCertificateEnabled: winnerCertificateEnabled.value,
    );
  }

  Future<void> load() async {
    if (isLoading.value) return;
    try {
      isLoading.value = true;
      error.value = '';
      final res = await _repo.listTemplates();
      if (!res.success || res.data == null) {
        final msg = res.message ?? 'Failed to load certificate templates';
        error.value = msg;
        _toastError(msg);
        return;
      }
      templates.assignAll(res.data!);
      if (templates.isEmpty) {
        selectedTemplateId.value = null;
        _applyModel(const CertificateTemplateModel());
        return;
      }
      final selected =
          _firstTemplateWhere((t) => t.id == selectedTemplateId.value) ??
          _firstTemplateWhere((t) => t.isDefault) ??
          templates.first;
      if (selected.id != null) {
        await selectTemplateById(selected.id!);
      } else {
        selectedTemplateId.value = selected.id;
        _applyModel(selected);
      }
    } catch (e) {
      final msg = e.toString();
      error.value = msg;
      _toastError(msg);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> save() async {
    if (isSaving.value) return;
    try {
      isSaving.value = true;
      error.value = '';
      final model = _readModel();
      final int? id = selectedTemplateId.value;
      final res = id == null
          ? await _repo.createTemplate(model)
          : await _repo.updateTemplate(id, model);
      if (!res.success) {
        final msg = res.message ?? 'Failed to save certificate template.';
        error.value = msg;
        _toastError(msg);
        return;
      }
      if (res.data != null) {
        final saved = res.data!;
        selectedTemplateId.value = saved.id;
        _applyModel(saved);
      }
      await load();
      _toastOk(
        selectedTemplateId.value == null
            ? 'Certificate template created.'
            : 'Certificate template saved.',
      );
    } catch (e) {
      final msg = e.toString();
      error.value = msg;
      _toastError(msg);
    } finally {
      isSaving.value = false;
    }
  }

  void createNewTemplateDraft() {
    selectedTemplateId.value = null;
    _applyModel(
      CertificateTemplateModel(
        templateName: 'New Template',
        certificateType: certificateType.value,
        templateGender: 'MALE',
      ),
    );
  }

  void createDuplicateTemplateDraft({String? sourceName}) {
    final baseName = (sourceName ?? templateName.text).trim();
    selectedTemplateId.value = null;
    templateName.text = baseName.isEmpty ? 'Template Copy' : '$baseName Copy';
  }

  Future<void> selectTemplateById(int id) async {
    final res = await _repo.getTemplateById(id);
    if (res.success && res.data != null) {
      selectedTemplateId.value = id;
      _applyModel(res.data!);
      final idx = templates.indexWhere((t) => t.id == id);
      if (idx >= 0) {
        templates[idx] = res.data!;
      }
      return;
    }
    final fallback = _firstTemplateWhere((t) => t.id == id);
    if (fallback != null) {
      selectedTemplateId.value = id;
      _applyModel(fallback);
      return;
    }
    _toastError(res.message ?? 'Failed to load selected template details');
  }

  Future<void> deleteSelectedTemplate() async {
    final id = selectedTemplateId.value;
    if (id == null || isDeleting.value) return;
    try {
      isDeleting.value = true;
      error.value = '';
      final res = await _repo.deleteTemplate(id);
      if (!res.success) {
        final msg = res.message ?? 'Failed to delete template';
        error.value = msg;
        _toastError(msg);
        return;
      }
      selectedTemplateId.value = null;
      await load();
      _toastOk('Template deleted.');
    } catch (e) {
      _toastError(e.toString());
    } finally {
      isDeleting.value = false;
    }
  }

  Future<void> setSelectedAsDefault() async {
    final id = selectedTemplateId.value;
    if (id == null) return;
    final res = await _repo.setDefaultTemplate(templateId: id);
    if (!res.success) {
      _toastError(res.message ?? 'Failed to set default template');
      return;
    }
    await load();
    _toastOk('Default template updated.');
  }
}
