import 'package:flutter_test/flutter_test.dart';
import 'package:sykthus/spill/game_state.dart';
import 'package:sykthus/spill/simulering.dart';

void main() {
  test('startverdier som i prototypen', () {
    final s = GameState();
    expect(s.penger, 250000);
    expect(s.refusjon, 4200);
    expect(s.taskforceKost, 25000);
    expect(s.ansatte.length, 6);
    expect(s.kapasitet(), 24); // 6 friske pleiere à 4
    expect(s.forventetPasienter(), 22); // 12 + 1*2 + bølge[1] = 8
  });

  test('kapasitet per gruppe: 4/3 pleier, 8 amf, 3 vikar, 1 gata', () {
    final s = GameState();
    s.ansatte[0].amf = true;
    s.ansatte[1].status = 'sliten';
    s.ansatte[2].status = 'sykemeldt';
    s.vikarer = 2;
    s.gatefolk = 3;
    // 3 friske à 4 + 1 sliten à 3 + 1 amf à 8 + 2*3 + 3*1
    expect(s.kapasitet(), 12 + 3 + 8 + 6 + 3);
  });

  test('nattkostnader: børsprisene er låst, resten regnes ut', () {
    final s = GameState();
    // Vikar og gata prises på Vaktbørsen og låses der — nattregninga bruker
    // det vi faktisk ringte inn til, ikke en satsberegning.
    s.vikarer = 1;
    s.vikarKost = 18000;
    s.gatefolk = 2;
    s.gataKost = 4000;
    s.taskforcer = 1;
    s.adminKost = 1500; // ett signert skjema
    s.kaffe = true;
    s.ansatte[0].amf = true;
    final k = s.nattKostnader();
    expect(k.lonn, 36000); // 6 på vakt à 6000
    expect(k.amf, 1500);
    expect(k.vikar, 18000);
    expect(k.gate, 4000);
    expect(k.taskforce, 25000);
    expect(k.kaffe, 1200);
    expect(k.admin, 1500);
    expect(k.sum, 36000 + 1500 + 18000 + 4000 + 25000 + 1200 + 1500);
  });

  test('klokka starter 23:00 og går til 07:00', () {
    expect(kl(0), '23:00');
    expect(kl(60), '00:00');
    expect(kl(480), '07:00');
  });

  test('kr-formatering med tusenskille og ekte minustegn', () {
    expect(kr(250000), '250\u00A0000 kr');
    expect(kr(-5000), '\u22125\u00A0000 kr');
    expect(kr(0), '0 kr');
  });

  test('simulerNatt: invarianter over mange kjøringer', () {
    for (var run = 0; run < 200; run++) {
      final s = GameState();
      s.natt = 1 + rnd(8);
      s.vikarer = rnd(3);
      s.gatefolk = rnd(3);
      if (rnd(2) == 1) s.ansatte[0].amf = true;
      final r = simulerNatt(s);

      expect(r.antall, greaterThanOrEqualTo(4));
      expect(r.behandlet, lessThanOrEqualTo(r.antall));
      expect(r.behandlet, lessThanOrEqualTo(s.kapasitet()));
      expect(r.ubehandlet, r.antall - r.behandlet);
      // hendelsene er sortert på tid
      for (var i = 1; i < r.ev.length; i++) {
        expect(r.ev[i].min, greaterThanOrEqualTo(r.ev[i - 1].min));
      }
      // alle senger får en venter-hendelse
      final venteSenger =
          r.ev.where((e) => e.seng != null && e.st == 'venter').map((e) => e.seng).toSet();
      expect(venteSenger.length, r.antall);
    }
  });

  test('morgenOppgjor: penger og poeng oppdateres riktig', () {
    for (var run = 0; run < 100; run++) {
      final s = GameState();
      final r = simulerNatt(s);
      final for0 = s.penger;
      final poeng0 = s.poeng;
      final data = morgenOppgjor(s, r);
      expect(s.penger, for0 + data.netto);
      expect(data.netto, data.inntekt - data.utgifter - data.rente);
      expect(s.poeng, poeng0 + data.dPoeng);
      expect(data.dPoeng, r.behandlet - r.nyeMindre * 2 - r.nyeAlvorlige * 10);
      expect(s.hist.last, s.penger);
      if (!data.konkurs) {
        // kutt er kroner av refusjonen: 0 de nettene staten lar deg være,
        // ellers 200–600 (vanlig kutt) eller 300–800 (straff for å skryte).
        expect(data.kutt, anyOf(0, inInclusiveRange(200, 800)));
        expect(s.avis, isNotNull);
      }
      // kaffe nullstilles alltid
      expect(s.kaffe, false);
    }
  });
}
