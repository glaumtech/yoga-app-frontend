import 'package:flutter/material.dart';

import '../../../data/repositories/queue_admin_repository.dart';
import '../../controllers/queue_admin_controller.dart';
import '../../widgets/admin_sidebar_layout.dart';
import 'queue_admin_view.dart';

class QueueAdminScreen extends StatelessWidget {
  const QueueAdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminSidebarLayout(
      title: 'Queue Admin',
      child: QueueAdminView(
        createController: () => QueueAdminController(QueueAdminRepository()),
      ),
    );
  }
}
