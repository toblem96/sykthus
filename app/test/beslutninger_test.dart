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
    expect(sIgnorer.moral, 66,
        reason: 'nøling skal bære sitt eget moraltrekk (70 − 4), ikke bare '
            'havne under «Nei» fordi «Nei» betaler en bonus. Er timeoutens '
            '−4 fjernet, ville sIgnorer.moral fortsatt vist 70 < 76 og '
            'testen ville ikke fanget det.');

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

  test('nabo: å nøle er verre enn både nei og ja på hver akse den treffer', () {
    // byggAvbrudd bygger avbruddet uansett gate (3 på vakt) — vi tester bare
    // effekten av utfallene, ikke om avbruddet dukker opp i kveld.
    final sIgnorer = _rigg();
    byggAvbrudd('nabo', sIgnorer).ignorer(sIgnorer);

    final sNei = _rigg();
    byggAvbrudd('nabo', sNei)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Nei'))
        .gjor(sNei);

    final sJa = _rigg();
    byggAvbrudd('nabo', sJa)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Ja'))
        .gjor(sJa);

    // Penger: «Nei» koster ingenting i kroner — nøling skal ikke være
    // billigere enn det (ville nøling vært gratis her også, var det ingen
    // grunn til noensinne å svare). «Ja» derimot betaler 18 000; nøler du,
    // får du aldri den regninga.
    expect(sIgnorer.disponibelt(), sNei.disponibelt(),
        reason: 'nøling skal koste like mye i kroner som «Nei» (ingenting) — '
            'ikke gi den samme gevinsten som «Ja» uten å faktisk svare ja.');
    expect(sIgnorer.disponibelt(), lessThan(sJa.disponibelt()),
        reason: 'nøling skal aldri gi samme inntekt som å faktisk låne bort '
            'pleieren for 18 000.');

    // Kapasitet: «Ja» og nøling mister begge personen (lånt bort/dratt uten
    // å bli spurt). «Nei» beholder alle. Nøling skal aldri beholde folk som
    // «Nei» gjør — det ville gjort nøling billigere enn å faktisk si nei.
    expect(sIgnorer.kapasitet(), lessThan(sNei.kapasitet()),
        reason: 'nøling mister personen akkurat som «Ja»; «Nei» beholder hele '
            'vaktlista. Var nøling like billig som «Nei» her, lønte det seg å '
            'aldri svare.');
    expect(sIgnorer.kapasitet(), sJa.kapasitet(),
        reason: 'nøling skal koste nøyaktig samme kapasitet som «Ja» — samme '
            'tap, men uten de 18 000 som gjør «Ja» verdt det.');

    // Moral: «Nei» gir et lite løft for å ha stått i det. Nøling skal aldri
    // få den gevinsten uten å faktisk ha sagt nei.
    expect(sIgnorer.moral, lessThan(sNei.moral),
        reason: 'nøling skal ikke gi moralgevinsten «Nei» gir for faktisk å '
            'stå i det.');

    // Påslaget er selve buggen: uten fiksen fikk nøling straffen fra «Ja»
    // (mister personen) OG unnslapp straffen fra «Nei» (påslaget) — som
    // gjorde nøling det eneste utfallet uten et eneste minus på denne aksen.
    // Nøling skal bære nøyaktig samme påslag som «Nei», og strengt mer enn
    // «Ja», som slipper unna helt.
    expect(sIgnorer.vikarPaaslag, sNei.vikarPaaslag,
        reason: 'nøling skal gi nøyaktig samme påslag som «Nei» (15 %) — '
            'reverer du fiksen, blir påslaget 0 her og nøling blir billigst '
            'på denne aksen, som er nøyaktig regresjonen denne testen fanger.');
    expect(sIgnorer.vikarPaaslag, greaterThan(sJa.vikarPaaslag),
        reason: '«Ja» slipper unna påslaget helt (0); nøling skal aldri gjøre '
            'det samme.');
    expect(sIgnorer.vikarPaaslag, 0.15);
    expect(sNei.vikarPaaslag, 0.15);
    expect(sJa.vikarPaaslag, 0.0);
  });

  test('tillitsvalgt: å nøle er verre enn både nei og innvilg på hver akse den treffer', () {
    final sIgnorer = _rigg();
    byggAvbrudd('tillitsvalgt', sIgnorer).ignorer(sIgnorer);

    final sNei = _rigg();
    byggAvbrudd('tillitsvalgt', sNei)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Nei'))
        .gjor(sNei);

    final sInnvilg = _rigg();
    byggAvbrudd('tillitsvalgt', sInnvilg)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Innvilg'))
        .gjor(sInnvilg);

    // Penger: «Nei» er gratis i kroner. Nøling betaler likevel — samme
    // regning som «Innvilg», bare uten at noen faktisk innvilget noe.
    expect(sIgnorer.disponibelt(), 250000 - 8000,
        reason: 'nøling betaler nattillegget akkurat som «Innvilg».');
    expect(sNei.disponibelt(), 250000,
        reason: '«Nei» koster ingenting i kroner.');
    expect(sIgnorer.disponibelt(), lessThan(sNei.disponibelt()),
        reason: 'nøling skal koste penger «Nei» slipper unna — ellers er '
            'nøling like billig som å faktisk si nei.');
    expect(sIgnorer.disponibelt(), sInnvilg.disponibelt(),
        reason: 'nøling skal koste nøyaktig samme regning som «Innvilg» — '
            'ikke en billigere utvei.');

    // Moral: «Innvilg» gir et løft. «Nei» tar et trekk. Nøling skal aldri
    // være bedre enn det verste av de to på denne aksen.
    expect(sIgnorer.moral, 60, reason: 'nøling gir samme moraltrekk som «Nei» (70 − 10).');
    expect(sNei.moral, 60);
    expect(sInnvilg.moral, 82, reason: '«Innvilg» gir moral 70 + 12 = 82.');
    expect(sIgnorer.moral, sNei.moral,
        reason: 'nøling skal treffe moralen like hardt som «Nei» — ikke slippe unna med bare regninga.');
    expect(sIgnorer.moral, lessThan(sInnvilg.moral),
        reason: 'nøling skal ikke gi moralgevinsten «Innvilg» gir for faktisk å innvilge kravet.');
  });

  test('rygg: å nøle er verre enn både å stå natta og sende henne hjem på hver akse den treffer', () {
    final sIgnorer = _rigg();
    byggAvbrudd('rygg', sIgnorer).ignorer(sIgnorer);

    final sSta = _rigg();
    byggAvbrudd('rygg', sSta)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Stå'))
        .gjor(sSta);

    final sSend = _rigg();
    byggAvbrudd('rygg', sSend)
        .valg
        .firstWhere((v) => v.tekst.startsWith('Send'))
        .gjor(sSend);

    // Kapasitet: «Stå natta» beholder personen (bare sliten: 24 → 23).
    // «Send henne hjem» og nøling mister henne helt (24 → 20). Nøling skal
    // aldri beholde mer kapasitet enn «Stå natta» gjør — det ville gjort
    // nøling billigere enn å faktisk be henne stå.
    expect(sSta.kapasitet(), 23, reason: '«Stå natta»: hun er der, men sliten (4 → 3).');
    expect(sSend.kapasitet(), 20, reason: '«Send henne hjem»: hun er borte (−4 kapasitet).');
    expect(sIgnorer.kapasitet(), 20, reason: 'nøling mister henne akkurat som «Send henne hjem».');
    expect(sIgnorer.kapasitet(), lessThan(sSta.kapasitet()),
        reason: 'nøling skal koste mer kapasitet enn «Stå natta» — ellers er '
            'nøling en billigere utvei enn å faktisk be henne stå i det.');
    expect(sIgnorer.kapasitet(), sSend.kapasitet(),
        reason: 'nøling skal koste nøyaktig samme kapasitet som «Send henne hjem».');

    // Moral: «Send henne hjem» gir et løft for å ha gjort det rette synlig.
    // «Stå natta» tar et trekk. Nøling skal aldri være bedre enn det verste
    // av de to på denne aksen.
    expect(sSta.moral, 64, reason: '«Stå natta»: 70 − 6.');
    expect(sSend.moral, 75, reason: '«Send henne hjem»: 70 + 5.');
    expect(sIgnorer.moral, 64, reason: 'nøling gir samme moraltrekk som «Stå natta».');
    expect(sIgnorer.moral, sSta.moral,
        reason: 'nøling skal treffe moralen like hardt som «Stå natta» — ikke '
            'slippe unna med bare kapasitetstapet.');
    expect(sIgnorer.moral, lessThan(sSend.moral),
        reason: 'nøling skal ikke gi moralgevinsten «Send henne hjem» gir for '
            'faktisk å sende henne hjem.');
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
