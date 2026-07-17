import 'package:flutter_test/flutter_test.dart';
import 'package:sykthus/spill/game_state.dart';
import 'package:sykthus/spill/meta.dart';

void main() {
  setUp(() => meta.kjopte.clear());

  test('grønt + rødt er alltid hele kapasiteten', () {
    final s = GameState();
    s.ansatte[0].amf = true;
    s.ansatte[1].status = 'sliten';
    s.ansatte[2].status = 'sliten';
    s.ansatte[2].amf = true;
    s.vikarer = 2;
    s.gatefolk = 3;
    s.studenter = 2;
    s.kapTrekk = 4;

    expect(s.gronnKap() + s.rodKap(), s.kapasitet());
  });

  test('grønt er egne folk, rødt er alt du har skaffet deg', () {
    final s = GameState();
    // 6 friske pleiere à 4 = 24, ingenting leid.
    expect(s.gronnKap(), 24);
    expect(s.rodKap(), 0);
    expect(s.kapasitet(), 24);

    // ⚡ deler pleieren: 4 grønne (det hun uansett yter) + 4 røde (det du
    // presser ut mot 35 % sykemeldingsrisiko).
    s.ansatte[0].amf = true;
    expect(s.gronnKap(), 24);
    expect(s.rodKap(), 4);
    expect(s.kapasitet(), 28, reason: 'en ⚡-pleier gir 8 totalt, som før');

    // En sliten ⚡-pleier gir 3 grønne + 5 røde — fortsatt 8.
    s.ansatte[1].status = 'sliten';
    s.ansatte[1].amf = true;
    expect(s.gronnKap(), 23);
    expect(s.rodKap(), 9);
    expect(s.kapasitet(), 32);

    // Innleide er rene røde.
    s.vikarer = 2;
    s.gatefolk = 1;
    s.studenter = 2;
    expect(s.rodKap(), 9 + 6 + 1 + 4);
  });

  test('kapTrekk spiser av det grønne og aldri under null', () {
    final s = GameState();
    s.kapTrekk = 4;
    expect(s.gronnKap(), 20);
    s.kapTrekk = 999;
    expect(s.gronnKap(), 0);
  });
}
