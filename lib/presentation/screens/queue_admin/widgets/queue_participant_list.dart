import 'package:flutter/material.dart';
import 'package:get/get_utils/get_utils.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/queue_admin_models.dart';
import '../../../widgets/responsive_admin_table.dart';

class QueueStatusLabel extends StatelessWidget {
  const QueueStatusLabel(this.status, {super.key});

  final QueueStatus status;

  static Color colorOf(QueueStatus status) => switch (status) {
    QueueStatus.waiting => AppColors.warning,
    QueueStatus.assigned => const Color(0xFF1565C0),
    QueueStatus.inProgress => const Color(0xFF6A1B9A),
    QueueStatus.completed => const Color(0xFF2E7D32),
    _ => AppColors.textMuted,
  };

  @override
  Widget build(BuildContext context) {
    final color = colorOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Participants of one page: a sortable table, or a list on narrow screens.
class QueueParticipantList extends StatelessWidget {
  const QueueParticipantList({
    super.key,
    required this.participants,
    required this.asTable,
    required this.sortBy,
    required this.ascending,
    required this.onSort,
    required this.onAssign,
    required this.onReassign,
    required this.onHistory,
  });

  final List<QueueParticipant> participants;
  final bool asTable;
  final String sortBy;
  final bool ascending;
  final ValueChanged<String> onSort;
  final ValueChanged<QueueParticipant> onAssign;
  final void Function(QueueParticipant, QueueOpenAssignment) onReassign;
  final ValueChanged<QueueParticipant> onHistory;

  /// Header and server sort key; null = not sortable.
  static const _columns = <(String, String?)>[
    ('Queue no.', 'queueNumber'),
    ('Participant ID', 'registrationNo'),
    ('Name', 'participantName'),
    ('Group / stage', null),
    ('Gender', 'gender'),
    ('Registration', 'registrationStatus'),
    ('Jury', 'jury'),
    ('Status', 'queueStatus'),
    ('Action', null),
  ];

  @override
  Widget build(BuildContext context) => asTable ? _table() : _list();

  Widget _table() {
    return ResponsiveAdminTable(
      padding: EdgeInsets.zero,
      border: const TableBorder(
        horizontalInside: BorderSide(color: AppColors.divider),
        bottom: BorderSide(color: AppColors.divider),
      ),
      columnWidths: const {
        0: FixedColumnWidth(84),
        1: FlexColumnWidth(1.6),
        2: FlexColumnWidth(2.2),
        3: FlexColumnWidth(1.5),
        4: FixedColumnWidth(84),
        5: FixedColumnWidth(108),
        6: FlexColumnWidth(1.8),
        7: FixedColumnWidth(112),
        8: FixedColumnWidth(152),
      },
      rows: [
        TableRow(
          decoration: BoxDecoration(color: AppTheme.accentSoft()),
          children: [for (final column in _columns) _header(column)],
        ),
        for (final p in participants)
          TableRow(
            children: [
              _cell(
                Text(
                  p.queueNumber?.toString() ?? '-',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              _text(p.displayId),
              _text(p.name, bold: true),
              _text(_groupAndStage(p)),
              _text(p.gender?.toLowerCase().capitalizeFirst ?? '-'),
              _text(_registrationStatus(p)),
              _cell(_jury(p)),
              _cell(
                Align(
                  alignment: Alignment.centerLeft,
                  child: QueueStatusLabel(p.status),
                ),
              ),
              _cell(
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: _actions(p),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _header((String, String?) column) {
    final (label, key) = column;
    final sorted = key != null && key == sortBy;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          if (sorted)
            Icon(
              ascending ? Icons.arrow_upward : Icons.arrow_downward,
              size: 14,
            ),
        ],
      ),
    );
    return key == null
        ? content
        : InkWell(onTap: () => onSort(key), child: content);
  }

  static Widget _cell(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    child: child,
  );

  static Widget _text(String text, {bool bold = false}) => _cell(
    Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
      ),
    ),
  );

  static String _groupAndStage(QueueParticipant p) => [
    if (p.groupName != null) p.groupName!,
    if (p.stageName != null) p.stageName!,
  ].join(' / ').ifEmptyDash;

  static String _registrationStatus(QueueParticipant p) =>
      p.registrationStatus?.toLowerCase().capitalizeFirst ?? '-';

  /// Current juries, and who has already scored when several juries are needed.
  static Widget _jury(QueueParticipant p) {
    const small = TextStyle(fontSize: 12, color: AppColors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in p.assignments) ...[
          Text(
            // With one jury the status column already says it.
            p.assignments.length > 1 && a.status == QueueStatus.inProgress
                ? '${a.juryName} (scoring)'
                : a.juryName,
            style: const TextStyle(fontSize: 13.5),
          ),
          if (!a.juryActive)
            const Text(
              'Jury was removed. Reassign.',
              style: TextStyle(fontSize: 12, color: AppColors.error),
            ),
        ],
        if (p.scoredByJuries.isNotEmpty)
          Text('Scored by ${p.scoredByJuries.join(', ')}', style: small),
        if (p.juriesRequired > 1)
          Text(
            '${p.juriesCompleted} of ${p.juriesRequired} juries done',
            style: small,
          ),
        if (p.assignments.isEmpty &&
            p.scoredByJuries.isEmpty &&
            p.juriesRequired <= 1)
          const Text('-'),
      ],
    );
  }

  static final _actionStyle = TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    visualDensity: VisualDensity.compact,
  );

  List<Widget> _actions(QueueParticipant p) => [
    if (p.canAssign)
      TextButton(
        key: ValueKey('assign-${p.registrationId}'),
        onPressed: () => onAssign(p),
        style: _actionStyle,
        child: const Text('Assign'),
      ),
    if (p.reassignable.length == 1)
      TextButton(
        key: ValueKey('reassign-${p.registrationId}'),
        onPressed: () => onReassign(p, p.reassignable.first),
        style: _actionStyle,
        child: const Text('Reassign'),
      )
    else if (p.reassignable.length > 1)
      MenuAnchor(
        menuChildren: [
          for (final a in p.reassignable)
            MenuItemButton(
              onPressed: () => onReassign(p, a),
              child: Text('Replace ${a.juryName}'),
            ),
        ],
        builder: (_, menu, _) => TextButton(
          key: ValueKey('reassign-${p.registrationId}'),
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          style: _actionStyle,
          child: const Text('Reassign'),
        ),
      ),
    IconButton(
      key: ValueKey('history-${p.registrationId}'),
      tooltip: 'View history',
      icon: const Icon(Icons.history, size: 20),
      visualDensity: VisualDensity.compact,
      onPressed: () => onHistory(p),
    ),
  ];

  Widget _list() {
    return Column(
      children: [
        for (final p in participants)
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    p.queueNumber?.toString() ?? '-',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          p.displayId,
                          p.gender?.toLowerCase().capitalizeFirst ?? '-',
                          _groupAndStage(p),
                          _registrationStatus(p),
                        ].where((s) => s != '-').join(' · '),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _jury(p),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    QueueStatusLabel(p.status),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 130),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: _actions(p),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

extension on String {
  String get ifEmptyDash => isEmpty ? '-' : this;
}
