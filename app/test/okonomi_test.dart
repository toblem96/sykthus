import 'package:flutter_test/flutter_test.dart';
import 'package:sykthus/spill/beslutninger.dart';
import 'package:sykthus/spill/game_state.dart';
import 'package:sykthus/spill/meta.dart';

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
}
