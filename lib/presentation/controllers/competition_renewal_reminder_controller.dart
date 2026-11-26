import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../data/repositories/competition_repository.dart';

/// Competitions whose event end date is near or has passed and that have not
/// been renewed. The server only returns them for Org/Branch admins (the users
/// who can create competitions), so other roles simply get an empty list.
class CompetitionRenewalReminderController extends GetxController {
  final CompetitionRepository _repository = CompetitionRepository();

  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final reminders = <Map<String, dynamic>>[].obs;

  /// Competitions already prompted for in this app session, so the automatic
  /// popup appears once per competition rather than on every page change.
  final Set<int> _promptedThisSession = <int>{};

  int get count => reminders.length;

  Future<void> load() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      final resp = await _repository.getRenewalReminders();
      if (!resp.success) {
        errorMessage.value = resp.message ?? 'Failed to load reminders';
        reminders.clear();
        return;
      }
      reminders.assignAll(resp.data ?? const []);
    } catch (e) {
      errorMessage.value = e.toString();
      reminders.clear();
    } finally {
      isLoading.value = false;
    }
  }

  /// First reminder not yet prompted for in this session (marks it prompted).
  Map<String, dynamic>? takeNextAutoPrompt() {
    for (final item in reminders) {
      final id = competitionIdOf(item);
      if (id != null && _promptedThisSession.add(id)) {
        return item;
      }
    }
    return null;
  }

  /// Organizer chose "No": the server stops returning this competition.
  Future<bool> dismiss(int competitionId) async {
    final resp = await _repository.dismissRenewalReminder(competitionId);
    if (!resp.success) {
      errorMessage.value = resp.message ?? 'Failed to dismiss reminder';
      return false;
    }
    _remove(competitionId);
    return true;
  }

  /// Renewal started from the reminder: hide it locally. The server drops it
  /// for good once the renewed competition is saved.
  void markRenewing(int competitionId) => _remove(competitionId);

  void _remove(int competitionId) {
    reminders.removeWhere((item) => competitionIdOf(item) == competitionId);
  }

  static int? competitionIdOf(Map<String, dynamic> item) {
    final raw = item['competitionId'];
    return raw is int ? raw : int.tryParse(raw?.toString() ?? '');
  }

  static bool hasEnded(Map<String, dynamic> item) => item['ended'] == true;

  static String messageOf(Map<String, dynamic> item) {
    final message = item['message']?.toString().trim() ?? '';
    if (message.isNotEmpty) return message;
    return 'The event end date has arrived. Would you like to renew it?';
  }

  static String endDateLabel(Map<String, dynamic> item) {
    final raw = item['eventEndDate']?.toString();
    final parsed = raw == null ? null : DateTime.tryParse(raw);
    if (parsed == null) return raw ?? '-';
    return DateFormat('dd MMM yyyy').format(parsed);
  }
}
