import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:infiltres/game/engine.dart';
import 'package:infiltres/main.dart';
import 'package:infiltres/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Storage> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final storage = await Storage.open();
    await tester.pumpWidget(InfiltresApp(storage: storage));
    await tester.pumpAndSettle();
    return storage;
  }

  Future<void> tapText(
    WidgetTester tester,
    String label, {
    bool settle = true,
  }) async {
    final finder = find.textContaining(label);
    await tester.ensureVisible(finder.first);
    await tester.tap(finder.first);
    // The role screen hides itself after a few seconds, so don't wait for it to settle.
    settle
        ? await tester.pumpAndSettle()
        : await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('starts a game, deals roles and saves it', (tester) async {
    final storage = await pumpApp(tester);
    expect(find.text('INFILTRÉS'), findsOneWidget);

    await tapText(tester, 'REJOINDRE LE RÉSEAU');
    expect(find.text('3 RÉSISTANTS'), findsOneWidget);
    await tapText(tester, 'DISTRIBUER LES RÔLES');

    for (var i = 1; i <= 5; i++) {
      expect(find.text('JOUEUR $i'), findsOneWidget);
      await tapText(tester, 'JE SUIS JOUEUR $i', settle: false);
      expect(
        find.textContaining(RegExp(r'^(RÉSISTANT|INFILTRÉ)$')),
        findsOneWidget,
      );
      await tapText(tester, 'CACHER ET PASSER', settle: false);
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(find.textContaining('Meneur'), findsOneWidget);
    expect(storage.loadGame()?.phase, isA<TeamPhase>());
  });

  testWidgets('resumes a saved game from the home screen', (tester) async {
    final game = GameState.create(['A', 'B', 'C', 'D', 'E']);
    SharedPreferences.setMockInitialValues({});
    final storage = await Storage.open();
    await storage.saveGame(game);
    await pumpApp(tester);
    await tapText(tester, 'REPRENDRE');
    expect(find.text('A'), findsOneWidget);
    expect(find.text('JE SUIS A'), findsOneWidget);
  });
}
