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

  test('privat: å nøle er verre enn både nei og ja på hver akse den treffer', () {
    // byggAvbrudd bygger avbruddet uansett gate (natt >= 3) — vi tester bare
    // effekten av utfallene, ikke om avbruddet dukker opp i kveld.
    final sIgnorer = _rigg();
    byggAvbrudd('privat', sIgnorer).ignorer(sIgnorer);

    final sNei = _rigg();
    byggAvbrudd('privat', sNei)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Nei'))
        .gjor(sNei);

    final sJa = _rigg();
    byggAvbrudd('privat', sJa)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Ja'))
        .gjor(sJa);

    // Verre enn «Nei»: samme regning, men sengen er tapt OG moralgevinsten
    // for å ha stått i det uteblir. Var dette ikke sant, lønte det seg å la
    // de to sekundene renne ut i stedet for å svare nei — nøyaktig bugen.
    expect(sIgnorer.disponibelt(), sNei.disponibelt(),
        reason: 'nøling skal gi samme regning som «Nei» — ikke en billigere utvei.');
    expect(sIgnorer.kapasitet(), lessThan(sNei.kapasitet()),
        reason: 'nøling mister sengen i tillegg til regningen; «Nei» beholder kapasiteten.');
    expect(sIgnorer.moral, lessThan(sNei.moral),
        reason: 'nøling skal ikke gi moralgevinsten «Nei» gir for å faktisk stå i det.');

    // Verre enn «Ja» på kroner: ingen skal få betalt for å ikke svare.
    expect(sIgnorer.disponibelt(), lessThan(sJa.disponibelt()),
        reason: 'nøling skal aldri gi samme inntekt som å faktisk si ja til 40 000.');
  });

  test('presse: å nøle er verre enn både ingen kommentar og svar ærlig på hver akse den treffer', () {
    final sIgnorer = _rigg();
    byggAvbrudd('presse', sIgnorer).ignorer(sIgnorer);

    final sIngen = _rigg();
    byggAvbrudd('presse', sIngen)
        .valg
        .firstWhere((v) => v.tekst.contains('Ingen kommentar'))
        .gjor(sIngen);

    final sAerlig = _rigg();
    byggAvbrudd('presse', sAerlig)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Svar'))
        .gjor(sAerlig);

    // Verre enn «Ingen kommentar»: samme måler-løft, men dobbel moral OG en
    // regning på toppen. Uten dette ville det lønt seg å la tida renne ut
    // fremfor å faktisk velge stillhet — nøyaktig bugen denne testen fanger.
    expect(sIgnorer.garBra, sIngen.garBra,
        reason: 'nøling skal gi samme måler-løft som «Ingen kommentar» — ikke mindre skade.');
    expect(sIgnorer.moral, lessThan(sIngen.moral),
        reason: 'nøling skal koste dobbelt så mye moral som «Ingen kommentar».');
    expect(sIgnorer.disponibelt(), lessThan(sIngen.disponibelt()),
        reason: 'nøling skal koste regningen i tillegg — «Ingen kommentar» er gratis i kroner.');

    // Verre enn «Svar ærlig»: samme regning, men måleren går feil vei
    // (opp, ikke ned 12) og moralen svir på toppen av det.
    expect(sIgnorer.disponibelt(), sAerlig.disponibelt(),
        reason: 'nøling skal koste samme regning som «Svar ærlig» — ikke unnslippe den.');
    expect(sIgnorer.garBra, greaterThan(sAerlig.garBra),
        reason: 'nøling sender måleren feil vei i stedet for ned 12, slik «Svar ærlig» gjør.');
    expect(sIgnorer.moral, lessThan(sAerlig.moral),
        reason: 'nøling skal koste moral som «Svar ærlig» slipper unna.');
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
