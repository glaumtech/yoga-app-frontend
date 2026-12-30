import 'dart:async';

import 'package:yoga_champ/data/models/api_response.dart';
import 'package:yoga_champ/data/models/queue_admin_models.dart';
import 'package:yoga_champ/data/repositories/queue_admin_api.dart';

ApiResponse<T> ok<T>(T data) => ApiResponse(success: true, data: data);

ApiResponse<T> failed<T>(String message, [int status = 409]) =>
    ApiResponse(success: false, message: message, statusCode: status);

const openCompetition = QueueCompetition(
  id: 1,
  name: 'City Open',
  status: 'ongoing',
);
const stateCompetition = QueueCompetition(id: 2, name: 'State Finals');
const common = QueueCategory(id: 10, name: 'COMMON', mode: 'OFFLINE');
const special = QueueCategory(id: 11, name: 'SPECIAL', mode: 'OFFLINE');

const waiting = QueueParticipant(
  registrationId: 100,
  registrationNo: 'REG-100',
  name: 'Anu',
  status: QueueStatus.waiting,
  queueNumber: 1,
  gender: 'FEMALE',
  registrationStatus: 'APPROVED',
  juriesToAssign: 1,
);
const assigned = QueueParticipant(
  registrationId: 101,
  registrationNo: 'REG-101',
  name: 'Bala',
  status: QueueStatus.assigned,
  queueNumber: 2,
  assignments: [
    QueueOpenAssignment(
      id: 500,
      juryId: 7,
      juryName: 'Jury Seven',
      canReassign: true,
    ),
  ],
);
const inProgress = QueueParticipant(
  registrationId: 102,
  name: 'Chitra',
  status: QueueStatus.inProgress,
  queueNumber: 3,
  assignments: [
    QueueOpenAssignment(
      id: 501,
      juryId: 7,
      juryName: 'Jury Seven',
      status: QueueStatus.inProgress,
    ),
  ],
);

const jurySeven = QueueJury(id: 7, name: 'Jury Seven', assignedCount: 1);
const juryEight = QueueJury(id: 8, name: 'Jury Eight', scoring: true);
const juryNine = QueueJury(id: 9, name: 'Jury Nine');

/// In-memory server; records every change request in [calls].
class FakeQueueAdminApi implements QueueAdminApi {
  FakeQueueAdminApi({
    this.competitionList = const [openCompetition, stateCompetition],
    this.categoryList = const [common, special],
    this.participantList = const [waiting, assigned, inProgress],
    this.juryList = const [jurySeven, juryEight],
  });

  List<QueueCompetition> competitionList;
  List<QueueCategory> categoryList;
  List<QueueParticipant> participantList;
  List<QueueJury> juryList;
  List<QueueAssignment> assignments = const [];
  bool queueActive = true;
  int totalPages = 1;
  List<QueueFilterOption> groups = const [
    QueueFilterOption(id: 21, name: 'Group A'),
    QueueFilterOption(id: 22, name: 'Group B'),
  ];
  List<QueueFilterOption> stages = const [
    QueueFilterOption(id: 31, name: 'Stage 1'),
    QueueFilterOption(id: 32, name: 'Stage 2'),
  ];

  ApiResponse<List<QueueCompetition>>? competitionsFailure;
  ApiResponse<QueueParticipantPage>? participantsFailure;
  ApiResponse<QueueAssignment>? saveFailure;

  /// When set, assign/reassign wait for it.
  Completer<void>? saveGate;

  final calls = <String>[];
  final queries = <QueueQuery>[];

  @override
  Future<ApiResponse<List<QueueCompetition>>> competitions() async =>
      competitionsFailure ?? ok(competitionList);

  @override
  Future<ApiResponse<List<QueueCategory>>> categories(int id) async {
    calls.add('categories:$id');
    return ok(categoryList);
  }

  @override
  Future<ApiResponse<QueueParticipantPage>> participants(
    int competitionId,
    QueueCategory category,
    QueueQuery query,
  ) async {
    queries.add(query);
    return participantsFailure ??
        ok(
          QueueParticipantPage(
            participants: query.status == null
                ? participantList
                : participantList
                      .where((p) => p.status == query.status)
                      .toList(),
            page: query.page,
            total: participantList.length,
            totalPages: totalPages,
            groups: groups,
            stages: stages,
          ),
        );
  }

  @override
  Future<ApiResponse<QueueStatistics>> statistics(
    int competitionId,
    QueueCategory category,
  ) async => ok(
    QueueStatistics(
      totalRegistered: 14,
      eligible: 13,
      waiting: 6,
      assigned: 4,
      inProgress: 1,
      completed: 2,
      queueActive: queueActive,
    ),
  );

  @override
  Future<ApiResponse<List<QueueJury>>> juries(
    int competitionId,
    QueueCategory category, {
    int? registrationId,
  }) async {
    // Like the server: juries who already have the participant are not offered.
    final taken = {
      for (final p in participantList)
        if (p.registrationId == registrationId)
          for (final a in p.assignments) a.juryId,
    };
    return ok(juryList.where((j) => !taken.contains(j.id)).toList());
  }

  Future<ApiResponse<T>> _save<T>(String call, T saved) async {
    calls.add(call);
    await saveGate?.future;
    final failure = saveFailure;
    return failure == null ? ok(saved) : failed(failure.message!);
  }

  static const _saved = QueueAssignment(
    id: 900,
    juryName: 'saved',
    status: QueueStatus.assigned,
  );

  @override
  Future<ApiResponse<List<QueueAssignment>>> assign({
    required int registrationId,
    required int competitionId,
    required int categoryId,
    required List<int> juryIds,
  }) => _save(
    'assign:$registrationId:$competitionId:$categoryId:${juryIds.join(',')}',
    const [_saved],
  );

  @override
  Future<ApiResponse<QueueAssignment>> reassign({
    required int assignmentId,
    required int juryId,
    String? reason,
  }) => _save('reassign:$assignmentId:$juryId:$reason', _saved);

  @override
  Future<ApiResponse<List<QueueAssignment>>> history(int registrationId) async {
    calls.add('history:$registrationId');
    return ok(assignments);
  }
}
