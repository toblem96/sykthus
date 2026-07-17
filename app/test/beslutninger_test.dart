import 'package:flutter_test/flutter_test.dart';
import 'package:sykthus/spill/beslutninger.dart';
import 'package:sykthus/spill/game_state.dart';
import 'package:sykthus/spill/meta.dart';
import 'package:sykthus/spill/simulering.dart';

/// Fersk stat uten kjøpte oppgraderinger — [meta] er en global, så den må
/// nullstilles for at kaffe-avbruddet skal være aktuelt.
GameState _rigg() {
  meta.kjopte.clear();
  return GameState();
}

/// Det avbruddene har lov til å røre. Endres ingen av disse, var utfallet
/// gratis — og da er regelen brutt. Lista må dekke hver akse et avbrudd kan
/// treffe: penger, moral, «det går bra»-måleren, pasienter, kapasitet, fravær,
/// uleverte skjema og nabosykehusets påslag. Er den for smal, ser et avbrudd
/// som bare løfter måleren ut som gratis — og måleren er hele fella.
List<int> _avtrykk(GameState s) => [
      s.disponibelt(),
      s.moral,
      s.garBra,
      s.ekstraPasienter,
      s.kapasitet(),
      s.kapTrekk,
      s.studenter,
      s.uleverteSkjema,
      (s.vikarPaaslag * 100).round(),
      s.ansatte.where((a) => a.borteIgjen > 0).length,
      s.ansatte.where((a) => a.status == 'sliten').length,
    ];

/// Står for «spilleren gjorde ingenting og lot de to sekundene gå».
const _timeout = '(lot tida renne ut)';

void main() {
  test('ingen gratis utvei: hvert eneste utfall koster penger, moral eller gebyr', () {
    for (final id in alleAvbrudd) {
      // Alle måtene spilleren kan møte avbruddet på: hver knapp, pluss det å
      // la de to sekundene renne ut.
      final utfall = <String>[
        for (final v in byggAvbrudd(id, _rigg()).valg) v.tekst,
        _timeout,
      ];

      for (final navn in utfall) {
        final s = _rigg();
        // Bygg på nytt per utfall: skjemagebyret trekkes ved bygging.
        final a = byggAvbrudd(id, s);
        final gjor = navn == _timeout
            ? a.ignorer
            : a.valg.firstWhere((v) => v.tekst == navn).gjor;

        final for0 = _avtrykk(s);
        final e = gjor(s);

        expect(_avtrykk(s), isNot(equals(for0)),
            reason: '«$id» → «$navn» endret verken penger, moral eller gebyr. '
                'Alt som popper opp skal ha en pris.');
        expect(e.melding, isNotEmpty,
            reason: '«$id» → «$navn» sa ikke fra hva det kostet.');
      }
    }
  });

  test('å nøle koster mer enn å svare nei', () {
    // Kaffe og kurs: avslag tar moral, timeout tar dobbelt.
    for (final id in ['kaffe', 'kurs']) {
      final sNei = _rigg();
      byggAvbrudd(id, sNei).valg.first.gjor(sNei); // første knapp = «nei»
      final sNol = _rigg();
      byggAvbrudd(id, sNol).ignorer(sNol);

      expect(sNol.moral, lessThan(sNei.moral),
          reason: '«$id»: å ignorere skal svi mer enn å avslå.');
    }

    // Prosjektgruppa straffer i kroner — og tar moral på toppen når du tier.
    final sAvslag = _rigg();
    final aAvslag = byggAvbrudd('prosjekt', sAvslag);
    aAvslag.valg.firstWhere((v) => v.fare).gjor(sAvslag);
    final sTaus = _rigg();
    byggAvbrudd('prosjekt', sTaus).ignorer(sTaus);

    expect(sTaus.disponibelt(), lessThan(sAvslag.disponibelt()),
        reason: 'prosjekt: å ignorere skal koste mer enn å avslå.');
    expect(sTaus.moral, lessThan(sAvslag.moral));
  });

  test('hvert eneste avbrudd har nøyaktig to valg', () {
    for (final id in alleAvbrudd) {
      expect(byggAvbrudd(id, _rigg()).valg.length, 2,
          reason: '«$id» skal ha to valg. Ingenting skal poppe opp som bare '
              'kan kvitteres bort.');
    }
  });

  test('skjema: å nekte er gratis i natt, men noteres', () {
    final s = _rigg();
    final a = byggAvbrudd('skjema', s);
    final nekt = a.valg.firstWhere((v) => v.tekst.contains('Ikke'));
    nekt.gjor(s);

    expect(s.disponibelt(), 250000, reason: 'nekting koster ikke kroner i natt');
    expect(s.moral, 73, reason: 'folk liker en sjef som sier nei til papir');
    expect(s.uleverteSkjema, 1);
  });

  test('skjema: å nøle er verre enn begge valgene', () {
    final s = _rigg();
    byggAvbrudd('skjema', s).ignorer(s);
    expect(s.moral, 70 - 4);
    expect(s.uleverteSkjema, 1, reason: 'nøling gir gebyret OG uleverte skjema');
    expect(s.disponibelt(), lessThan(250000));
  });

  test('skjema: for sent gir dobbelt gebyr og dobbelt moraltap', () {
    for (var run = 0; run < 50; run++) {
      final sITide = _rigg();
      final aITide = byggAvbrudd('skjema', sITide);
      aITide.valg.firstWhere((v) => v.tekst == 'Signér').gjor(sITide);

      final sForSent = _rigg();
      final aForSent = byggAvbrudd('skjema', sForSent);
      aForSent.ignorer(sForSent);

      expect(sITide.disponibelt(), lessThan(250000));
      expect(sForSent.disponibelt(), lessThan(250000));
      expect(sITide.antSkjema, 1);
      expect(sForSent.antSkjema, 1);
      // Moraltapet er fast: 2 i tide, 4 for sent.
      expect(sITide.moral, 70 - 2);
      expect(sForSent.moral, 70 - 4);
    }
  });

  test('ledigeTilbud: bare det som er aktuelt, og aldri to ganger', () {
    final s = _rigg();
    // Fersk kveld: kaffe og kurs er aktuelt, prosjekt finnes ikke ennå.
    expect(ledigeTilbud(s, {}), containsAll(['kaffe', 'kurs']));
    expect(ledigeTilbud(s, {}), isNot(contains('prosjekt')));

    // Prosjektgruppa har kommet.
    s.taskforcer = 1;
    expect(ledigeTilbud(s, {}), contains('prosjekt'));

    // Alt som er vist i kveld faller ut — uansett hvor mye katalogen vokser.
    final alt = ledigeTilbud(s, {}).toSet();
    expect(alt, isNotEmpty, reason: 'noe skal være tilgjengelig på en fersk kveld');
    expect(ledigeTilbud(s, alt), isEmpty);

    // Har du maskin fra før, slutter kaffe å dukke opp.
    s.kaffemaskinKjopt = true;
    expect(ledigeTilbud(s, {}), isNot(contains('kaffe')));
  });

  test('kurs sender nøyaktig to, og bare folk som faktisk er der', () {
    final s = _rigg();
    s.ansatte[0].status = 'sykemeldt';
    s.ansatte[1].sluttet = true;
    byggAvbrudd('kurs', s).valg.firstWhere((v) => v.tekst.contains('Send')).gjor(s);

    final borte = s.ansatte.where((a) => a.borteIgjen > 0).toList();
    expect(borte.length, 2);
    expect(borte.every((a) => a.borteIgjen == 1), isTrue,
        reason: 'kurs varer én natt');
    expect(borte.any((a) => a.status == 'sykemeldt' || a.sluttet), isFalse);
  });

  test('borteIgjen telles ned i morgenoppgjøret', () {
    final s = _rigg();
    s.ansatte[0].borteIgjen = 3;
    expect(s.paaVakt().any((a) => a.navn == s.ansatte[0].navn), isFalse);

    morgenOppgjor(s, simulerNatt(s));
    expect(s.ansatte[0].borteIgjen, 2);
  });
}
