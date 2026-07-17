import 'package:flutter_test/flutter_test.dart';
import 'package:sykthus/spill/beslutninger.dart';
import 'package:sykthus/spill/game_state.dart';
import 'package:sykthus/spill/meta.dart';
import 'package:sykthus/spill/simulering.dart';

void main() {
  test('disponibelt = kassa pluss nattens bok', () {
    final s = GameState();
    expect(s.disponibelt(), 250000);

    s.bok.add(const Post('Vikar «Bjørn»', -14500, gruppe: 'Vikarer'));
    expect(s.disponibelt(), 250000 - 14500);
    expect(s.penger, 250000, reason: 'boka skal ikke røre kassa før oppgjøret');

    s.bok.add(const Post('Privat pasient', 40000));
    expect(s.disponibelt(), 250000 - 14500 + 40000);
  });

  test('nyKveld tømmer boka og låser inngående balanse', () {
    final s = GameState();
    s.penger = 180000;
    s.bok.add(const Post('Gammel post', -5000));

    s.nyKveld();

    expect(s.bok, isEmpty);
    expect(s.inngaende, 180000);
    expect(s.disponibelt(), 180000);
  });

  test('ingen avbrudd rører kassa direkte — alt går på boka', () {
    meta.kjopte.clear();
    for (final id in alleAvbrudd) {
      for (var i = 0; i < 3; i++) {
        final s = GameState();
        final a = byggAvbrudd(id, s);
        // i = 0,1 er knappene; i = 2 er «lot tida renne ut».
        if (i < a.valg.length) {
          a.valg[i].gjor(s);
        } else if (i == 2) {
          a.ignorer(s);
        } else {
          continue;
        }
        expect(s.penger, 250000,
            reason: '«$id» endret kassa direkte. Bruk s.bok.add(Post(...)).');
      }
    }
  });

  test('regnskapet går opp: inngående + netto = kassa, og linjene summerer', () {
    for (var run = 0; run < 100; run++) {
      final s = GameState();
      s.natt = 1 + rnd(8);
      s.nyKveld();
      s.bok.add(const Post('Vikar «Bjørn»', -14500, gruppe: 'Vikarer'));
      final inn = s.inngaende;

      final r = simulerNatt(s);
      final data = morgenOppgjor(s, r);

      expect(s.penger, inn + data.netto,
          reason: 'kassa skal flytte seg nøyaktig så mye som oppgjøret sier');
      expect(data.inngaende, inn);
      expect(data.poster.fold<int>(0, (sum, p) => sum + p.belop), data.netto,
          reason: 'linjene rapporten viser skal summere til netto');
      expect(data.netto, data.inntekt - data.utgifter);
      expect(s.hist.last, s.penger);
      expect(s.bok, isEmpty, reason: 'boka skal tømmes, ellers teller '
          'disponibelt() nattens poster to ganger på rapportskjermen');
    }
  });

  test(
      'tilsyn-slutten gjør opp boka: samme morgenOppgjor-kall som rapportslutten '
      'bruker, ikke en snarvei som hopper over oppgjøret', () {
    // Regresjonstest for natt_screen.dart _tilRapport(): før fiksen returnerte
    // funksjonen til SluttScreen(type: 'tilsyn') FØR morgenOppgjor ble kalt,
    // så boka ble aldri felt inn i kassa og sluttskjermen løy om kassa.
    // tilsyn-tilstanden lever i _NattScreenState (satt av Flame-simuleringen)
    // og er upraktisk å nå fra en enhetstest, så testen sjekker i stedet
    // direkte den egenskapen fiksen hviler på: at morgenOppgjor — den eneste
    // oppgjørsfunksjonen _tilRapport nå kaller uansett hvilken slutt natta
    // får — flytter kassa med nøyaktig netto og tømmer boka.
    final s = GameState();
    s.bok.add(const Post('Fast nattevakt ansatt', -400000));
    s.bok.add(const Post('Vikar «Bjørn»', -14500, gruppe: 'Vikarer'));
    final forPenger = s.penger;

    final res = NattResultat(
      antall: 20,
      behandlet: 0,
      ubehandlet: 20,
      nyeAlvorlige: 10,
      nyeMindre: 0,
      ekstraKost: 0,
      ev: const [],
    );
    final data = morgenOppgjor(s, res);

    expect(s.penger, forPenger + data.netto,
        reason: 'kassa skal flytte seg med nøyaktig netto — også på natta som '
            'ender med tilsyn. Kalles morgenOppgjor aldri (den gamle bugen), '
            'står s.penger stille og kassa på sluttskjermen lyver.');
    expect(s.bok, isEmpty,
        reason: 'boka skal tømmes av oppgjøret uansett hvilken sluttskjerm '
            'som følger etterpå.');
  });

  test(
      'braDelta leser forelopigNetto, ikke netto etter prosjektgruppas sluttfaktura',
      () {
    // Prosjektgruppa er inne på sin tredje rolige natt: én natt uten
    // alvorlige avvik til (nyeAlvorlige: 0 under) trigger sluttfakturaen.
    final s = GameState()
      ..taskforcer = 1
      ..rolige = 2;

    // Bygges direkte — ikke via simulerNatt() — så natta er deterministisk:
    // alle 20 behandlet, ingen avvik, ingen ekstrakostnad.
    final r = NattResultat(
      antall: 20,
      behandlet: 20,
      ubehandlet: 0,
      nyeAlvorlige: 0,
      nyeMindre: 0,
      ekstraKost: 0,
      ev: const [],
    );

    final data = morgenOppgjor(s, r);

    // Regnestykket denne testen hviler på: refusjon 20×4200 − lønn 6×6000 −
    // prosjektgruppe 25 000 gir et forløpig overskudd på +23 000. Rolige når
    // dermed 3, sluttfakturaen (25 000 × 3 = 75 000) trekkes fra ETTER at
    // forelopigNetto er låst, og gjør sluttresultatet til −52 000.
    expect(data.netto, -52000,
        reason: 'sluttfakturaen skal gjøre nattens endelige netto negativ, '
            'mens forelopigNetto (før fakturaen) er positiv — det er nettopp '
            'dette avviket testen skal fange opp');

    // #1: «det går bra»-måleren skal aldri se sluttfakturaen. Den leser
    // forelopigNetto (+23 000 → +4), ikke netto (−52 000, som ville gitt
    // −5). 8 (alle behandlet) + 6 (ingen alvorlige) + 0 (ingen mindre) + 4 =
    // 18. Leser koden i stedet netto, blir det 8 + 6 + 0 − 5 = 9 — feil, men
    // stille: hele poenget med fella er at spilleren ikke skal kunne se
    // sluttfakturaen komme.
    expect(s.garBra, 18,
        reason: 'braDelta skal regnes av forelopigNetto (positiv, gir +4), '
            'ikke det endelige netto (negativt etter sluttfaktura, ville gitt '
            '−5). 18 er riktig; 9 betyr at måleren feilaktig ser fakturaen.');
  });
}
