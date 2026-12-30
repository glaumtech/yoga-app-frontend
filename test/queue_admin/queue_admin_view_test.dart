import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/data/models/queue_admin_models.dart';
import 'package:yoga_champ/presentation/controllers/queue_admin_controller.dart';
import 'package:yoga_champ/presentation/screens/queue_admin/queue_admin_view.dart';

import 'fake_queue_admin_api.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    FakeQueueAdminApi api, {
    Size size = const Size(1280, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QueueAdminView(
            createController: () => QueueAdminController(api),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String field, String option) async {
    await tester.tap(find.byKey(ValueKey(field)));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(option).last);
    await tester.pumpAndSettle();
  }

  /// One competition and one category: both are selected automatically.
  FakeQueueAdminApi single() => FakeQueueAdminApi(
    competitionList: const [openCompetition],
    categoryList: const [common],
  );

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('competition then category selection loads the queue', (
    tester,
  ) async {
    final api = FakeQueueAdminApi();
    await pump(tester, api);
    expect(find.text('Select a competition to see its queue.'), findsOneWidget);

    await choose(tester, 'queue-competition', 'City Open');
    expect(api.calls, ['categories:1']);
    expect(
      find.text('Select a category to see its participants.'),
      findsOneWidget,
    );

    await choose(tester, 'queue-category', 'COMMON');
    expect(find.text('Anu'), findsOneWidget);
    expect(find.text('REG-100'), findsOneWidget);
    String stat(String name) =>
        tester.widget<Text>(find.byKey(ValueKey('stat-$name'))).data!;
    expect(stat('Total registered'), '14');
    expect(stat('Eligible'), '13');
    expect(stat('Waiting'), '6');
    expect(stat('Assigned'), '4');
    expect(stat('In progress'), '1');
    expect(stat('Completed'), '2');

    await choose(tester, 'queue-competition', 'State Finals');
    expect(api.calls.last, 'categories:2');
    expect(find.text('Anu'), findsNothing);
  });

  testWidgets('modes are shown only when a category is offered in both', (
    tester,
  ) async {
    await pump(
      tester,
      FakeQueueAdminApi(
        competitionList: const [openCompetition],
        categoryList: const [
          common,
          QueueCategory(id: 10, name: 'COMMON', mode: 'ONLINE'),
          special,
        ],
      ),
    );
    await tester.tap(find.byKey(const ValueKey('queue-category')));
    await tester.pumpAndSettle();
    expect(find.text('COMMON (Offline)'), findsOneWidget);
    expect(find.text('COMMON (Online)'), findsOneWidget);
    expect(find.text('SPECIAL'), findsOneWidget);
    await tester.tap(find.text('COMMON (Online)'));
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsOneWidget);
  });

  testWidgets('actions follow what the server allows', (tester) async {
    await pump(tester, single());
    expect(find.text('Assign'), findsOneWidget);
    expect(find.text('Reassign'), findsOneWidget);
    expect(find.byKey(const ValueKey('assign-102')), findsNothing);
    expect(find.byKey(const ValueKey('reassign-102')), findsNothing);
    expect(find.byIcon(Icons.history), findsNWidgets(3));
  });

  testWidgets('search, filters, sorting and paging are sent to the server', (
    tester,
  ) async {
    final api = single()..totalPages = 3;
    await pump(tester, api);

    await tester.enterText(find.byKey(const ValueKey('queue-search')), 'an');
    await tester.enterText(find.byKey(const ValueKey('queue-search')), 'anu');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(api.queries.map((q) => q.search), ['', 'anu']);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(api.queries.last.page, 1);

    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(api.queries.last.sortBy, 'participantName');
    expect(api.queries.last.page, 0);
    await tester.tap(find.text('Name'));
    await tester.pumpAndSettle();
    expect(api.queries.last.ascending, isFalse);

    await choose(tester, 'queue-jury-null-2', 'Jury Eight');
    expect(api.queries.last.juryId, 8);
    expect(api.queries.last.search, 'anu');

    await choose(tester, 'queue-status-null-5', 'Completed');
    expect(api.queries.last.status, QueueStatus.completed);
    expect(find.text('No participants match these filters.'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(api.queries.last.hasFilters, isFalse);
    expect(find.text('Anu'), findsOneWidget);
  });

  testWidgets('group and stage filters combine with the others', (
    tester,
  ) async {
    final api = single()..totalPages = 3;
    await pump(tester, api);
    await choose(tester, 'queue-status-null-5', 'Waiting');
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    await choose(tester, 'queue-group-null-2', 'Group B');
    await choose(tester, 'queue-stage-null-2', 'Stage 1');
    expect(api.queries.last.toParameters(), {
      'status': 'WAITING',
      'groupId': '22',
      'stageId': '31',
      'page': '0',
      'limit': '20',
      'sortBy': 'queueNumber',
      'sortOrder': 'ASC',
    });
    expect(find.text('Group B'), findsOneWidget);
    expect(find.text('Stage 1'), findsOneWidget);

    // Back to "All" removes only that filter.
    await choose(tester, 'queue-group-22-2', 'All');
    expect(api.queries.last.groupId, isNull);
    expect(api.queries.last.stageId, 31);
    expect(api.queries.last.status, QueueStatus.waiting);
  });

  testWidgets('filters fit every width', (tester) async {
    for (final width in [360.0, 620.0, 800.0, 960.0, 1366.0]) {
      final api = single()
        ..groups = const [
          QueueFilterOption(id: 21, name: 'A group with quite a long name'),
        ];
      await pump(tester, api, size: Size(width, 900));
      await choose(tester, 'queue-group-null-1', 'A group with');
      expect(tester.takeException(), isNull, reason: 'width $width');
      expect(api.queries.last.groupId, 21);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('assigning needs a jury and a confirmation', (tester) async {
    final api = single();
    await pump(tester, api);
    await tapKey(tester, 'assign-100');
    expect(find.text('Anu (REG-100)'), findsOneWidget);
    expect(find.text('Scoring now'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm assignment'), findsNothing);

    await tapKey(tester, 'jury-8');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm assignment'), findsOneWidget);
    expect(find.text('Jury Eight'), findsOneWidget);
    expect(find.textContaining('first assignment'), findsNothing);
    expect(api.calls.where((c) => c.startsWith('assign')), isEmpty);

    final loads = api.queries.length;
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('assign:100:1:10:8'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Anu assigned to Jury Eight'), findsOneWidget);
    expect(api.queries.length, loads + 1);
  });

  group('category that needs three juries', () {
    const three = QueueParticipant(
      registrationId: 100,
      name: 'Anu',
      status: QueueStatus.waiting,
      juriesRequired: 3,
      juriesToAssign: 3,
    );
    const partly = QueueParticipant(
      registrationId: 100,
      name: 'Anu',
      status: QueueStatus.inProgress,
      juriesRequired: 3,
      juriesToAssign: 1,
      assignments: [
        QueueOpenAssignment(
          id: 1,
          juryId: 7,
          juryName: 'Jury Seven',
          status: QueueStatus.inProgress,
        ),
        QueueOpenAssignment(
          id: 2,
          juryId: 8,
          juryName: 'Jury Eight',
          canReassign: true,
        ),
      ],
    );
    const juryTen = QueueJury(id: 10, name: 'Jury Ten');
    FakeQueueAdminApi api(QueueParticipant participant) => single()
      ..participantList = [participant]
      ..juryList = const [jurySeven, juryEight, juryNine, juryTen];

    testWidgets('all of them are assigned in one step', (tester) async {
      final server = api(three);
      await pump(tester, server);
      await tapKey(tester, 'assign-100');
      expect(find.text('0 of 3 selected'), findsOneWidget);
      await tapKey(tester, 'jury-7');
      await tapKey(tester, 'jury-8');
      await tapKey(tester, 'jury-9');
      expect(find.text('3 of 3 selected'), findsOneWidget);

      // The limit is reached: a fourth is ignored until one is unticked.
      await tapKey(tester, 'jury-10');
      expect(find.text('3 of 3 selected'), findsOneWidget);
      await tapKey(tester, 'jury-8');
      await tapKey(tester, 'jury-10');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Juries (3)'), findsOneWidget);
      expect(find.text('Jury Seven, Jury Nine, Jury Ten'), findsOneWidget);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(server.calls, contains('assign:100:1:10:7,9,10'));
      expect(
        find.text('Anu assigned to Jury Seven, Jury Nine, Jury Ten'),
        findsOneWidget,
      );
    });

    testWidgets('fewer can be assigned now', (tester) async {
      final server = api(three);
      await pump(tester, server);
      await tapKey(tester, 'assign-100');
      await tapKey(tester, 'jury-9');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(server.calls, contains('assign:100:1:10:9'));
    });

    testWidgets('the missing jury can be added later', (tester) async {
      final server = api(partly);
      await pump(tester, server);
      expect(find.text('Jury Seven (scoring)'), findsOneWidget);
      expect(find.text('Assign'), findsOneWidget);
      await tapKey(tester, 'assign-100');
      expect(find.text('Jury Seven, Jury Eight'), findsOneWidget);
      expect(find.byKey(const ValueKey('jury-7')), findsNothing);
      expect(find.byKey(const ValueKey('jury-selection-count')), findsNothing);
      // Only one place left: picking another replaces the choice.
      await tapKey(tester, 'jury-9');
      await tapKey(tester, 'jury-10');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(server.calls, contains('assign:100:1:10:10'));
    });

    testWidgets('the jury to replace is chosen from a menu', (tester) async {
      const both = QueueParticipant(
        registrationId: 100,
        name: 'Anu',
        status: QueueStatus.assigned,
        juriesRequired: 2,
        assignments: [
          QueueOpenAssignment(
            id: 1,
            juryId: 7,
            juryName: 'Jury Seven',
            canReassign: true,
          ),
          QueueOpenAssignment(
            id: 2,
            juryId: 8,
            juryName: 'Jury Eight',
            canReassign: true,
          ),
        ],
      );
      final server = api(both);
      await pump(tester, server);
      expect(find.text('Assign'), findsNothing);
      await tapKey(tester, 'reassign-100');
      await tester.tap(find.text('Replace Jury Eight'));
      await tester.pumpAndSettle();
      await tapKey(tester, 'jury-9');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(server.calls, contains('reassign:2:9:null'));
    });

    testWidgets('fits a phone', (tester) async {
      await pump(tester, api(partly), size: const Size(360, 740));
      expect(tester.takeException(), isNull);
      await tapKey(tester, 'assign-100');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('repeated clicks send one request and nothing changes early', (
    tester,
  ) async {
    final api = single()..saveGate = Completer<void>();
    await pump(tester, api);
    await tapKey(tester, 'assign-100');
    await tapKey(tester, 'jury-8');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final confirm = find.text('Confirm');
    final position = tester.getCenter(confirm);
    await tester.tapAt(position);
    await tester.tapAt(position);
    await tester.pump();
    await tester.tapAt(position);
    await tester.pump();
    expect(api.calls.where((c) => c.startsWith('assign')).length, 1);
    expect(find.text('Confirm assignment'), findsOneWidget);
    expect(find.textContaining('assigned to Jury Eight'), findsNothing);

    api.saveGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a refused assignment shows why and reloads the queue', (
    tester,
  ) async {
    final api = single()
      ..saveFailure = failed('Anu is already assigned to Jury Seven');
    await pump(tester, api);
    await tapKey(tester, 'assign-100');
    await tapKey(tester, 'jury-8');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    final loads = api.queries.length;
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Anu is already assigned to Jury Seven'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(api.queries.length, loads + 1);
  });

  testWidgets('first assignment of a category warns about the jury queues', (
    tester,
  ) async {
    await pump(tester, single()..queueActive = false);
    await tapKey(tester, 'assign-100');
    await tapKey(tester, 'jury-8');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('This is the first assignment in COMMON'),
      findsOneWidget,
    );
  });

  testWidgets('reassigning shows the current jury and offers only others', (
    tester,
  ) async {
    final api = single();
    await pump(tester, api);
    await tapKey(tester, 'reassign-101');
    expect(find.text('Current jury'), findsOneWidget);
    expect(find.byKey(const ValueKey('jury-7')), findsNothing);

    await tapKey(tester, 'jury-8');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm reassignment'), findsOneWidget);
    expect(find.text('Jury Seven'), findsWidgets);
    await tester.enterText(
      find.byKey(const ValueKey('reassign-reason')),
      ' Jury Seven left ',
    );
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('reassign:500:8:Jury Seven left'));
    expect(find.text('Bala reassigned to Jury Eight'), findsOneWidget);
  });

  testWidgets('explains when no jury is eligible', (tester) async {
    await pump(tester, single()..juryList = const []);
    await tapKey(tester, 'assign-100');
    expect(
      find.textContaining('No jury can score this participant'),
      findsOneWidget,
    );
  });

  testWidgets('history lists every assignment', (tester) async {
    final api = single()
      ..assignments = [
        QueueAssignment(
          id: 2,
          juryName: 'Jury Eight',
          previousJuryName: 'Jury Seven',
          status: QueueStatus.assigned,
          assignedByName: 'Queue Desk',
          assignedAt: DateTime(2026, 1, 5, 10, 30),
          reason: 'Lunch break',
        ),
        const QueueAssignment(
          id: 1,
          juryName: 'Jury Seven',
          status: QueueStatus.reassigned,
        ),
      ];
    await pump(tester, api);
    await tapKey(tester, 'history-101');
    expect(api.calls.last, 'history:101');
    expect(find.text('Moved from Jury Seven'), findsOneWidget);
    expect(
      find.text('Assigned 5 Jan 2026, 10:30 AM by Queue Desk'),
      findsOneWidget,
    );
    expect(find.text('Reason: Lunch break'), findsOneWidget);
    expect(find.text('Reassigned'), findsOneWidget);
  });

  testWidgets('empty states', (tester) async {
    await pump(tester, FakeQueueAdminApi(competitionList: const []));
    expect(find.text('No competitions are available to you.'), findsOneWidget);
  });

  testWidgets('empty category', (tester) async {
    await pump(tester, single()..participantList = const []);
    expect(
      find.text('No participants are registered in this category yet.'),
      findsOneWidget,
    );
  });

  testWidgets('denied access shows the server message and can be retried', (
    tester,
  ) async {
    const message =
        'You do not have permission to manage the participant queue';
    final api = single()..competitionsFailure = failed(message, 403);
    await pump(tester, api);
    expect(find.text(message), findsOneWidget);
    expect(find.text('Anu'), findsNothing);

    api.competitionsFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Anu'), findsOneWidget);
  });

  testWidgets('a failed queue load shows an error instead of stale rows', (
    tester,
  ) async {
    final api = single();
    await pump(tester, api);
    api.participantsFailure = failed('Server unavailable', 500);
    await tapKey(tester, 'queue-refresh');
    expect(find.text('Server unavailable'), findsOneWidget);
    expect(find.text('Anu'), findsNothing);
  });

  for (final size in const [
    Size(360, 740),
    Size(700, 1000),
    Size(1024, 768),
    Size(1600, 900),
  ]) {
    testWidgets('fits ${size.width.toInt()} px including the dialog', (
      tester,
    ) async {
      await pump(tester, single(), size: size);
      expect(find.text('Anu'), findsOneWidget);
      expect(find.byType(Table), size.width < 760 ? findsNothing : findsOne);
      await tester.ensureVisible(find.byKey(const ValueKey('assign-100')));
      await tapKey(tester, 'assign-100');
      expect(find.text('Assign to jury'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
