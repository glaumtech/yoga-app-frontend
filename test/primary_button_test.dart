import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/presentation/widgets/primary_button.dart';

void main() {
  testWidgets('long icon label does not overflow a narrow button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 240,
            child: PrimaryButton(
              text: 'Download winner certificate',
              icon: Icons.emoji_events_outlined,
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Download winner certificate'), findsOneWidget);
  });
}
