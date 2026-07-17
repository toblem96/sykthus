import 'package:flutter_test/flutter_test.dart';
import 'package:sykthus/spill/game_state.dart';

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
}
