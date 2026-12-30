import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/storage_service.dart';
import '../../../../data/guides/google_drive_guide_content.dart';
import '../../../../data/models/setup_guide_models.dart';

/// Where language and completed steps are kept (device storage in the app).
abstract class GuideStore {
  String? readLanguage();
  void writeLanguage(String value);
  List<String> readDone();
  void writeDone(List<String> steps);
}

class DeviceGuideStore implements GuideStore {
  DeviceGuideStore(this.userId);

  /// Progress is per user: several people can share a browser.
  final String userId;

  static const _languageKey = 'google_drive_guide_language';
  String get _doneKey => 'google_drive_guide_done_$userId';

  @override
  String? readLanguage() => StorageService.getString(_languageKey);

  @override
  void writeLanguage(String value) => StorageService.setString(_languageKey, value);

  @override
  List<String> readDone() => StorageService.getStringList(_doneKey);

  @override
  void writeDone(List<String> steps) => StorageService.setStringList(_doneKey, steps);
}

class GuideController extends ChangeNotifier {
  GuideController({required GuideStore store, required this.showAdmin, this.guide = googleDriveSetupGuide})
      : _store = store,
        _language = GuideLanguage.parse(store.readLanguage()),
        _done = store.readDone().toSet();

  /// Reads the logged-in user from storage, like the router's guards do.
  factory GuideController.forCurrentUser() {
    var role = '';
    var id = 'guest';
    try {
      final raw = StorageService.getString(AppConstants.userKey);
      if (raw != null && raw.isNotEmpty) {
        final user = jsonDecode(raw) as Map<String, dynamic>;
        role = (user['userTypeName'] ?? user['type'] ?? '').toString();
        id = (user['id'] ?? 'guest').toString();
      }
    } catch (_) {
      // Unreadable user: fall back to the least privileged view.
    }
    return GuideController(store: DeviceGuideStore(id), showAdmin: canSeeGoogleCloudGuide(role));
  }

  final GuideStore _store;
  final SetupGuide guide;

  /// Whether the Google Cloud section is visible to this user.
  final bool showAdmin;

  GuideLanguage _language;
  final Set<String> _done;

  GuideLanguage get language => _language;

  set language(GuideLanguage value) {
    if (value == _language) return;
    _language = value;
    _store.writeLanguage(value.name);
    notifyListeners();
  }

  String t(GuideText text) => text.of(_language);

  bool isDone(GuideStep step) => _done.contains(step.id);

  int doneCount(GuideSection section) => section.steps.where(isDone).length;

  void setDone(GuideStep step, bool value) {
    if (value ? _done.add(step.id) : _done.remove(step.id)) {
      _store.writeDone(_done.toList());
      notifyListeners();
    }
  }

  /// First unfinished step, or the first one when all are done.
  int resumeIndex(GuideSection section) {
    final i = section.steps.indexWhere((s) => !isDone(s));
    return i < 0 ? 0 : i;
  }
}
