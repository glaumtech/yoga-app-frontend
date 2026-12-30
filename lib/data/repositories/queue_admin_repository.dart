import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';
import '../models/api_response.dart';
import '../models/queue_admin_models.dart';
import 'queue_admin_api.dart';

class QueueAdminRepository implements QueueAdminApi {
  QueueAdminRepository({APIService? apiService})
    : _api = apiService ?? APIService();

  final APIService _api;

  static Map<String, dynamic> _map(dynamic json) =>
      Map<String, dynamic>.from(json as Map);

  static String _queueUrl(
    int competitionId,
    QueueCategory category,
    String resource, [
    Map<String, String> parameters = const {},
  ]) {
    final query = Uri(
      queryParameters: {'mode': category.mode, ...parameters},
    ).query;
    return '${EndPoints.queueAdminCompetitions}/$competitionId'
        '/categories/${category.id}/$resource?$query';
  }

  @override
  Future<ApiResponse<List<QueueCompetition>>> competitions() =>
      _api.getResponse(
        url: EndPoints.queueAdminCompetitions,
        apiType: APIType.aGet,
        fromJson: (json) =>
            queueList(json, 'competitions', QueueCompetition.fromJson),
      );

  @override
  Future<ApiResponse<List<QueueCategory>>> categories(int competitionId) =>
      _api.getResponse(
        url: '${EndPoints.queueAdminCompetitions}/$competitionId/categories',
        apiType: APIType.aGet,
        fromJson: (json) =>
            queueList(json, 'categories', QueueCategory.fromJson),
      );

  @override
  Future<ApiResponse<QueueParticipantPage>> participants(
    int competitionId,
    QueueCategory category,
    QueueQuery query,
  ) => _api.getResponse(
    url: _queueUrl(
      competitionId,
      category,
      'participants',
      query.toParameters(),
    ),
    apiType: APIType.aGet,
    fromJson: (json) => QueueParticipantPage.fromJson(_map(json)),
  );

  @override
  Future<ApiResponse<QueueStatistics>> statistics(
    int competitionId,
    QueueCategory category,
  ) => _api.getResponse(
    url: _queueUrl(competitionId, category, 'statistics'),
    apiType: APIType.aGet,
    fromJson: (json) => QueueStatistics.fromJson(_map(json['statistics'])),
  );

  @override
  Future<ApiResponse<List<QueueJury>>> juries(
    int competitionId,
    QueueCategory category, {
    int? registrationId,
  }) => _api.getResponse(
    url: _queueUrl(competitionId, category, 'juries', {
      if (registrationId != null) 'registrationId': '$registrationId',
    }),
    apiType: APIType.aGet,
    fromJson: (json) => queueList(json, 'juries', QueueJury.fromJson),
  );

  @override
  Future<ApiResponse<List<QueueAssignment>>> assign({
    required int registrationId,
    required int competitionId,
    required int categoryId,
    required List<int> juryIds,
  }) => _api.getResponse(
    url: EndPoints.queueAdminAssignments,
    apiType: APIType.aPost,
    body: {
      'registrationId': registrationId,
      'competitionId': competitionId,
      'categoryId': categoryId,
      'juryIds': juryIds,
    },
    fromJson: (json) =>
        queueList(json, 'assignments', QueueAssignment.fromJson),
  );

  @override
  Future<ApiResponse<QueueAssignment>> reassign({
    required int assignmentId,
    required int juryId,
    String? reason,
  }) => _api.getResponse(
    url: '${EndPoints.queueAdminAssignments}/$assignmentId/reassign',
    apiType: APIType.aPut,
    body: {'juryId': juryId, if (reason != null) 'reason': reason},
    fromJson: (json) => QueueAssignment.fromJson(_map(json['assignment'])),
  );

  @override
  Future<ApiResponse<List<QueueAssignment>>> history(int registrationId) =>
      _api.getResponse(
        url: EndPoints.queueAdminHistory(registrationId),
        apiType: APIType.aGet,
        fromJson: (json) =>
            queueList(json, 'assignments', QueueAssignment.fromJson),
      );
}
