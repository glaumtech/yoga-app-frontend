part of 'participant_video_upload_screen.dart';

const double _twoColumnWidth = 860;

/// Buttons on these pages use the darker leaf green so labels stay readable.
ThemeData _participantTheme(BuildContext context) {
  final base = Theme.of(context);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
  final textStyle = (base.textTheme.bodyMedium ?? const TextStyle()).merge(
    label,
  );
  return base.copyWith(
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _Palette.leaf,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: shape,
        textStyle: textStyle,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _Palette.leaf,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        side: const BorderSide(color: _Palette.line),
        shape: shape,
        textStyle: textStyle,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _Palette.leaf,
        shape: shape,
        textStyle: textStyle.copyWith(fontSize: 14),
      ),
    ),
  );
}

Future<void> _previewSavedVideo(
  BuildContext context,
  ParticipantVideoController controller,
  ParticipantVideoModel entry,
) async {
  final url = await controller.savedVideoUrl(entry, action: 'preview');
  if (url == null || !context.mounted) return;
  await SavedVideoPreviewDialog.show(
    context,
    url: url,
    title: controller.savedVideoFileName(entry),
    onDownload: () => controller.downloadSavedVideo(entry),
  );
}

class _ParticipantLayout extends StatelessWidget {
  final ParticipantVideoController controller;
  final bool isMobile;

  const _ParticipantLayout({required this.controller, required this.isMobile});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final session = controller.session.value;
      if (session == null) return _login();

      final asana = session.asanaVideoOnly;
      final main = asana
          ? _AsanaVideoView(controller: controller, isMobile: isMobile)
          : _ChallengeView(controller: controller, isMobile: isMobile);
      final hasCertificates =
          controller.canDownloadWinnerCertificate ||
          controller.canDownloadCertificate ||
          controller.certificatePendingMessage.isNotEmpty;
      final aside = <Widget>[
        if (hasCertificates) _CertificatesPanel(controller: controller),
        if (!asana && _showRanking) _RankingPanel(controller: controller),
      ];

      return LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _twoColumnWidth;
          final header = <Widget>[
            _ParticipantHeader(controller: controller, session: session),
            _StatusMessages(controller: controller),
            SizedBox(height: isMobile ? 20 : 28),
          ];
          if (!wide || aside.isEmpty) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...header,
                    main,
                    for (final panel in aside) ...[
                      const SizedBox(height: 16),
                      panel,
                    ],
                  ],
                ),
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...header,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 13, child: main),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 7,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < aside.length; i++) ...[
                          if (i > 0) const SizedBox(height: 16),
                          aside[i],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      );
    });
  }

  /// Ranking is by count, so a video challenge with no counts has nothing to rank.
  bool get _showRanking {
    if (controller.activeMode != ParticipantVideoController.modeVideo) {
      return true;
    }
    final toppers = controller.toppers.value;
    return toppers != null &&
        (toppers.total.top10.isNotEmpty ||
            toppers.week.top10.isNotEmpty ||
            toppers.today.top10.isNotEmpty);
  }

  Widget _login() {
    final showRanking =
        !controller.isAsanaVideoOnly &&
        (controller.toppers.value?.total.top10 ?? const []).isNotEmpty;
    final login = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: _LoginPanel(controller: controller),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!showRanking) return Center(child: login);
        final ranking = _RankingPanel(controller: controller, totalOnly: true);
        if (constraints.maxWidth < _twoColumnWidth) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [login, const SizedBox(height: 16), ranking],
              ),
            ),
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(flex: 13, child: login),
            const SizedBox(width: 24),
            Flexible(flex: 9, child: ranking),
          ],
        );
      },
    );
  }
}

class _ParticipantHeader extends StatelessWidget {
  final ParticipantVideoController controller;
  final ParticipantVideoSession session;

  const _ParticipantHeader({required this.controller, required this.session});

  Future<void> _switchParticipant(BuildContext context) async {
    await controller.switchParticipant();
    if (!context.mounted) return;
    context.go(AppRoutes.participantVideoUpload);
  }

  @override
  Widget build(BuildContext context) {
    final name = (session.participantName ?? '').trim();
    final number = (session.registrationNo ?? '').trim();
    final category = (session.categoryName ?? '').trim();
    final competition = (session.competitionName ?? '').trim();

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 620;
        final identity = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name.isEmpty ? number : name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: stacked ? 26 : 34,
                height: 1.2,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.4,
                color: _Palette.text,
              ),
            ),
            if (competition.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                competition,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  color: _Palette.text,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 20,
              runSpacing: 4,
              children: [
                if (name.isNotEmpty && number.isNotEmpty)
                  _HeaderFact(label: 'Participant no.', value: number),
                if (category.isNotEmpty)
                  _HeaderFact(label: 'Category', value: category),
              ],
            ),
          ],
        );
        final actions = Obx(
          () => Wrap(
            spacing: 4,
            children: [
              TextButton(
                onPressed: controller.isOpeningFeedback.value
                    ? null
                    : controller.openFeedbackDialog,
                child: Text(
                  controller.isOpeningFeedback.value
                      ? 'Opening...'
                      : 'Give feedback',
                ),
              ),
              TextButton(
                onPressed: () => _switchParticipant(context),
                child: const Text('Switch participant'),
              ),
            ],
          ),
        );
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              identity,
              const SizedBox(height: 4),
              // Line the button text up with the name above it.
              Transform.translate(offset: const Offset(-12, 0), child: actions),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: identity),
            const SizedBox(width: 16),
            actions,
          ],
        );
      },
    );
  }
}

class _HeaderFact extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderFact({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: _supportingText,
        children: [
          TextSpan(text: '$label '),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: _Palette.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusMessages extends StatelessWidget {
  final ParticipantVideoController controller;

  const _StatusMessages({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final success = controller.successMessage.value;
      final error = controller.errorMessage.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (success.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Banner(
              color: _Palette.leafSoft,
              border: _Palette.leaf.withValues(alpha: 0.35),
              icon: Icons.check_circle_outline,
              iconColor: _Palette.leaf,
              text: success,
              textColor: _Palette.text,
            ),
          ],
          if (error.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Banner(
              color: const Color(0xFFFDEDEB),
              border: const Color(0xFFF0B8B2),
              icon: Icons.error_outline,
              iconColor: const Color(0xFFB3261E),
              text: error,
              textColor: const Color(0xFF7A1B15),
            ),
          ],
        ],
      );
    });
  }
}

// ── Online challenge ────────────────────────────────────────────────────────

class _ChallengeView extends StatelessWidget {
  final ParticipantVideoController controller;
  final bool isMobile;

  const _ChallengeView({required this.controller, required this.isMobile});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TodayPanel(controller: controller, isMobile: isMobile),
          if (controller.hasStarted) ...[
            const SizedBox(height: 16),
            _PracticeCalendar(controller: controller, isMobile: isMobile),
          ],
        ],
      );
    });
  }
}

/// The one thing to do now: start, add today's entry, or review it.
class _TodayPanel extends StatelessWidget {
  final ParticipantVideoController controller;
  final bool isMobile;

  const _TodayPanel({required this.controller, required this.isMobile});

  void _open(BuildContext context, DateTime date) {
    _openDateLogDialog(
      context,
      controller: controller,
      date: date,
      isMobile: isMobile,
    );
  }

  Future<void> _start(BuildContext context) async {
    final ok = await controller.startDailyLog();
    if (!ok || !context.mounted) return;
    final today = controller.today;
    if (controller.isSelectableDate(today) &&
        !controller.isDurationExpiredDate(today)) {
      _open(context, today);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final session = controller.session.value;
      if (session == null) return const SizedBox.shrink();
      final today = controller.today;
      final duration = controller.configuredDurationDays;
      final isCount =
          controller.activeMode == ParticipantVideoController.modeCount;
      final isVideo =
          controller.activeMode == ParticipantVideoController.modeVideo;
      final entry = session.entryFor(today);
      final savedToday = entry?.hasSubmission == true;
      final savedDays = session.entries.where((e) => e.hasSubmission).length;
      final latest = controller.savedVideos.firstOrNull;

      String context1;
      String title;
      String? detail;
      String? action;
      VoidCallback? onAction;

      if (!controller.hasStarted) {
        context1 = DateFormat('EEEE, d MMMM').format(today);
        title = 'Ready to begin?';
        detail = duration == null
            ? 'Day 1 is the day you start.'
            : 'Day 1 is the day you start. The challenge runs for '
                  '$duration ${duration == 1 ? 'day' : 'days'}.';
        action = 'Start today';
        onAction = () => _start(context);
      } else if (controller.isSubmissionPeriodOver) {
        context1 = 'Challenge complete';
        title = duration == null
            ? 'Your challenge has ended'
            : 'You reached day $duration';
        detail =
            'New entries are closed. Renew the challenge to keep logging your practice.';
      } else {
        final day = controller.dayCountHighlight.value;
        context1 = [
          DateFormat('EEEE, d MMMM').format(today),
          if (day != null)
            duration == null ? 'day $day' : 'day $day of $duration',
        ].join(', ');
        if (controller.videoUploadLimitReached && latest?.entryDate != null) {
          title = 'Your final video is saved';
          detail = 'You have used all your uploads.';
          action = 'View your video';
          onAction = () => _open(context, latest!.entryDate!);
        } else if (controller.isSingleVideo && latest != null) {
          title = 'Your video is saved';
          action = 'View or replace video';
          onAction = () => _open(context, latest.entryDate ?? today);
        } else if (savedToday && entry!.isCount) {
          title = 'Today\'s count: ${entry.countValue ?? 0}';
          action = 'Change count';
          onAction = () => _open(context, today);
        } else if (savedToday) {
          title = 'Today\'s video is saved';
          action = 'View or replace video';
          onAction = () => _open(context, today);
        } else {
          title = isCount
              ? 'Log today\'s count'
              : isVideo
              ? 'Add today\'s video'
              : 'Add today\'s practice';
          action = isCount
              ? 'Enter count'
              : isVideo
              ? 'Add video'
              : 'Add entry';
          onAction = () => _open(context, today);
        }
      }

      final onDark = Colors.white.withValues(alpha: 0.82);
      final busy = controller.isStarting.value;
      final figures = <Widget>[
        if (controller.hasStarted && !controller.isSingleVideo)
          _PanelFigure(
            value: duration == null ? '$savedDays' : '$savedDays of $duration',
            label: 'days saved',
          ),
        if (controller.hasStarted && isCount)
          _PanelFigure(
            value: NumberFormat.decimalPattern().format(
              controller.totalCountHighlight.value,
            ),
            label: 'total count',
          ),
      ];

      return Container(
        padding: EdgeInsets.all(isMobile ? 20 : 28),
        decoration: BoxDecoration(
          color: _Palette.leafDeep,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context1,
              style: TextStyle(fontSize: 14, height: 1.4, color: onDark),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: isMobile ? 24 : 28,
                height: 1.25,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: Colors.white,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(
                detail,
                style: TextStyle(fontSize: 14, height: 1.5, color: onDark),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                width: isMobile ? double.infinity : null,
                child: ElevatedButton(
                  onPressed: busy ? null : onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _Palette.leafDeep,
                    disabledBackgroundColor: Colors.white70,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                  ),
                  child: Text(busy ? 'Starting...' : action),
                ),
              ),
            ],
            if (figures.isNotEmpty) ...[
              const SizedBox(height: 24),
              if (duration != null && !controller.isSingleVideo) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: (savedDays / duration).clamp(0.0, 1.0),
                    minHeight: 6,
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    semanticsLabel: 'Days saved',
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Wrap(spacing: 28, runSpacing: 6, children: figures),
            ],
          ],
        ),
      );
    });
  }
}

class _PanelFigure extends StatelessWidget {
  final String value;
  final String label;

  const _PanelFigure({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: 14,
          color: Colors.white.withValues(alpha: 0.82),
        ),
        children: [
          TextSpan(
            text: value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          TextSpan(text: ' $label'),
        ],
      ),
    );
  }
}

/// Month view where saved days join into one continuous strip, so an unbroken
/// run of practice reads at a glance.
class _PracticeCalendar extends StatelessWidget {
  final ParticipantVideoController controller;
  final bool isMobile;

  const _PracticeCalendar({required this.controller, required this.isMobile});

  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  bool _isSaved(DateTime date) =>
      controller.session.value?.entryFor(date)?.hasSubmission == true;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final month = controller.visibleCalendarMonth;
      final today = controller.today;
      final onCurrentMonth =
          month.year == today.year && month.month == today.month;
      final offset = DateTime(month.year, month.month, 1).weekday % 7;
      final days = DateTime(month.year, month.month + 1, 0).day;
      final rows = (offset + days + 6) ~/ 7;
      final start = controller.startedOn;
      final rule = controller.videoUploadRuleMessage;

      DateTime? dateAt(int row, int col) {
        final day = row * 7 + col - offset + 1;
        if (day < 1 || day > days) return null;
        return DateTime(month.year, month.month, day);
      }

      return _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('MMMM yyyy').format(month),
                    style: _sectionTitle,
                  ),
                ),
                if (!onCurrentMonth)
                  TextButton(
                    onPressed: () => controller.calendarMonth.value = DateTime(
                      today.year,
                      today.month,
                      1,
                    ),
                    child: const Text('Today'),
                  ),
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: controller.canGoToPreviousMonth
                      ? () => controller.changeMonth(-1)
                      : null,
                  color: _Palette.text,
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: controller.canGoToNextMonth
                      ? () => controller.changeMonth(1)
                      : null,
                  color: _Palette.text,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final label in _weekdays)
                  Expanded(
                    child: Text(
                      isMobile ? label.substring(0, 1) : label,
                      textAlign: TextAlign.center,
                      semanticsLabel: label,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _Palette.muted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (var row = 0; row < rows; row++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: _dayCell(
                          context,
                          date: dateAt(row, col),
                          lastColumn: col == 6,
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Text(
              [
                'Filled days are saved. Tap any day'
                    '${start == null ? '' : ' since ${DateFormat('d MMMM').format(start)}'}'
                    ' to add or change its entry.',
                if (rule.isNotEmpty) rule,
              ].join(' '),
              style: _supportingText.copyWith(fontSize: 13),
            ),
          ],
        ),
      );
    });
  }

  Widget _dayCell(
    BuildContext context, {
    required DateTime? date,
    required bool lastColumn,
  }) {
    const height = 48.0;
    if (date == null) return const SizedBox(height: height);
    final entry = controller.session.value?.entryFor(date);
    final saved = entry?.hasSubmission == true;
    final expired = controller.isDurationExpiredDate(date);
    final open = controller.isSelectableDate(date);
    final isToday = controller.isSameDay(date, controller.today);

    const round = Radius.circular(height / 2);
    // Runs also join across week rows and months: the edge is left square there.
    final joinsLeft =
        saved && _isSaved(DateTime(date.year, date.month, date.day - 1));
    final joinsRight =
        saved && _isSaved(DateTime(date.year, date.month, date.day + 1));
    final radius = BorderRadius.horizontal(
      left: joinsLeft ? Radius.zero : round,
      right: joinsRight ? Radius.zero : round,
    );
    final color = saved
        ? Colors.white
        : open && !expired
        ? _Palette.text
        : _Palette.muted.withValues(alpha: 0.55);

    final cell = Semantics(
      button: open,
      label:
          '${DateFormat('d MMMM').format(date)}'
          '${isToday ? ', today' : ''}'
          '${saved
              ? entry!.isCount
                    ? ', count ${entry.countValue ?? 0}'
                    : ', video saved'
              : open
              ? ', no entry'
              : ''}',
      excludeSemantics: true,
      onTap: open ? () => _onTapDay(context, date, expired) : null,
      child: Material(
        color: saved ? _Palette.leaf : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          focusColor: _Palette.marigold.withValues(alpha: 0.45),
          onTap: open ? () => _onTapDay(context, date, expired) : null,
          child: SizedBox(
            height: height,
            child: Center(
              child: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: isToday
                      ? Border.all(
                          color: saved ? Colors.white : _Palette.leaf,
                          width: 2,
                        )
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${date.day}',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.15,
                        fontWeight: saved || isToday
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: color,
                      ),
                    ),
                    if (entry?.isCount == true)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${entry!.countValue ?? 0}',
                          style: const TextStyle(
                            fontSize: 11,
                            height: 1.15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!joinsRight || lastColumn) return cell;
    // Covers the sub-pixel seam between two joined days.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 0,
          bottom: 0,
          right: -1,
          width: 2,
          child: ColoredBox(color: _Palette.leaf),
        ),
        cell,
      ],
    );
  }

  void _onTapDay(BuildContext context, DateTime date, bool expired) {
    if (expired) {
      AppDialog.show(
        context,
        title: 'Continue your challenge',
        message:
            'You\'ve completed the days set for this challenge.\n\n'
            'Renew to keep going and log more days.',
        confirmText: 'Got it',
      );
      return;
    }
    _openDateLogDialog(
      context,
      controller: controller,
      date: date,
      isMobile: isMobile,
    );
  }
}

// ── Online asanas ───────────────────────────────────────────────────────────

/// Review the submitted video, and upload or replace it.
class _AsanaVideoView extends StatefulWidget {
  final ParticipantVideoController controller;
  final bool isMobile;

  const _AsanaVideoView({required this.controller, required this.isMobile});

  @override
  State<_AsanaVideoView> createState() => _AsanaVideoViewState();
}

class _AsanaVideoViewState extends State<_AsanaVideoView> {
  /// The form is always open until a first video is saved.
  bool _formOpen = false;

  ParticipantVideoController get controller => widget.controller;

  Future<bool> _submit(Future<bool> Function() save) async {
    final saved = await save();
    if (saved && mounted) setState(() => _formOpen = false);
    return saved;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final saved = controller.savedVideos;
      final closed = controller.isSubmissionPeriodOver;
      final limitReached = controller.videoUploadLimitReached;
      final canSubmit = !closed && !limitReached;
      final showForm = canSubmit && (saved.isEmpty || _formOpen);
      final addsToday =
          !controller.isSingleVideo &&
          controller.session.value
                  ?.entryFor(controller.today)
                  ?.hasSubmission !=
              true;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (saved.isNotEmpty)
            _Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _LatestVideo(
                    controller: controller,
                    entry: saved.first,
                    replaceLabel: canSubmit && !showForm
                        ? addsToday
                              ? 'Add today\'s video'
                              : 'Replace video'
                        : null,
                    onReplace: () => setState(() => _formOpen = true),
                  ),
                  if (closed || limitReached) ...[
                    const SizedBox(height: 16),
                    Text(
                      closed
                          ? 'Submissions are closed. This is your final video.'
                          : controller.videoUploadLimitMessage,
                      style: _supportingText,
                    ),
                  ],
                  if (saved.length > 1) ...[
                    const SizedBox(height: 24),
                    const Text('Earlier videos', style: _sectionTitle),
                    const SizedBox(height: 4),
                    for (final entry in saved.skip(1))
                      _EarlierVideoRow(controller: controller, entry: entry),
                  ],
                ],
              ),
            ),
          if (saved.isEmpty && !canSubmit)
            _Panel(
              child: Text(
                closed
                    ? 'Submissions are closed.'
                    : controller.videoUploadLimitMessage,
                style: _supportingText,
              ),
            ),
          if (showForm) ...[
            if (saved.isNotEmpty) const SizedBox(height: 16),
            _form(hasSaved: saved.isNotEmpty, addsToday: addsToday),
          ],
        ],
      );
    });
  }

  Widget _form({required bool hasSaved, required bool addsToday}) {
    final useFile = controller.useFileUpload.value;
    final busy =
        controller.isStarting.value ||
        controller.isUploading.value ||
        controller.isSavingUrl.value;
    final rule = controller.videoUploadRuleMessage;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  !hasSaved
                      ? 'Submit your asana video'
                      : addsToday
                      ? 'Add today\'s video'
                      : 'Replace your video',
                  style: _sectionTitle.copyWith(fontSize: 20),
                ),
              ),
              if (hasSaved)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() => _formOpen = false),
                  child: const Text('Cancel'),
                ),
            ],
          ),
          if (rule.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(rule, style: _supportingText),
          ],
          const SizedBox(height: 20),
          IgnorePointer(
            ignoring: busy,
            child: _ModeToggle(
              useFileUpload: useFile,
              isMobile: widget.isMobile,
              onSelectUrl: controller.showUrlOption,
              onSelectFile: controller.showFileOption,
            ),
          ),
          const SizedBox(height: 24),
          if (useFile)
            _FileForm(
              controller: controller,
              onSubmit: () => _submit(controller.submitAsanaFile),
            )
          else
            _UrlForm(
              controller: controller,
              hasSavedUrl: controller.selectedEntry?.hasUrl == true,
              onSubmit: () => _submit(controller.submitAsanaUrl),
            ),
        ],
      ),
    );
  }
}

void _playEntry(
  BuildContext context,
  ParticipantVideoController controller,
  ParticipantVideoModel entry,
) {
  if (entry.hasUrl) {
    controller.openSavedUrl(entry);
  } else {
    _previewSavedVideo(context, controller, entry);
  }
}

class _LatestVideo extends StatelessWidget {
  final ParticipantVideoController controller;
  final ParticipantVideoModel entry;
  final String? replaceLabel;
  final VoidCallback onReplace;

  const _LatestVideo({
    required this.controller,
    required this.entry,
    required this.replaceLabel,
    required this.onReplace,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final loading = controller.isLoadingSavedVideo.value;
      final action = controller.savedVideoAction.value;
      final date = entry.entryDate;
      final buttonWidth =
          MediaQuery.sizeOf(context).width < HomeLayout.mobile
          ? double.infinity
          : null;
      final playLabel = entry.hasUrl ? 'Open video link' : 'Play video';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Your video', style: _sectionTitle.copyWith(fontSize: 20)),
          const SizedBox(height: 4),
          Text(
            [
              if (date != null)
                'Submitted ${DateFormat('d MMMM yyyy').format(date)}',
              if ((entry.resolution ?? '').trim().isNotEmpty)
                entry.resolution!.trim(),
            ].join(', '),
            style: _supportingText,
          ),
          const SizedBox(height: 16),
          Semantics(
            button: true,
            label: playLabel,
            excludeSemantics: true,
            child: Material(
              color: _Palette.leafDeep,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                focusColor: Colors.white24,
                onTap: loading
                    ? null
                    : () => _playEntry(context, controller, entry),
                child: SizedBox(
                  height: 240,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: loading && action == 'preview'
                            ? SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: _Palette.leafDeep,
                                ),
                              )
                            : Icon(
                                entry.hasUrl
                                    ? Icons.open_in_new_rounded
                                    : Icons.play_arrow_rounded,
                                size: entry.hasUrl ? 26 : 38,
                                color: _Palette.leafDeep,
                              ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        playLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            entry.hasUrl
                ? entry.videoUrl!.trim()
                : controller.savedVideoFileName(entry),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, color: _Palette.text),
          ),
          if (!entry.hasUrl || replaceLabel != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (!entry.hasUrl)
                  PrimaryButton(
                    text: loading && action == 'download'
                        ? 'Preparing...'
                        : 'Download video',
                    icon: Icons.download_rounded,
                    isOutlined: true,
                    width: buttonWidth,
                    onPressed: loading
                        ? null
                        : () => controller.downloadSavedVideo(entry),
                  ),
                if (replaceLabel != null)
                  PrimaryButton(
                    text: replaceLabel!,
                    isOutlined: true,
                    width: buttonWidth,
                    onPressed: onReplace,
                  ),
              ],
            ),
          ],
        ],
      );
    });
  }
}

class _EarlierVideoRow extends StatelessWidget {
  final ParticipantVideoController controller;
  final ParticipantVideoModel entry;

  const _EarlierVideoRow({required this.controller, required this.entry});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final loading = controller.isLoadingSavedVideo.value;
      final date = entry.entryDate;
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _Palette.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (date != null)
                    Text(
                      DateFormat('d MMMM yyyy').format(date),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _Palette.text,
                      ),
                    ),
                  Text(
                    entry.hasUrl
                        ? entry.videoUrl!.trim()
                        : controller.savedVideoFileName(entry),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _supportingText.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: entry.hasUrl ? 'Open video link' : 'Play video',
              color: _Palette.leaf,
              onPressed: loading
                  ? null
                  : () => _playEntry(context, controller, entry),
              icon: Icon(
                entry.hasUrl
                    ? Icons.open_in_new_rounded
                    : Icons.play_arrow_rounded,
              ),
            ),
            if (!entry.hasUrl)
              IconButton(
                tooltip: 'Download video',
                color: _Palette.leaf,
                onPressed: loading
                    ? null
                    : () => controller.downloadSavedVideo(entry),
                icon: const Icon(Icons.download_rounded),
              ),
          ],
        ),
      );
    });
  }
}

// ── Certificates ────────────────────────────────────────────────────────────

class _CertificatesPanel extends StatelessWidget {
  final ParticipantVideoController controller;

  const _CertificatesPanel({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final winner = controller.canDownloadWinnerCertificate;
      final participation = controller.canDownloadCertificate;
      final pending = controller.certificatePendingMessage;
      final ready = winner || participation;

      final compact = MediaQuery.sizeOf(context).width < HomeLayout.mobile;
      return Container(
        padding: EdgeInsets.all(compact ? 16 : 24),
        decoration: BoxDecoration(
          color: ready ? _Palette.marigoldSoft : _Palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: ready
                ? _Palette.marigold.withValues(alpha: 0.55)
                : _Palette.line,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              winner
                  ? 'You won a prize'
                  : ready
                  ? 'Your certificate is ready'
                  : 'Certificate',
              style: _sectionTitle,
            ),
            if (winner) ...[
              const SizedBox(height: 14),
              _CertificateButton(
                label: 'Winner certificate',
                icon: Icons.emoji_events_rounded,
                loading: controller.isDownloadingWinnerCertificate.value,
                onPressed: controller.downloadWinnerCertificate,
              ),
            ],
            if (participation) ...[
              SizedBox(height: winner ? 10 : 14),
              _CertificateButton(
                label: 'E-certificate',
                icon: Icons.workspace_premium_rounded,
                loading: controller.isDownloadingCertificate.value,
                onPressed: controller.downloadECertificate,
              ),
            ] else if (pending.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(pending, style: _supportingText),
            ],
          ],
        ),
      );
    });
  }
}

class _CertificateButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool loading;
  final VoidCallback onPressed;

  const _CertificateButton({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Download $label',
      excludeSemantics: true,
      child: Material(
        color: _Palette.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          focusColor: _Palette.marigold.withValues(alpha: 0.3),
          onTap: loading ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 24, color: _Palette.marigold),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _Palette.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (loading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _Palette.marigoldText,
                    ),
                  )
                else
                  const Icon(
                    Icons.download_rounded,
                    size: 22,
                    color: _Palette.marigoldText,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Ranking ─────────────────────────────────────────────────────────────────

enum _RankingPeriod { today, week, total }

class _RankingPanel extends StatefulWidget {
  final ParticipantVideoController controller;

  /// Before login only the overall ranking is shown.
  final bool totalOnly;

  const _RankingPanel({required this.controller, this.totalOnly = false});

  @override
  State<_RankingPanel> createState() => _RankingPanelState();
}

class _RankingPanelState extends State<_RankingPanel> {
  _RankingPeriod _period = _RankingPeriod.total;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Obx(() {
      final toppers = controller.toppers.value;
      final period = widget.totalOnly ? _RankingPeriod.total : _period;
      final board = switch (period) {
        _RankingPeriod.today => toppers?.today,
        _RankingPeriod.week => toppers?.week,
        _RankingPeriod.total => toppers?.total,
      };
      final entries = board?.top10 ?? const <ParticipantVideoTopperEntry>[];
      final myNumber =
          (controller.session.value?.registrationNo ??
                  controller.loginPreview.value?.registrationNo ??
                  '')
              .trim()
              .toUpperCase();
      bool isMe(ParticipantVideoTopperEntry entry) =>
          myNumber.isNotEmpty &&
          (entry.registrationNo ?? '').trim().toUpperCase() == myNumber;
      final me = board?.me;

      return _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Top participants', style: _sectionTitle),
            if (!widget.totalOnly) ...[
              const SizedBox(height: 14),
              _periodTabs(),
            ],
            const SizedBox(height: 8),
            if (controller.isLoadingToppers.value)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (controller.toppersError.value.isNotEmpty)
              _message(controller.toppersError.value)
            else if (entries.isEmpty)
              _message(switch (period) {
                _RankingPeriod.today =>
                  'No counts yet today. Log yours to take the first place.',
                _RankingPeriod.week => 'No counts logged this week yet.',
                _RankingPeriod.total =>
                  'The ranking appears once participants log their counts.',
              })
            else ...[
              for (final entry in entries)
                _RankingRow(entry: entry, isMe: isMe(entry)),
              if (me != null && !entries.any(isMe)) ...[
                const Divider(height: 16, color: _Palette.line),
                _RankingRow(entry: me, isMe: true),
              ],
            ],
          ],
        ),
      );
    });
  }

  Widget _message(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(text, style: _supportingText),
  );

  Widget _periodTabs() {
    Widget tab(_RankingPeriod period, String label) {
      final selected = _period == period;
      return Expanded(
        child: Semantics(
          selected: selected,
          child: Material(
            color: selected ? _Palette.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _period = period),
              child: Container(
                height: 40,
                alignment: Alignment.center,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? _Palette.text : _Palette.muted,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _Palette.ground,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          tab(_RankingPeriod.today, 'Today'),
          tab(_RankingPeriod.week, 'This week'),
          tab(_RankingPeriod.total, 'Overall'),
        ],
      ),
    );
  }
}

class _RankingRow extends StatelessWidget {
  final ParticipantVideoTopperEntry entry;
  final bool isMe;

  const _RankingRow({required this.entry, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final name = (entry.participantName ?? '').trim();
    final number = (entry.registrationNo ?? '').trim();
    final first = entry.rank == 1;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: isMe ? _Palette.leafSoft : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: first ? _Palette.marigold : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${entry.rank}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _Palette.text,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${name.isNotEmpty ? name : number}${isMe ? ' (you)' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isMe ? FontWeight.w600 : FontWeight.w500,
                    color: _Palette.text,
                  ),
                ),
                if (name.isNotEmpty && number.isNotEmpty)
                  Text(
                    number,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _Palette.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            NumberFormat.decimalPattern().format(entry.score),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _Palette.text,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
