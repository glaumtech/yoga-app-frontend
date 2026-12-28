import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/api_response.dart';
import '../../../../data/models/queue_admin_models.dart';
import '../../../widgets/primary_button.dart';

/// Assigns a participant to as many juries as the category still needs, or moves
/// one assignment to another jury: pick, then confirm. Closes with the success
/// message once the server has saved it.
class AssignJuryDialog extends StatefulWidget {
  const AssignJuryDialog({
    super.key,
    required this.participant,
    required this.competitionName,
    required this.categoryName,
    required this.firstAssignment,
    required this.loadJuries,
    required this.save,
    this.replaced,
  });

  final QueueParticipant participant;
  final String competitionName;
  final String categoryName;

  /// Nobody in this category has been assigned yet.
  final bool firstAssignment;
  final Future<ApiResponse<List<QueueJury>>> Function() loadJuries;

  /// The assignment to move; null to assign more juries.
  final QueueOpenAssignment? replaced;
  final Future<ApiResponse<dynamic>> Function(
    List<QueueJury> juries,
    String? reason,
  )
  save;

  @override
  State<AssignJuryDialog> createState() => _AssignJuryDialogState();
}

class _AssignJuryDialogState extends State<AssignJuryDialog> {
  final _reason = TextEditingController();
  List<QueueJury>? _juries;
  final _selected = <QueueJury>[];
  bool _confirming = false;
  bool _saving = false;
  String? _error;

  bool get _isReassign => widget.replaced != null;

  /// How many juries can be picked.
  int get _limit => _isReassign ? 1 : widget.participant.juriesToAssign;

  String get _selectedNames => _selected.map((jury) => jury.name).join(', ');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _juries = null;
      _error = null;
    });
    final response = await widget.loadJuries();
    if (!mounted) return;
    setState(() {
      if (response.success) {
        _juries = response.data ?? const [];
      } else {
        _error = response.message ?? 'Could not load the juries';
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final reason = _reason.text.trim();
    final response = await widget.save(
      List.of(_selected),
      reason.isEmpty ? null : reason,
    );
    if (!mounted) return;
    if (response.success) {
      Navigator.of(context).pop(
        '${widget.participant.name} '
        '${_isReassign ? 'reassigned' : 'assigned'} to $_selectedNames',
      );
      return;
    }
    setState(() {
      _saving = false;
      _error = response.message ?? 'Could not save the assignment';
    });
  }

  void _toggle(QueueJury jury) => setState(() {
    if (_limit == 1) {
      _selected
        ..clear()
        ..add(jury);
    } else if (!_selected.remove(jury)) {
      _selected.add(jury);
    }
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: Text(
          _confirming
              ? 'Confirm ${_isReassign ? 'reassignment' : 'assignment'}'
              : _isReassign
              ? 'Reassign participant'
              : 'Assign to jury',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ..._confirming ? _confirmation() : _selection(),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving
                ? null
                : _confirming
                ? () => setState(() {
                    _confirming = false;
                    _error = null;
                  })
                : () => Navigator.of(context).pop(),
            child: Text(_confirming ? 'Back' : 'Cancel'),
          ),
          PrimaryButton(
            text: _confirming ? 'Confirm' : 'Continue',
            width: 130,
            height: 40,
            isLoading: _saving,
            onPressed: _confirming
                ? _save
                : _selected.isEmpty
                ? null
                : () => setState(() => _confirming = true),
          ),
        ],
      ),
    );
  }

  List<Widget> _selection() {
    final p = widget.participant;
    final juries = _juries;
    return [
      _Detail('Participant', '${p.name} (${p.displayId})'),
      _Detail('Competition', widget.competitionName),
      _Detail('Category', widget.categoryName),
      _Detail('Queue number', p.queueNumber?.toString() ?? '-'),
      _Detail('Status', p.status.label),
      if (_isReassign)
        _Detail('Current jury', widget.replaced!.juryName)
      else ...[
        if (p.assignments.isNotEmpty)
          _Detail(
            'Assigned to',
            p.assignments.map((a) => a.juryName).join(', '),
          ),
        if (p.scoredByJuries.isNotEmpty)
          _Detail('Scored by', p.scoredByJuries.join(', ')),
      ],
      const SizedBox(height: 12),
      Row(
        children: [
          const Expanded(
            child: Text(
              'Eligible juries',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (_limit > 1 && juries != null && juries.isNotEmpty)
            Text(
              '${_selected.length} of $_limit selected',
              key: const ValueKey('jury-selection-count'),
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
      if (_limit > 1 && juries != null && juries.isNotEmpty)
        Text(
          'Select up to $_limit juries. Each one scores separately.',
          style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
        ),
      const SizedBox(height: 4),
      if (juries == null && _error == null)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        )
      else if (juries == null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: _load, child: const Text('Try again')),
        )
      else if (juries.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'No ${_isReassign ? 'other ' : ''}jury can score this participant. '
            'A jury needs the same category, stage and gender and must not '
            'have scored the participant yet.',
            style: const TextStyle(color: AppColors.textMuted),
          ),
        )
      else
        for (final jury in juries) _juryTile(jury),
    ];
  }

  Widget _juryTile(QueueJury jury) {
    final selected = _selected.contains(jury);
    final multiple = _limit > 1;
    final enabled = !multiple || selected || _selected.length < _limit;
    final open = jury.assignedCount + jury.inProgressCount;
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: !multiple,
      enabled: enabled,
      child: InkWell(
        key: ValueKey('jury-${jury.id}'),
        onTap: enabled ? () => _toggle(jury) : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: selected ? AppTheme.accentSoft() : null,
              border: const Border(
                bottom: BorderSide(color: AppColors.divider),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  multiple
                      ? (selected
                            ? Icons.check_box
                            : Icons.check_box_outline_blank)
                      : (selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked),
                  size: 20,
                  color: selected ? AppTheme.primaryColor : AppColors.textMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        jury.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        [
                          'ID ${jury.id}',
                          if (jury.stages.isNotEmpty) jury.stages.join(', '),
                          '$open in queue',
                          '${jury.completedCount} completed',
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  jury.scoring ? 'Scoring now' : 'Available',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: jury.scoring
                        ? AppColors.warning
                        : const Color(0xFF2E7D32),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _confirmation() {
    final p = widget.participant;
    return [
      _Detail('Participant', '${p.name} (${p.displayId})'),
      _Detail('Queue number', p.queueNumber?.toString() ?? '-'),
      if (_isReassign) _Detail('Current jury', widget.replaced!.juryName),
      _Detail(
        _isReassign
            ? 'New jury'
            : _selected.length == 1
            ? 'Jury'
            : 'Juries (${_selected.length})',
        _selectedNames,
      ),
      if (_isReassign) ...[
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('reassign-reason'),
          controller: _reason,
          enabled: !_saving,
          maxLength: 255,
          decoration: const InputDecoration(
            labelText: 'Reason (optional)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
      if (widget.firstAssignment) ...[
        const SizedBox(height: 12),
        Text(
          'This is the first assignment in ${widget.categoryName}. From now on '
          'juries only see participants of this category that you assign to them.',
          style: const TextStyle(color: AppColors.warning),
        ),
      ],
    ];
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 118,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}
