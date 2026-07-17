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
}
