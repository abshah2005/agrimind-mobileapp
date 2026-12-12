import 'package:agrimind/features/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/test_app.dart';

Future<FakeAssistantRepository> openAssistant(WidgetTester tester, {FakeAssistantRepository? repo}) async {
  final assistant = repo ?? FakeAssistantRepository();
  await pumpApp(
    tester,
    session: const Authenticated(demoFarmer),
    assistantRepository: assistant,
    now: DateTime.utc(2026, 12, 11, 12),
  );
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('More')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Assistant'));
  await tester.pumpAndSettle();
  return assistant;
}

void main() {
  testWidgets('opens full screen with a welcome and starter questions', (tester) async {
    await openAssistant(tester);
    expect(find.text('Assalam o alaikum!'), findsOneWidget);
    expect(find.text('Aaj paani dun ya nahi?'), findsOneWidget);
    expect(find.text('About Raiwind Road Cabbage'), findsOneWidget);
    expect(find.text('The pump only starts after you confirm.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('a starter question streams a reply with its footnote and proposal', (tester) async {
    final repo = await openAssistant(tester);
    await tester.tap(find.text('Aaj paani dun ya nahi?'));
    await tester.pumpAndSettle();

    expect(repo.asked, ['Aaj paani dun ya nahi?']);
    expect(find.text('Haan, aaj 40 mm paani dein.', findRichText: true), findsOneWidget);
    expect(find.text('Based on: irrigation advice. AI (gemini).'), findsOneWidget);
    expect(find.text('Start pump?'), findsOneWidget);
    expect(find.text('Expires 17:30'), findsOneWidget);
    // The question shows as the chat title and as the farmer's bubble.
    expect(find.text('Aaj paani dun ya nahi?', findRichText: true), findsNWidgets(2));
    expect(find.text('Assalam o alaikum!'), findsNothing);
  });

  testWidgets('confirming the proposal starts the pump; feedback is sent', (tester) async {
    final repo = await openAssistant(tester);
    await tester.enterText(find.byType(TextField), 'Pani chala do');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Helpful'));
    await tester.pumpAndSettle();
    expect(repo.feedbacks, [(42, 1)]);

    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    expect(repo.confirmed, ['a1']);
    expect(find.text('Pump started (404,686 L planned)'), findsOneWidget);
    expect(find.text('Confirm'), findsNothing);
  });

  testWidgets('a failed reply can be retried', (tester) async {
    final repo = await openAssistant(tester, repo: FakeAssistantRepository(failWith: 'Daily limit reached.'));
    await tester.tap(find.text('Gobi kab bechun?'));
    await tester.pumpAndSettle();
    expect(find.text('Jawab nahi mil saka: Daily limit reached.', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repo.asked, ['Gobi kab bechun?', 'Gobi kab bechun?']);
  });

  testWidgets('an earlier conversation opens from the history sheet', (tester) async {
    await openAssistant(tester);
    await tester.tap(find.byTooltip('Conversations'));
    await tester.pumpAndSettle();
    expect(find.text('New conversation'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Gobi kab bechun?'));
    await tester.pumpAndSettle();
    expect(find.text('Abhi bechein, agle hafte rate kam ho sakta hai.', findRichText: true), findsOneWidget);
    expect(find.text('Gobi kab bechun?'), findsWidgets);
  });
}
