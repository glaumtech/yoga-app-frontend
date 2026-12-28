int _int(dynamic value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

int? _intOrNull(dynamic value) => value == null ? null : _int(value);

DateTime? _date(dynamic value) =>
    value == null ? null : DateTime.tryParse(value.toString());

String? _text(dynamic value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

/// Queue status of a participant, or status of one assignment row.
enum QueueStatus {
  waiting('WAITING', 'Waiting'),
  assigned('ASSIGNED', 'Assigned'),
  inProgress('IN_PROGRESS', 'In progress'),
  completed('COMPLETED', 'Completed'),
  notEligible('NOT_ELIGIBLE', 'Not eligible'),
  reassigned('REASSIGNED', 'Reassigned'),
  cancelled('CANCELLED', 'Cancelled');

  const QueueStatus(this.code, this.label);

  final String code;
  final String label;

  /// Statuses a participant can have; the others only occur in the history.
  static const filterable = [
    waiting,
    assigned,
    inProgress,
    completed,
    notEligible,
  ];

  static QueueStatus fromCode(dynamic code) => values.firstWhere(
    (s) => s.code == code?.toString(),
    orElse: () => QueueStatus.notEligible,
  );
}

class QueueCompetition {
  const QueueCompetition({
    required this.id,
    required this.name,
    this.start,
    this.end,
    this.status = '',
  });

  final int id;
  final String name;
  final DateTime? start;
  final DateTime? end;

  /// upcoming, ongoing or completed.
  final String status;

  factory QueueCompetition.fromJson(Map<String, dynamic> json) =>
      QueueCompetition(
        id: _int(json['id']),
        name: _text(json['competitionName']) ?? '',
        start: _date(json['eventStartDatetime']),
        end: _date(json['eventEndDatetime']),
        status: _text(json['status']) ?? '',
      );
}

/// One queue: a category in one mode.
class QueueCategory {
  const QueueCategory({
    required this.id,
    required this.name,
    required this.mode,
    this.juriesRequired = 1,
    this.queueActive = false,
  });

  final int id;
  final String name;

  /// ONLINE or OFFLINE.
  final String mode;
  final int juriesRequired;
  final bool queueActive;

  String get key => '$id|$mode';

  factory QueueCategory.fromJson(Map<String, dynamic> json) => QueueCategory(
    id: _int(json['id']),
    name: _text(json['name']) ?? '',
    mode: _text(json['mode']) ?? 'OFFLINE',
    juriesRequired: _int(json['juriesRequired']),
    queueActive: json['queueActive'] == true,
  );
}

class QueueStatistics {
  const QueueStatistics({
    this.totalRegistered = 0,
    this.eligible = 0,
    this.waiting = 0,
    this.assigned = 0,
    this.inProgress = 0,
    this.completed = 0,
    this.queueActive = false,
  });

  final int totalRegistered;
  final int eligible;
  final int waiting;
  final int assigned;
  final int inProgress;
  final int completed;

  /// False until the first participant of the category is assigned.
  final bool queueActive;

  factory QueueStatistics.fromJson(Map<String, dynamic> json) =>
      QueueStatistics(
        totalRegistered: _int(json['totalRegistered']),
        eligible: _int(json['eligible']),
        waiting: _int(json['waiting']),
        assigned: _int(json['assigned']),
        inProgress: _int(json['inProgress']),
        completed: _int(json['completed']),
        queueActive: json['queueActive'] == true,
      );
}

/// A jury the participant is currently with.
class QueueOpenAssignment {
  const QueueOpenAssignment({
    required this.id,
    required this.juryId,
    required this.juryName,
    this.status = QueueStatus.assigned,
    this.juryActive = true,
    this.canReassign = false,
  });

  final int id;
  final int juryId;
  final String juryName;
  final QueueStatus status;
  final bool juryActive;
  final bool canReassign;

  factory QueueOpenAssignment.fromJson(Map<String, dynamic> json) =>
      QueueOpenAssignment(
        id: _int(json['id']),
        juryId: _int(json['juryId']),
        juryName: _text(json['juryName']) ?? 'Unknown jury',
        status: QueueStatus.fromCode(json['status']),
        juryActive: json['juryActive'] != false,
        canReassign: json['canReassign'] == true,
      );
}

class QueueParticipant {
  const QueueParticipant({
    required this.registrationId,
    required this.name,
    required this.status,
    this.registrationNo,
    this.queueNumber,
    this.gender,
    this.groupName,
    this.stageName,
    this.registrationStatus,
    this.assignments = const [],
    this.juriesToAssign = 0,
    this.juriesCompleted = 0,
    this.juriesRequired = 1,
    this.scoredByJuries = const [],
  });

  final int registrationId;
  final String name;
  final QueueStatus status;
  final String? registrationNo;
  final int? queueNumber;
  final String? gender;
  final String? groupName;
  final String? stageName;
  final String? registrationStatus;
  final List<QueueOpenAssignment> assignments;

  /// How many more juries can be assigned now.
  final int juriesToAssign;
  final int juriesCompleted;
  final int juriesRequired;
  final List<String> scoredByJuries;

  bool get canAssign => juriesToAssign > 0;

  Iterable<QueueOpenAssignment> get reassignable =>
      assignments.where((a) => a.canReassign);

  String get displayId => registrationNo ?? '$registrationId';

  factory QueueParticipant.fromJson(Map<String, dynamic> json) =>
      QueueParticipant(
        registrationId: _int(json['registrationId']),
        name: _text(json['participantName']) ?? '',
        status: QueueStatus.fromCode(json['queueStatus']),
        registrationNo: _text(json['registrationNo']),
        queueNumber: _intOrNull(json['queueNumber']),
        gender: _text(json['gender']),
        groupName: _text(json['groupName']),
        stageName: _text(json['stageName']),
        registrationStatus: _text(json['registrationStatus']),
        assignments: queueList(
          json,
          'assignments',
          QueueOpenAssignment.fromJson,
        ),
        juriesToAssign: _int(json['juriesToAssign']),
        juriesCompleted: _int(json['juriesCompleted']),
        juriesRequired: _int(json['juriesRequired']),
        scoredByJuries: [
          for (final name in (json['scoredByJuries'] as List? ?? const []))
            name.toString(),
        ],
      );
}

/// A group or stage the participant table can be filtered by.
class QueueFilterOption {
  const QueueFilterOption({required this.id, required this.name});

  final int id;
  final String name;

  factory QueueFilterOption.fromJson(Map<String, dynamic> json) =>
      QueueFilterOption(id: _int(json['id']), name: _text(json['name']) ?? '');
}

class QueueParticipantPage {
  const QueueParticipantPage({
    required this.participants,
    required this.page,
    required this.total,
    required this.totalPages,
    this.groups = const [],
    this.stages = const [],
  });

  final List<QueueParticipant> participants;
  final int page;
  final int total;
  final int totalPages;

  /// Those of the whole queue, not only of the listed participants.
  final List<QueueFilterOption> groups;
  final List<QueueFilterOption> stages;

  factory QueueParticipantPage.fromJson(Map<String, dynamic> json) {
    final pagination = Map<String, dynamic>.from(json['pagination'] as Map);
    return QueueParticipantPage(
      participants: queueList(json, 'participants', QueueParticipant.fromJson),
      page: _int(pagination['page']),
      total: _int(pagination['total']),
      totalPages: _int(pagination['totalPages']),
      groups: queueList(json, 'groups', QueueFilterOption.fromJson),
      stages: queueList(json, 'stages', QueueFilterOption.fromJson),
    );
  }
}

class QueueJury {
  const QueueJury({
    required this.id,
    required this.name,
    this.stages = const [],
    this.assignedCount = 0,
    this.inProgressCount = 0,
    this.completedCount = 0,
    this.scoring = false,
  });

  final int id;
  final String name;
  final List<String> stages;
  final int assignedCount;
  final int inProgressCount;
  final int completedCount;

  /// True while the jury has a participant in progress.
  final bool scoring;

  factory QueueJury.fromJson(Map<String, dynamic> json) => QueueJury(
    id: _int(json['juryId']),
    name: _text(json['juryName']) ?? '',
    stages: [
      for (final stage in (json['stages'] as List? ?? const []))
        stage.toString(),
    ],
    assignedCount: _int(json['assignedCount']),
    inProgressCount: _int(json['inProgressCount']),
    completedCount: _int(json['completedCount']),
    scoring: json['availability'] == 'SCORING',
  );
}

class QueueAssignment {
  const QueueAssignment({
    required this.id,
    required this.juryName,
    required this.status,
    this.previousJuryName,
    this.reason,
    this.assignedByName,
    this.assignedAt,
    this.startedAt,
    this.completedAt,
    this.closedAt,
  });

  final int id;
  final String juryName;
  final QueueStatus status;
  final String? previousJuryName;
  final String? reason;
  final String? assignedByName;
  final DateTime? assignedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? closedAt;

  factory QueueAssignment.fromJson(Map<String, dynamic> json) =>
      QueueAssignment(
        id: _int(json['id']),
        juryName: _text(json['juryName']) ?? 'Unknown jury',
        status: QueueStatus.fromCode(json['status']),
        previousJuryName: _text(json['previousJuryName']),
        reason: _text(json['reason']),
        assignedByName: _text(json['assignedByName']),
        assignedAt: _date(json['assignedAt']),
        startedAt: _date(json['startedAt']),
        completedAt: _date(json['completedAt']),
        closedAt: _date(json['closedAt']),
      );
}

/// Filters, sorting and page of the participant table.
class QueueQuery {
  const QueueQuery({
    this.search = '',
    this.status,
    this.juryId,
    this.groupId,
    this.stageId,
    this.page = 0,
    this.limit = 20,
    this.sortBy = 'queueNumber',
    this.ascending = true,
  });

  final String search;
  final QueueStatus? status;
  final int? juryId;
  final int? groupId;
  final int? stageId;
  final int page;
  final int limit;
  final String sortBy;
  final bool ascending;

  bool get hasFilters =>
      search.trim().isNotEmpty ||
      status != null ||
      juryId != null ||
      groupId != null ||
      stageId != null;

  /// A changed query starts at the first page unless [page] is given. The
  /// filters are passed as functions so that they can be set to null.
  QueueQuery copyWith({
    String? search,
    QueueStatus? Function()? status,
    int? Function()? juryId,
    int? Function()? groupId,
    int? Function()? stageId,
    int page = 0,
    String? sortBy,
    bool? ascending,
  }) => QueueQuery(
    search: search ?? this.search,
    status: status == null ? this.status : status(),
    juryId: juryId == null ? this.juryId : juryId(),
    groupId: groupId == null ? this.groupId : groupId(),
    stageId: stageId == null ? this.stageId : stageId(),
    page: page,
    limit: limit,
    sortBy: sortBy ?? this.sortBy,
    ascending: ascending ?? this.ascending,
  );

  Map<String, String> toParameters() => {
    if (search.trim().isNotEmpty) 'search': search.trim(),
    if (status != null) 'status': status!.code,
    if (juryId != null) 'juryId': '$juryId',
    if (groupId != null) 'groupId': '$groupId',
    if (stageId != null) 'stageId': '$stageId',
    'page': '$page',
    'limit': '$limit',
    'sortBy': sortBy,
    'sortOrder': ascending ? 'ASC' : 'DESC',
  };
}

List<T> queueList<T>(
  dynamic json,
  String key,
  T Function(Map<String, dynamic>) parse,
) => [
  for (final item in ((json as Map)[key] as List? ?? const []))
    parse(Map<String, dynamic>.from(item as Map)),
];
