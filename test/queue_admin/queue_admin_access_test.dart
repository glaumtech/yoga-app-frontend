import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/core/utils/permission_store.dart';
import 'package:yoga_champ/core/utils/role_display_name.dart';
import 'package:yoga_champ/data/models/queue_admin_models.dart';
import 'package:yoga_champ/data/models/user_management_model.dart';

void main() {
  test('Queue Admin permission opens the queue but not the dashboard', () {
    final store = PermissionStore()..setKeys(['menu_queue_admin']);
    expect(store.has('MENU_QUEUE_ADMIN'), isTrue);
    expect(store.canAccessAdminDashboard(), isFalse);
    store.setKeys(['MENU_REPORTS']);
    expect(store.has('MENU_QUEUE_ADMIN'), isFalse);
  });

  test('Queue Admin users are labelled whatever id the role has', () {
    final user = UserManagementModel.fromJson({
      'id': 5,
      'name': 'Desk',
      'userTypeId': 42,
      'userTypeName': 'QUEUE_ADMIN',
    });
    expect(user.type, 'QUEUE ADMIN');
    expect(displayRoleName('QUEUE_ADMIN'), 'Queue Admin');
  });

  test('query parameters contain only what was set', () {
    expect(const QueueQuery().toParameters(), {
      'page': '0',
      'limit': '20',
      'sortBy': 'queueNumber',
      'sortOrder': 'ASC',
    });
    expect(
      const QueueQuery(
        search: ' a ',
        status: QueueStatus.inProgress,
        juryId: 3,
      ).toParameters(),
      containsPair('status', 'IN_PROGRESS'),
    );
  });
}
