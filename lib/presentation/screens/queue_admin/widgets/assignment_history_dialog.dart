import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/api_response.dart';
import '../../../../data/models/queue_admin_models.dart';
import 'queue_participant_list.dart';

/// Every assignment of one participant, newest first.
class AssignmentHistoryDialog extends StatefulWidget {
  const AssignmentHistoryDialog({
    super.key,
    required this.participant,
    required this.load,
  });

  final QueueParticipant participant;
  final Future<ApiResponse<List<QueueAssignment>>> Function() load;

  @override
  State<AssignmentHistoryDialog> createState() =>
      _AssignmentHistoryDialogState();
}

class _AssignmentHistoryDialogState extends State<AssignmentHistoryDialog> {
  late Future<ApiResponse<List<QueueAssignment>>> _history = widget.load();

  static final _format = DateFormat('d MMM yyyy, h:mm a');

  @override
  Widget build(BuildContext context) {
    final p = widget.participant;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            p.name,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text(
            [
              p.displayId,
              if (p.queueNumber != null) 'Queue no. ${p.queueNumber}',
              p.status.label,
            ].join(' · '),
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: FutureBuilder(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 96,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final response = snapshot.data;
            if (response == null || !response.success) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(response?.message ?? 'Could not load the history'),
                  TextButton(
                    onPressed: () => setState(() {
                      _history = widget.load();
                    }),
                    child: const Text('Try again'),
                  ),
                ],
              );
            }
            final rows = response.data ?? const <QueueAssignment>[];
            if (rows.isEmpty) {
              return const Text('Not assigned to any jury yet.');
            }
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [for (final row in rows) _row(row)],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _row(QueueAssignment a) {
    final lines = [
      if (a.previousJuryName != null) 'Moved from ${a.previousJuryName}',
      if (a.assignedAt != null)
        'Assigned ${_format.format(a.assignedAt!)}'
            '${a.assignedByName == null ? '' : ' by ${a.assignedByName}'}',
      if (a.startedAt != null) 'Started ${_format.format(a.startedAt!)}',
      if (a.completedAt != null) 'Completed ${_format.format(a.completedAt!)}',
      if (a.closedAt != null) 'Closed ${_format.format(a.closedAt!)}',
      if (a.reason != null) 'Reason: ${a.reason}',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.juryName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                for (final line in lines)
                  Text(
                    line,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          QueueStatusLabel(a.status),
        ],
      ),
    );
  }
}
