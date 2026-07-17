// Grunnleggende røyktest: appen bygger og viser forsiden.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sykthus/skjermer/intro_screen.dart';
import 'package:sykthus/skjermer/plan_screen.dart';
import 'package:sykthus/spill/game_state.dart';
import 'package:sykthus/spill/meta.dart';
import 'package:sykthus/theme.dart';

/// Spoler børsklokka i 250 ms-tikk til [til] finner noe, eller vi gir opp.
Future<bool> _spolTil(WidgetTester tester, Finder til, {int maksTikk = 80}) async {
  for (var i = 0; i < maksTikk; i++) {
    if (til.evaluate().isNotEmpty) return true;
    await tester.pump(const Duration(milliseconds: 250));
  }
  return til.evaluate().isNotEmpty;
}

/// Rigger børsen uten Turid-brifen, som ellers pauser klokka første natt.
Future<GameState> _apneBorsen(WidgetTester tester) async {
  meta.kjopte.clear();
  meta.harSettIntro = true;
  final s = GameState();
  await tester.pumpWidget(
    MaterialApp(theme: sykthusTema(), home: PlanScreen(s: s)),
  );
  return s;
}

void main() {
  testWidgets('Forsiden viser SYKTHUS-tittelen', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: sykthusTema(), home: const IntroScreen()),
    );
    // Tittelen tegnes med RichText for å få tofarget «SYK»+«THUS», og
    // textContaining hopper over RichText med mindre du sier ifra.
    expect(find.textContaining('SYK', findRichText: true), findsWidgets);
  });

  testWidgets('avbrudd: å signere kjører katalogens effekt', (tester) async {
    final s = await _apneBorsen(tester);

    // Første avbrudd er alltid skjemaet — det reises på 4,5 spillminutt,
    // ett minutt før tilbudene får slippe til.
    expect(await _spolTil(tester, find.text('Signér')), isTrue,
        reason: 'skjemaet poppet aldri opp');
    expect(find.text('SKJEMA MÅ SIGNERES'), findsOneWidget);

    await tester.tap(find.text('Signér'));
    await tester.pump();

    expect(s.antSkjema, 1);
    expect(s.disponibelt(), lessThan(250000));
    expect(s.moral, 70 - 2);
    expect(find.text('Signér'), findsNothing, reason: 'vinduet lukket seg ikke');

    await tester.pumpWidget(const SizedBox()); // stopp børsklokka
  });

  testWidgets('avbrudd: å la de 2 sekundene renne ut koster dobbelt', (tester) async {
    final s = await _apneBorsen(tester);
    expect(await _spolTil(tester, find.text('Signér')), isTrue);

    // Gjør ingenting. 2 sekunder = 8 tikk.
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }

    expect(find.text('Signér'), findsNothing, reason: 'vinduet ble aldri borte');
    expect(s.antSkjema, 1);
    expect(s.moral, 70 - 4, reason: 'for sent skal koste dobbelt moral');
    // Gebyret er dobbelt: laveste grunngebyr er 500, så for sent er ≥ 1 000.
    expect(s.disponibelt(), lessThanOrEqualTo(250000 - 1000));

    await tester.pumpWidget(const SizedBox());
  });
}
