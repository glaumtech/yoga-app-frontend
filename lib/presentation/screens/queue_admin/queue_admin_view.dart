import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/queue_admin_models.dart';
import '../../controllers/queue_admin_controller.dart';
import '../../widgets/custom_loader.dart';
import '../../widgets/pinned_scroll_views.dart';
import '../../widgets/searchable_dropdown_field.dart';
import 'widgets/assign_jury_dialog.dart';
import 'widgets/assignment_history_dialog.dart';
import 'widgets/queue_participant_list.dart';

/// Queue Admin page content: choose competition and category, then assign
/// participants to juries.
class QueueAdminView extends StatelessWidget {
  const QueueAdminView({super.key, required this.createController});

  final QueueAdminController Function() createController;

  static const _phoneWidth = 600.0;

  /// Below this the participant table becomes a list.
  static const _tableWidth = 760.0;

  /// From here on the search box and all filters fit in one row.
  static const _oneRowWidth = 960.0;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<QueueAdminController>(
      init: createController(),
      global: false,
      builder: (controller) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isPhone = width < _phoneWidth;
          return Material(
            color: AppColors.surface,
            child: PinnedVerticalScrollView(
              padding: EdgeInsets.all(isPhone ? 12 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _selectors(controller, isPhone),
                  const SizedBox(height: 16),
                  ..._content(context, controller, isPhone, width),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _selectors(QueueAdminController c, bool isPhone) {
    final competitionField = _Labelled(
      'Competition',
      child: SearchableDropdownField(
        key: const ValueKey('queue-competition'),
        selectedValue: c.competition?.id.toString(),
        hintText: c.loadingCompetitions ? 'Loading...' : 'Select competition',
        enabled: c.competitions.isNotEmpty,
        items: [
          for (final item in c.competitions)
            SearchableDropdownItem(
              value: '${item.id}',
              label: _competitionLabel(item),
            ),
        ],
        onChanged: (value) => c.selectCompetition(
          c.competitions.firstWhereOrNull((item) => '${item.id}' == value),
        ),
      ),
    );
    // The mode is only worth showing when a category is offered in both.
    final names = c.categories.map((item) => item.name).toList();
    final categoryField = _Labelled(
      'Category',
      child: SearchableDropdownField(
        key: const ValueKey('queue-category'),
        selectedValue: c.category?.key,
        hintText: c.loadingCategories ? 'Loading...' : 'Select category',
        searchHint: 'Search category...',
        emptyListMessage: 'No categories found',
        enabled: c.categories.isNotEmpty,
        items: [
          for (final item in c.categories)
            SearchableDropdownItem(
              value: item.key,
              label: names.where((name) => name == item.name).length > 1
                  ? '${item.name} (${item.mode == 'ONLINE' ? 'Online' : 'Offline'})'
                  : item.name,
            ),
        ],
        onChanged: (value) => c.selectCategory(
          c.categories.firstWhereOrNull((item) => item.key == value),
        ),
      ),
    );
    final refresh = IconButton(
      key: const ValueKey('queue-refresh'),
      tooltip: 'Refresh',
      icon: const Icon(Icons.refresh),
      onPressed: c.loadingQueue ? null : c.refreshQueue,
    );
    if (isPhone) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          competitionField,
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: categoryField),
              refresh,
            ],
          ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(flex: 3, child: competitionField),
        const SizedBox(width: 16),
        Expanded(flex: 2, child: categoryField),
        const SizedBox(width: 8),
        refresh,
      ],
    );
  }

  static String _competitionLabel(QueueCompetition item) {
    final format = DateFormat('d MMM yyyy');
    final dates = <String>{
      if (item.start != null) format.format(item.start!),
      if (item.end != null) format.format(item.end!),
    }.join(' - ');
    final status = item.status.capitalizeFirst ?? '';
    return [item.name, dates, status].where((s) => s.isNotEmpty).join(' · ');
  }

  List<Widget> _content(
    BuildContext context,
    QueueAdminController c,
    bool isPhone,
    double width,
  ) {
    if (c.error != null) {
      return [
        _Message(
          icon: Icons.error_outline,
          text: c.error!,
          action: 'Try again',
          onAction: c.refreshQueue,
        ),
      ];
    }
    if (c.loadingCompetitions || c.loadingCategories) return const [_Loading()];
    if (c.competitions.isEmpty) {
      return const [
        _Message(
          icon: Icons.event_busy_outlined,
          text: 'No competitions are available to you.',
        ),
      ];
    }
    if (c.competition == null) {
      return const [
        _Message(
          icon: Icons.event_outlined,
          text: 'Select a competition to see its queue.',
        ),
      ];
    }
    if (c.categories.isEmpty) {
      return const [
        _Message(
          icon: Icons.category_outlined,
          text: 'This competition has no categories yet.',
        ),
      ];
    }
    if (c.category == null) {
      return const [
        _Message(
          icon: Icons.category_outlined,
          text: 'Select a category to see its participants.',
        ),
      ];
    }
    final page = c.page;
    if (page == null) return const [_Loading()];
    return [
      if (c.statistics != null) _Statistics(c.statistics!, isPhone: isPhone),
      const SizedBox(height: 16),
      _filters(c, isPhone, width),
      const SizedBox(height: 12),
      SizedBox(
        height: 2,
        child: c.loadingQueue ? const LinearProgressIndicator() : null,
      ),
      if (page.participants.isEmpty)
        c.query.hasFilters
            ? _Message(
                icon: Icons.search_off,
                text: 'No participants match these filters.',
                action: 'Clear filters',
                onAction: c.clearFilters,
              )
            : const _Message(
                icon: Icons.people_outline,
                text: 'No participants are registered in this category yet.',
              )
      else ...[
        QueueParticipantList(
          participants: page.participants,
          asTable: width >= _tableWidth,
          sortBy: c.query.sortBy,
          ascending: c.query.ascending,
          onSort: c.sort,
          onAssign: (participant) => _openAssign(context, c, participant),
          onReassign: (participant, assignment) =>
              _openAssign(context, c, participant, replaced: assignment),
          onHistory: (participant) => showDialog<void>(
            context: context,
            builder: (_) => AssignmentHistoryDialog(
              participant: participant,
              load: () => c.history(participant),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _Pager(page: page, limit: c.query.limit, onPage: c.goToPage),
      ],
    ];
  }

  Widget _filters(QueueAdminController c, bool isPhone, double width) {
    final search = _SearchField(
      // A new category starts with an empty search box.
      key: ValueKey('search-${c.competition?.id}-${c.category?.key}'),
      query: c.query.search,
      onChanged: c.search,
    );
    final group = _filter<int>(
      name: 'group',
      label: 'Group',
      selected: c.query.groupId,
      options: {for (final group in c.page!.groups) group.id: group.name},
      onChanged: c.filterGroup,
    );
    final stage = _filter<int>(
      name: 'stage',
      label: 'Stage',
      selected: c.query.stageId,
      options: {for (final stage in c.page!.stages) stage.id: stage.name},
      onChanged: c.filterStage,
    );
    final status = _filter<QueueStatus>(
      name: 'status',
      label: 'Status',
      selected: c.query.status,
      options: {
        for (final status in QueueStatus.filterable) status: status.label,
      },
      onChanged: c.filterStatus,
    );
    final jury = _filter<int>(
      name: 'jury',
      label: 'Jury',
      selected: c.query.juryId,
      options: {for (final jury in c.juries) jury.id: jury.name},
      onChanged: c.filterJury,
    );
    if (width >= _oneRowWidth) {
      return Row(
        children: [
          Expanded(flex: 2, child: search),
          for (final field in [group, stage, status, jury]) ...[
            const SizedBox(width: 12),
            Expanded(child: field),
          ],
        ],
      );
    }
    final rows = isPhone
        ? [
            [group, stage],
            [status, jury],
          ]
        : [
            [group, stage, status, jury],
          ];
    return Column(
      children: [
        search,
        for (final row in rows) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (index, field) in row.indexed) ...[
                if (index > 0) const SizedBox(width: 12),
                Expanded(child: field),
              ],
            ],
          ),
        ],
      ],
    );
  }

  static Widget _filter<T>({
    required String name,
    required String label,
    required T? selected,
    required Map<T, String> options,
    required ValueChanged<T?> onChanged,
  }) => DropdownButtonFormField<T?>(
    // The field only reads its initial value: rebuild it when that changes.
    key: ValueKey('queue-$name-$selected-${options.length}'),
    initialValue: options.containsKey(selected) ? selected : null,
    isExpanded: true,
    decoration: _inputDecoration(label),
    items: [
      DropdownMenuItem<T?>(child: const Text('All')),
      for (final option in options.entries)
        DropdownMenuItem<T?>(
          value: option.key,
          child: Text(option.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged,
  );

  Future<void> _openAssign(
    BuildContext context,
    QueueAdminController c,
    QueueParticipant participant, {
    QueueOpenAssignment? replaced,
  }) async {
    final message = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AssignJuryDialog(
        participant: participant,
        replaced: replaced,
        competitionName: c.competition!.name,
        categoryName: c.category!.name,
        firstAssignment: c.statistics?.queueActive == false,
        loadJuries: () => c.eligibleJuries(participant),
        save: (juries, reason) => c.saveAssignment(
          participant,
          juries,
          replaced: replaced,
          reason: reason,
        ),
      ),
    );
    if (message == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green[700]),
    );
  }
}

InputDecoration _inputDecoration(String label) => InputDecoration(
  labelText: label,
  isDense: true,
  filled: true,
  fillColor: AppColors.inputFill,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: AppColors.border),
  ),
);

class _Labelled extends StatelessWidget {
  const _Labelled(this.label, {required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
      const SizedBox(height: 6),
      child,
    ],
  );
}

class _SearchField extends StatefulWidget {
  const _SearchField({super.key, required this.query, required this.onChanged});

  final String query;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final _controller = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(_SearchField old) {
    super.didUpdateWidget(old);
    // "Clear filters" empties the query from outside.
    if (old.query.isNotEmpty && widget.query.isEmpty) _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('queue-search'),
    controller: _controller,
    onChanged: widget.onChanged,
    decoration: _inputDecoration(
      'Search by name or ID',
    ).copyWith(prefixIcon: const Icon(Icons.search, size: 20)),
  );
}

class _Statistics extends StatelessWidget {
  const _Statistics(this.statistics, {required this.isPhone});

  final QueueStatistics statistics;
  final bool isPhone;

  @override
  Widget build(BuildContext context) {
    final values = {
      'Total registered': statistics.totalRegistered,
      'Eligible': statistics.eligible,
      'Waiting': statistics.waiting,
      'Assigned': statistics.assigned,
      'In progress': statistics.inProgress,
      'Completed': statistics.completed,
    };
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: isPhone ? 0 : 8),
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: AppColors.border),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Wrap(
          runSpacing: 12,
          children: [
            for (final entry in values.entries)
              SizedBox(
                width: constraints.maxWidth / (isPhone ? 3 : 6),
                child: Column(
                  children: [
                    Text(
                      '${entry.value}',
                      key: ValueKey('stat-${entry.key}'),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      entry.key,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.page, required this.limit, required this.onPage});

  final QueueParticipantPage page;
  final int limit;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final first = page.page * limit + 1;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '$first-${first + page.participants.length - 1} of ${page.total}',
          style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
        IconButton(
          tooltip: 'Previous page',
          icon: const Icon(Icons.chevron_left),
          onPressed: page.page > 0 ? () => onPage(page.page - 1) : null,
        ),
        IconButton(
          tooltip: 'Next page',
          icon: const Icon(Icons.chevron_right),
          onPressed: page.page + 1 < page.totalPages
              ? () => onPage(page.page + 1)
              : null,
        ),
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 64),
    child: Center(child: CustomLoader()),
  );
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 16),
    child: Column(
      children: [
        Icon(icon, size: 40, color: AppColors.textDisabled),
        const SizedBox(height: 12),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
        ),
        if (action != null) ...[
          const SizedBox(height: 12),
          TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ],
    ),
  );
}
