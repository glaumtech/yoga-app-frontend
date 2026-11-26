import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../routes/app_routes.dart';
import '../controllers/competition_controller.dart';
import '../controllers/competition_renewal_reminder_controller.dart';

/// Header bell for "event end date has arrived — renew?" reminders.
///
/// On first build it loads the reminders and, once per competition per
/// session, pops up the Yes/No prompt. "Yes" shows the renewal option;
/// "Renew competition" opens the Create form pre-filled with a full copy.
class CompetitionRenewalReminderButton extends StatefulWidget {
  const CompetitionRenewalReminderButton({super.key});

  @override
  State<CompetitionRenewalReminderButton> createState() =>
      _CompetitionRenewalReminderButtonState();
}

class _CompetitionRenewalReminderButtonState
    extends State<CompetitionRenewalReminderButton> {
  static bool _autoPromptOpen = false;

  CompetitionRenewalReminderController get _controller =>
      Get.isRegistered<CompetitionRenewalReminderController>()
          ? Get.find<CompetitionRenewalReminderController>()
          : Get.put(CompetitionRenewalReminderController(), permanent: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAndAutoPrompt());
  }

  Future<void> _loadAndAutoPrompt() async {
    await _controller.load();
    if (!mounted || _autoPromptOpen) return;
    final next = _controller.takeNextAutoPrompt();
    if (next == null) return;
    _autoPromptOpen = true;
    try {
      await showRenewalPrompt(context, next);
    } finally {
      _autoPromptOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Obx(() {
      final count = controller.count;
      if (count == 0) return const SizedBox.shrink();
      return IconButton(
        tooltip: 'Competitions ending — renew?',
        onPressed: () => _openList(context, controller),
        icon: Badge(
          isLabelVisible: count > 0,
          label: Text(count > 99 ? '99+' : '$count'),
          child: const Icon(Icons.event_repeat_outlined, color: Colors.white),
        ),
      );
    });
  }

  Future<void> _openList(
    BuildContext context,
    CompetitionRenewalReminderController controller,
  ) async {
    await controller.load();
    if (!context.mounted) return;
    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Competitions ending'),
        contentPadding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
        content: SizedBox(
          width: 440,
          child: Obx(() {
            if (controller.reminders.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No competitions need renewal right now.'),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              itemCount: controller.reminders.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final item = controller.reminders[index];
                final ended =
                    CompetitionRenewalReminderController.hasEnded(item);
                return ListTile(
                  leading: Icon(
                    ended ? Icons.event_busy_outlined : Icons.schedule,
                    color: ended ? Colors.red.shade400 : Colors.orange.shade700,
                  ),
                  title: Text(
                    item['competitionName']?.toString() ?? 'Competition',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${ended ? 'Ended' : 'Ends'} '
                    '${CompetitionRenewalReminderController.endDateLabel(item)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(dialogContext).pop(item),
                );
              },
            );
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (picked != null && context.mounted) {
      await showRenewalPrompt(context, picked);
    }
  }
}

/// Step 1: "The event end date has arrived. Would you like to renew it?"
/// Yes → step 2 (renewal option). No → reminder dismissed for good.
/// Later → closes; the reminder stays under the header icon.
Future<void> showRenewalPrompt(
  BuildContext context,
  Map<String, dynamic> item,
) async {
  final controller = Get.find<CompetitionRenewalReminderController>();
  final competitionId =
      CompetitionRenewalReminderController.competitionIdOf(item);
  if (competitionId == null) return;
  final name = item['competitionName']?.toString() ?? 'Competition';

  final answer = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(
        Icons.event_repeat_outlined,
        color: AppTheme.primaryColor,
        size: 32,
      ),
      title: Text(name, textAlign: TextAlign.center),
      content: Text(
        CompetitionRenewalReminderController.messageOf(item),
        textAlign: TextAlign.center,
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop('later'),
          child: const Text('Later'),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop('no'),
              child: const Text('No'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop('yes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Yes'),
            ),
          ],
        ),
      ],
    ),
  );
  if (!context.mounted) return;

  if (answer == 'no') {
    final ok = await controller.dismiss(competitionId);
    if (!ok && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(controller.errorMessage.value)),
      );
    }
    return;
  }
  if (answer != 'yes') return;

  await _showRenewalOption(context, competitionId, name);
}

/// Step 2: the renewal option. "Renew competition" duplicates the competition
/// into the Create form so it can be reviewed and saved as a new one.
Future<void> _showRenewalOption(
  BuildContext context,
  int competitionId,
  String name,
) async {
  final renew = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Renew competition'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('A new competition will be created from "$name" with:'),
            const SizedBox(height: 12),
            for (final line in const [
              'All competition details and the brochure',
              'All categories with their configurations and fees',
              'Prizes, stages, groups and grades',
              'New dates, starting after the current event ends',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(line)),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text(
              'Participants, registrations, scores and the Google Drive '
              'folder are not copied. Nothing is saved until you review the '
              'form and click Save.',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 12.5),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          icon: const Icon(Icons.autorenew, size: 18),
          label: const Text('Renew competition'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    ),
  );
  if (renew != true || !context.mounted) return;

  final competitionController = Get.find<CompetitionController>();
  context.go(AppRoutes.createCompetition);
  final ok =
      await competitionController.renewCompetitionById(context, competitionId);
  if (ok) {
    Get.find<CompetitionRenewalReminderController>()
        .markRenewing(competitionId);
  }
}
