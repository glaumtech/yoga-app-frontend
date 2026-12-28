import '../models/api_response.dart';
import '../models/queue_admin_models.dart';

/// Queue Admin API. Implemented by `QueueAdminRepository`; kept separate so the
/// screen does not depend on the app-wide HTTP/session stack (and can be tested).
abstract class QueueAdminApi {
  Future<ApiResponse<List<QueueCompetition>>> competitions();

  Future<ApiResponse<List<QueueCategory>>> categories(int competitionId);

  Future<ApiResponse<QueueParticipantPage>> participants(
    int competitionId,
    QueueCategory category,
    QueueQuery query,
  );

  Future<ApiResponse<QueueStatistics>> statistics(
    int competitionId,
    QueueCategory category,
  );

  /// All juries of the category, or only those who may take [registrationId].
  Future<ApiResponse<List<QueueJury>>> juries(
    int competitionId,
    QueueCategory category, {
    int? registrationId,
  });

  /// All of [juryIds] are assigned, or none.
  Future<ApiResponse<List<QueueAssignment>>> assign({
    required int registrationId,
    required int competitionId,
    required int categoryId,
    required List<int> juryIds,
  });

  Future<ApiResponse<QueueAssignment>> reassign({
    required int assignmentId,
    required int juryId,
    String? reason,
  });

  Future<ApiResponse<List<QueueAssignment>>> history(int registrationId);
}
