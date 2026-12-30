import 'dart:async';

import 'package:get/get.dart';

import '../../data/models/api_response.dart';
import '../../data/models/queue_admin_models.dart';
import '../../data/repositories/queue_admin_api.dart';

/// State of the Queue Admin screen. Changes are only shown after the server
/// confirmed them: every assignment is followed by a reload.
class QueueAdminController extends GetxController {
  QueueAdminController(this._api);

  final QueueAdminApi _api;

  static const _searchDelay = Duration(milliseconds: 400);

  List<QueueCompetition> competitions = const [];
  List<QueueCategory> categories = const [];
  List<QueueJury> juries = const [];
  QueueCompetition? competition;
  QueueCategory? category;
  QueueStatistics? statistics;
  QueueParticipantPage? page;
  QueueQuery query = const QueueQuery();

  bool loadingCompetitions = false;
  bool loadingCategories = false;
  bool loadingQueue = false;
  String? error;

  Timer? _searchTimer;

  /// Answers of an older request are dropped when a newer one was sent.
  int _request = 0;

  @override
  void onInit() {
    super.onInit();
    loadCompetitions();
  }

  @override
  void onClose() {
    _searchTimer?.cancel();
    super.onClose();
  }

  Future<void> loadCompetitions() async {
    final request = ++_request;
    loadingCompetitions = true;
    error = null;
    update();
    final response = await _api.competitions();
    if (_isStale(request)) return;
    loadingCompetitions = false;
    if (!response.success) {
      error = _message(response, 'Could not load the competitions');
      update();
      return;
    }
    competitions = response.data ?? const [];
    update();
    if (competitions.length == 1) await selectCompetition(competitions.first);
  }

  Future<void> selectCompetition(QueueCompetition? value) async {
    competition = value;
    categories = const [];
    _clearQueue();
    category = null;
    if (value == null) {
      _request++;
      loadingCategories = false;
      update();
      return;
    }
    final request = ++_request;
    loadingCategories = true;
    update();
    final response = await _api.categories(value.id);
    if (_isStale(request)) return;
    loadingCategories = false;
    if (!response.success) {
      error = _message(response, 'Could not load the categories');
      update();
      return;
    }
    categories = response.data ?? const [];
    update();
    if (categories.length == 1) await selectCategory(categories.first);
  }

  Future<void> selectCategory(QueueCategory? value) async {
    _clearQueue();
    category = value;
    if (value == null) {
      _request++;
      update();
      return;
    }
    await refreshQueue();
  }

  void _clearQueue() {
    _searchTimer?.cancel();
    query = const QueueQuery();
    statistics = null;
    page = null;
    juries = const [];
    error = null;
    loadingQueue = false;
  }

  /// Table, statistics and jury workload of the selected category.
  Future<void> refreshQueue() async {
    final competition = this.competition;
    final category = this.category;
    if (competition == null || category == null) {
      return competition == null
          ? loadCompetitions()
          : selectCompetition(competition);
    }
    final request = ++_request;
    loadingQueue = true;
    error = null;
    update();
    final pageRequest = _api.participants(competition.id, category, query);
    final statisticsRequest = _api.statistics(competition.id, category);
    final juriesRequest = _api.juries(competition.id, category);
    final pageResponse = await pageRequest;
    final statisticsResponse = await statisticsRequest;
    final juriesResponse = await juriesRequest;
    if (_isStale(request)) return;
    loadingQueue = false;
    final failed = [
      pageResponse,
      statisticsResponse,
      juriesResponse,
    ].where((r) => !r.success);
    if (failed.isNotEmpty) {
      error = _message(failed.first, 'Could not load the queue');
    } else {
      page = pageResponse.data;
      statistics = statisticsResponse.data;
      juries = juriesResponse.data ?? const [];
      final lastPage = (page?.totalPages ?? 1) - 1;
      if (query.page > 0 && query.page > lastPage) {
        // The last page became empty, e.g. after assigning its only row.
        return goToPage(lastPage < 0 ? 0 : lastPage);
      }
    }
    update();
  }

  void search(String text) {
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchDelay, () {
      if (text.trim() != query.search) {
        _apply(query.copyWith(search: text.trim()));
      }
    });
  }

  Future<void> filterStatus(QueueStatus? status) =>
      _apply(query.copyWith(status: () => status));

  Future<void> filterJury(int? juryId) =>
      _apply(query.copyWith(juryId: () => juryId));

  Future<void> filterGroup(int? groupId) =>
      _apply(query.copyWith(groupId: () => groupId));

  Future<void> filterStage(int? stageId) =>
      _apply(query.copyWith(stageId: () => stageId));

  Future<void> clearFilters() =>
      _apply(QueueQuery(sortBy: query.sortBy, ascending: query.ascending));

  Future<void> sort(String column) => _apply(
    query.copyWith(
      sortBy: column,
      ascending: query.sortBy == column ? !query.ascending : true,
    ),
  );

  Future<void> goToPage(int page) => _apply(query.copyWith(page: page));

  Future<void> _apply(QueueQuery value) {
    _searchTimer?.cancel();
    query = value;
    return refreshQueue();
  }

  Future<ApiResponse<List<QueueJury>>> eligibleJuries(
    QueueParticipant participant,
  ) => _api.juries(
    competition!.id,
    category!,
    registrationId: participant.registrationId,
  );

  /// Assigns [juries], or moves [replaced] to the one given. The queue is
  /// reloaded either way: after a conflict the table was out of date.
  Future<ApiResponse<dynamic>> saveAssignment(
    QueueParticipant participant,
    List<QueueJury> juries, {
    QueueOpenAssignment? replaced,
    String? reason,
  }) async {
    final ApiResponse<dynamic> response = replaced == null
        ? await _api.assign(
            registrationId: participant.registrationId,
            competitionId: competition!.id,
            categoryId: category!.id,
            juryIds: [for (final jury in juries) jury.id],
          )
        : await _api.reassign(
            assignmentId: replaced.id,
            juryId: juries.single.id,
            reason: reason,
          );
    unawaited(refreshQueue());
    return response;
  }

  Future<ApiResponse<List<QueueAssignment>>> history(
    QueueParticipant participant,
  ) => _api.history(participant.registrationId);

  bool _isStale(int request) => isClosed || request != _request;

  static String _message(ApiResponse<dynamic> response, String fallback) {
    final message = response.message?.trim() ?? '';
    return message.isEmpty ? fallback : message;
  }
}
