import '../tekster.dart';
import 'game_state.dart';

/// Katalogen over alt som avbryter deg på Vaktbørsen.
///
/// Regelen som holder hele mekanikken oppe: **ingen gratis utvei**. Hvert
/// avbrudd har tre utfall — godta, avslå, og la de to sekundene renne ut — og
/// alle tre koster noe. Å nøle koster alltid mest. Fjerner du prisen på ett av
/// utfallene, blir nedtellinga pynt, og da ryker `beslutninger_test.dart`.
///
/// Effektene bor her og ikke i skjermen, slik at de kan testes uten å bygge UI.

/// Hva et utfall gjorde. Meldinga vises som flash-linje på børsen, så spilleren
/// alltid får vite hva nølingen kostet.
class Effekt {
  final String melding;
  const Effekt(this.melding);
}

/// Én knapp i et avbrudd.
class Valg {
  final String tekst;

  /// Rød ramme — brukes på valget som er dyrest eller dummest.
  final bool fare;

  final Effekt Function(GameState) gjor;
  const Valg(this.tekst, this.gjor, {this.fare = false});
}

/// Et avbrudd ferdig trukket og klart å vise. Tekstene er allerede valgt, så
/// samme objekt viser samme ordlyd hele veien ned.
class Avbrudd {
  final String id;

  /// Den lille etiketten øverst i vinduet.
  final String stempel;

  final String tittel;
  final String tekst;
  final List<Valg> valg;

  /// Når tida renner ut. Dette er aldri gratis.
  final Effekt Function(GameState) ignorer;

  const Avbrudd({
    required this.id,
    required this.stempel,
    required this.tittel,
    required this.tekst,
    required this.valg,
    required this.ignorer,
  });
}

/// Alle avbrudd som finnes. Vakttesten går gjennom denne lista.
const alleAvbrudd = [
  'skjema', 'kaffe', 'kurs', 'prosjekt',
  'ferie', 'praksis', 'amk',
  'journal', 'privat', 'presse',
  'nabo', 'tillitsvalgt', 'rygg',
];

/// Avbruddene som kan reises som «tilbud» akkurat nå — skjema har sin egen
/// rytme og er ikke med her. [vist] er de som allerede har poppet opp i kveld.
List<String> ledigeTilbud(GameState s, Set<String> vist) {
  final pool = <String>[];
  if (!s.harFastKaffe && !vist.contains('kaffe')) pool.add('kaffe');
  final tilstede = s.ansatte
      .where((a) => !a.sluttet && a.status != 'sykemeldt' && a.borteIgjen == 0)
      .length;
  if (tilstede >= 2 && !vist.contains('kurs')) pool.add('kurs');
  if (s.taskforcer > 0 && !vist.contains('prosjekt')) pool.add('prosjekt');
  // Ferie og praksis kommer først fra og med natt 2 — natt 1 er allerede full
  // av introduksjon (skjema, kaffe, kurs). AMK har ingen slik skjerming: nabo-
  // mottaket bryr seg ikke om hvor ny du er.
  if (s.natt >= 2 && tilstede >= 1 && !vist.contains('ferie')) pool.add('ferie');
  if (s.natt >= 2 && !vist.contains('praksis')) pool.add('praksis');
  if (!vist.contains('amk')) pool.add('amk');
  if (s.natt >= 2 && !vist.contains('journal')) pool.add('journal');
  if (s.natt >= 3 && !vist.contains('privat')) pool.add('privat');
  if (s.alvorlige > 0 && !vist.contains('presse')) pool.add('presse');
  if (tilstede >= 3 && !vist.contains('nabo')) pool.add('nabo');
  if (s.natt >= 3 && !vist.contains('tillitsvalgt')) pool.add('tillitsvalgt');
  if (tilstede >= 1 && !vist.contains('rygg')) pool.add('rygg');
  return pool;
}

/// Bygger avbruddet med id [id]. Tilfeldigheter (skjemaets ordlyd og gebyr)
/// trekkes her, én gang, så godta og ignorer regner på samme grunnbeløp.
Avbrudd byggAvbrudd(String id, GameState s) => switch (id) {
      'skjema' => _skjema(),
      'kaffe' => _kaffe(),
      'kurs' => _kurs(),
      'prosjekt' => _prosjekt(),
      'ferie' => _ferie(s),
      'praksis' => _praksis(),
      'amk' => _amk(),
      'journal' => _journal(),
      'privat' => _privat(),
      'presse' => _presse(),
      'nabo' => _nabo(s),
      'tillitsvalgt' => _tillitsvalgt(),
      'rygg' => _rygg(s),
      _ => throw ArgumentError('ukjent avbrudd: $id'),
    };

/// Skjemaveldet. Enten betaler du gebyret, eller så nekter du og tar
/// moralgevinsten — mot at tilsynet en gang kommer og henter inn mellomlegget.
/// Rekker du ingen av delene, får du gebyret dobbelt *og* et ulevert skjema.
Avbrudd _skjema() {
  final grunngebyr = 500 + rnd(3) * 500; // 500 | 1 000 | 1 500

  Effekt signer(GameState s, {required bool iTide}) {
    final gebyr = grunngebyr * (iTide ? 1 : 2);
    final moralTap = iTide ? 2 : 4;
    s.bok.add(Post('Skjemagebyr', -gebyr, gruppe: 'Skjemagebyr'));
    s.moral = (s.moral - moralTap).clamp(0, 100);
    s.antSkjema++;
    if (!iTide) s.uleverteSkjema++;
    return Effekt(iTide
        ? 'Skjema signert: −${kr(gebyr)}, moral −$moralTap.'
        : 'Skjema ikke levert i tide! −${kr(gebyr)}, moral −$moralTap. '
            'Det står som ulevert.');
  }

  return Avbrudd(
    id: 'skjema',
    stempel: 'SKJEMA MÅ SIGNERES',
    tittel: velg(skjemaTitler),
    tekst: velg(skjemaTekster),
    valg: [
      Valg('Ikke signér', (s) {
        s.moral = (s.moral + 3).clamp(0, 100);
        s.uleverteSkjema++;
        return const Effekt(
            'Du nektet. Vaktrommet jubler. (moral +3) Tilsynet noterer.');
      }, fare: true),
      Valg('Signér', (s) => signer(s, iTide: true)),
    ],
    ignorer: (s) => signer(s, iTide: false),
  );
}

/// Ferie. Den grusomste av dem alle: nøler du, drar han uansett — og du får
/// moraltrekket i tillegg til hullet i vaktlista.
///
/// Navnet trekkes én gang når avbruddet bygges, fra dem som faktisk er på
/// vakt i kveld (eller, i det ytterste unntakstilfellet at ingen er det, fra
/// hele stallen — aldri et navn som ikke finnes i [s.ansatte]).
Avbrudd _ferie(GameState s) {
  final paa = s.paaVakt();
  final kandidater = paa.isNotEmpty ? paa : s.ansatte;
  final navn = velg(kandidater).navn;

  void send(GameState st) {
    final a = st.ansatte.firstWhere((a) => a.navn == navn,
        orElse: () => st.ansatte.first);
    a.borteIgjen = 4;
  }

  return Avbrudd(
    id: 'ferie',
    stempel: 'FERIESØKNAD',
    tittel: '🏖 $navn har søkt om 4 dager',
    tekst: '«Det er sommer. Jeg har ikke hatt fri siden mars.» '
        'Han har rett. Det hjelper ikke.',
    valg: [
      Valg('Avslå', (st) {
        final a = st.ansatte.firstWhere((a) => a.navn == navn,
            orElse: () => st.ansatte.first);
        st.moral = (st.moral - 8).clamp(0, 100);
        if (a.status == 'frisk') a.status = 'sliten';
        return Effekt('Ferien avslått. $navn sier ingenting. (moral −8)');
      }, fare: true),
      Valg('Innvilg', (st) {
        send(st);
        st.moral = (st.moral + 6).clamp(0, 100);
        return Effekt('$navn har fri i fire netter. (moral +6)');
      }),
    ],
    ignorer: (st) {
      send(st);
      st.moral = (st.moral - 10).clamp(0, 100);
      return Effekt('Du svarte aldri på søknaden. $navn dro uansett. (moral −10)');
    },
  );
}

/// Praksisstudenter. Den eneste veien til gratis kapasitet i spillet — prisen
/// er at noen må bruke natta på å veilede dem. Sier du nei, klarer avdelingen
/// seg «fint» — og «det går bra»-måleren stiger. Det ER hele fella: måleren
/// er prisen, ikke moralen — over 80 kutter staten.
Avbrudd _praksis() => Avbrudd(
      id: 'praksis',
      stempel: 'FRA HØGSKOLEN',
      tittel: '🎒 To studenter i praksis',
      tekst: 'De kan ta blodtrykk og trille senger. Noen må se dem i kortene '
          'hele natta. Høgskolen betaler 6 000 for plassen.',
      valg: [
        Valg('Nei takk', (s) {
          s.garBra = (s.garBra + 6).clamp(0, 100);
          return const Effekt('Nei til studenter. «Avdelingen klarer seg fint,» '
              'sier de. («det går bra» +6)');
        }, fare: true),
        Valg('Ta imot (+6 000)', (s) {
          s.studenter += 2;
          s.bok.add(const Post('Praksisplass — høgskolen', 6000));
          s.moral = (s.moral - 8).clamp(0, 100);
          return const Effekt(
              'To studenter i natt: +4 kapasitet, +6 000. Noen må veilede. (moral −8)');
        }),
      ],
      ignorer: (s) {
        s.moral = (s.moral - 10).clamp(0, 100);
        return const Effekt(
            'Studentene møtte opp. Ingen visste om dem. De sto i gangen. (moral −10)');
      },
    );

/// AMK. Den eneste som flytter det gule merket mens du ser på. Nei koster
/// «det går bra»-måleren — det ER prisen, ikke moralen. Ja koster kapasitet i
/// form av tre flere pasienter å ta hånd om. Å tie er dyrest av alle.
Avbrudd _amk() => Avbrudd(
      id: 'amk',
      stempel: 'AMK PÅ TELEFONEN',
      tittel: '🚑 «Kan dere ta tre til?»',
      tekst: 'Nabomottaket har stengt. Tre pasienter står og venter på et svar '
          'du ikke har lyst til å gi.',
      valg: [
        Valg('Nei — vi er fulle', (s) {
          s.garBra = (s.garBra + 6).clamp(0, 100);
          return const Effekt('Nei til AMK. Det ble notert at dere var «fulle». '
              '(«det går bra» +6)');
        }),
        Valg('Ja — send dem', (s) {
          s.ekstraPasienter += 3;
          return const Effekt('Tre til på vei. Refusjon for dem du rekker.');
        }, fare: true),
      ],
      ignorer: (s) {
        s.ekstraPasienter += 3;
        s.moral = (s.moral - 6).clamp(0, 100);
        return const Effekt(
            'Du svarte ikke. De kom likevel. (+3 pasienter, moral −6)');
      },
    );

/// Kaffemaskinen. Å si nei høres på vaktrommet; å ikke svare høres bedre.
Avbrudd _kaffe() => Avbrudd(
      id: 'kaffe',
      stempel: 'BESTEM DEG NÅ',
      tittel: '☕ Ny kaffemaskin',
      tekst: 'Skikkelig kaffe resten av løpet — mindre sykefravær. −8 000 kr.',
      valg: [
        Valg('Nei takk', (s) {
          s.moral = (s.moral - 3).clamp(0, 100);
          return const Effekt('Nei til kaffemaskin. De hørte det. (moral −3)');
        }),
        Valg('Kjøp (−8 000)', (s) {
          s.bok.add(const Post('Kaffemaskin', -8000));
          s.kaffemaskinKjopt = true;
          s.kaffe = true;
          return const Effekt('Kaffemaskin kjøpt. Endelig ordentlig kaffe.');
        }),
      ],
      ignorer: (s) {
        s.moral = (s.moral - 6).clamp(0, 100);
        return const Effekt('Du svarte ikke engang om kaffen. (moral −6)');
      },
    );

/// Kompetanseheving. Dyrt og tømmer vaktlista i natt — men moralen spretter.
Avbrudd _kurs() => Avbrudd(
      id: 'kurs',
      stempel: 'BESTEM DEG NÅ',
      tittel: '🎓 Kompetanseheving',
      tekst: 'Send to pleiere på pasientsikkerhetskurs? Moral +15 — men de er '
          'borte i natt. −6 000 kr.',
      valg: [
        Valg('Nei', (s) {
          s.moral = (s.moral - 3).clamp(0, 100);
          return const Effekt('Kurset avslått. HR noterer det. (moral −3)');
        }),
        Valg('Send (−6 000)', (s) {
          s.bok.add(const Post('Kompetansehevingskurs', -6000));
          s.moral = (s.moral + 15).clamp(0, 100);
          var n = 0;
          for (final a in s.ansatte) {
            if (!a.sluttet && a.status != 'sykemeldt' && a.borteIgjen == 0 && n < 2) {
              a.borteIgjen = 1;
              n++;
            }
          }
          return const Effekt('To sendt på kurs (−6 000, moral +15). Borte i natt.');
        }),
      ],
      ignorer: (s) {
        s.moral = (s.moral - 6).clamp(0, 100);
        return const Effekt('HR fikk aldri svar om kurset. (moral −6)');
      },
    );

/// Prosjektgruppa. Godta er dyrest i kroner, men å tie koster både penger og
/// anseelse — de tolker stillhet som noe å ta opp i neste møte.
Avbrudd _prosjekt() => Avbrudd(
      id: 'prosjekt',
      stempel: 'BESTEM DEG NÅ',
      tittel: '📊 Prosjektgruppa foreslår',
      tekst: '«Omorganisering av vaktrommet for økt flyt.» Godtar du? '
          'Å ignorere dem koster mest.',
      valg: [
        Valg('Avslå (−4 000)', (s) {
          s.bok.add(const Post('Prosjektforslag avslått', -4000));
          return const Effekt('Forslag avslått. De ble fornærmet (−4 000).');
        }, fare: true),
        Valg('Godta (−12 000)', (s) {
          s.bok.add(const Post('Omorganisering av vaktrommet', -12000));
          return const Effekt('Forslag godtatt (−12 000). Ingen målbar effekt.');
        }),
      ],
      ignorer: (s) {
        s.bok.add(const Post('Prosjektforslag ubesvart', -6000));
        s.moral = (s.moral - 3).clamp(0, 100);
        return const Effekt(
            'Forslag ikke besvart (−6 000). De snakker om deg. (moral −3)');
      },
    );

/// Journalsystemet. Det reneste penger-mot-kapasitet-valget i spillet.
Avbrudd _journal() => Avbrudd(
      id: 'journal',
      stempel: 'DRIFTSMELDING',
      tittel: '💻 Helseportalen er nede',
      tekst: '«Vi jobber med saken.» Leverandøren tilbyr hastesupport i natt '
          'for 15 000. Alternativet er penn og papir.',
      valg: [
        Valg('Papir (−4 kap.)', (s) {
          s.kapTrekk += 4;
          return const Effekt('Papir og penn. Alt tar dobbelt så lang tid. (−4 kapasitet)');
        }, fare: true),
        Valg('Hastesupport (−15 000)', (s) {
          s.bok.add(const Post('Hastesupport — Helseportalen', -15000));
          return const Effekt('Support kjøpt: −15 000. Det virket. Nesten med en gang.');
        }),
      ],
      ignorer: (s) {
        s.bok.add(const Post('Hastesupport — Helseportalen', -15000));
        s.kapTrekk += 4;
        return const Effekt(
            'Ingen tok avgjørelsen. Fakturaen kom likevel: −15 000, og −4 kapasitet.');
      },
    );

/// Privat pasient. Den skarpeste satiren i katalogen: du får 40 000 for en seng
/// du ikke har, måleren stiger fordi regnskapet ser bedre ut, og prisen betales
/// av noen i korridoren.
Avbrudd _privat() => Avbrudd(
      id: 'privat',
      stempel: 'HENVENDELSE',
      tittel: '💼 «Jeg betaler for en seng»',
      tekst: 'Han har forsikring og advokat. 40 000 for en natt. '
          'Sengen finnes. Den er bare ikke ledig.',
      valg: [
        Valg('Nei (−6 000)', (s) {
          s.bok.add(const Post('Ledelsens «bistand» etter avslag', -6000));
          s.moral = (s.moral + 6).clamp(0, 100);
          return const Effekt(
              'Du sa nei. Vaktrommet jubler (moral +6). Ledelsen sendte en regning (−6 000).');
        }),
        Valg('Ja (+40 000)', (s) {
          s.bok.add(const Post('Privat pasient', 40000));
          s.kapTrekk += 2;
          s.garBra = (s.garBra + 8).clamp(0, 100);
          return const Effekt(
              'Sengen er hans: +40 000, −2 kapasitet. Regnskapet ser strålende ut. («det går bra» +8)');
        }, fare: true),
      ],
      ignorer: (s) {
        s.kapTrekk += 2;
        s.bok.add(const Post('Ledelsens «bistand» etter avslag', -6000));
        s.moral = (s.moral - 4).clamp(0, 100);
        return const Effekt(
            'Ingen svarte. Han la seg i sengen uansett — og regningen kom likevel. '
            '−2 kapasitet, −6 000, moral −4. Ingen penger for sengen.');
      },
    );

/// Pressen. Eneste avbruddet som kan senke «det går bra»-måleren — og det
/// koster deg i kroner å være ærlig.
Avbrudd _presse() => Avbrudd(
      id: 'presse',
      stempel: 'PRESSEHENVENDELSE',
      tittel: '📰 «Stemmer det med korridorpasienter?»',
      tekst: 'Journalisten har tallene alt. Spørsmålet er bare hva du sier.',
      valg: [
        Valg('«Ingen kommentar»', (s) {
          s.garBra = (s.garBra + 8).clamp(0, 100);
          s.moral = (s.moral - 4).clamp(0, 100);
          return const Effekt(
              '«Ingen kommentar.» De ansatte leste det på nett. («det går bra» +8, moral −4)');
        }, fare: true),
        Valg('Svar ærlig (−10 000)', (s) {
          s.garBra = (s.garBra - 12).clamp(0, 100);
          s.bok.add(const Post('Kommunikasjonsbistand — pålagt', -10000));
          return const Effekt(
              'Du fortalte sannheten. Direktoratet sendte en kommunikasjonsrådgiver. (−10 000, «det går bra» −12)');
        }),
      ],
      ignorer: (s) {
        s.garBra = (s.garBra + 8).clamp(0, 100);
        s.bok.add(const Post('Kommunikasjonsbistand — pålagt', -10000));
        s.moral = (s.moral - 8).clamp(0, 100);
        return const Effekt(
            'Du svarte ikke. Saken kom på trykk med «ønsket ikke å uttale seg». '
            'Direktoratet sendte en kommunikasjonsrådgiver likevel. '
            '(«det går bra» +8, −10 000, moral −8)');
      },
    );

/// Nabosykehuset. Sier du nei, husker de det til i morgen — og lar du de to
/// sekundene renne ut, husker de det akkurat like godt. Nøling gir deg ikke
/// svaret gratis; den tar personen som «Ja» ville gjort, og påslaget som
/// «Nei» ville gjort.
///
/// Navnet trekkes fra dem som faktisk er på vakt (eller, i det ytterste
/// unntakstilfellet at ingen er det, fra hele stallen) — aldri et navn som
/// ikke finnes i [s.ansatte], jf. [_ferie].
Avbrudd _nabo(GameState s) {
  final paa = s.paaVakt();
  final kandidater = paa.isNotEmpty ? paa : s.ansatte;
  final navn = velg(kandidater).navn;

  void laan(GameState st) {
    final a = st.ansatte.firstWhere((a) => a.navn == navn,
        orElse: () => st.ansatte.first);
    a.borteIgjen = 1;
  }

  return Avbrudd(
    id: 'nabo',
    stempel: 'NABOSYKEHUSET RINGER',
    tittel: '🏥 «Kan vi låne $navn i natt?»',
    tekst: 'De har det verre enn deg. De betaler 18 000. '
        'Du har fortsatt en avdeling å drive.',
    valg: [
      Valg('Nei', (st) {
        st.moral = (st.moral + 3).clamp(0, 100);
        st.vikarPaaslag = 0.15;
        return const Effekt(
            'Nei. De husker det — og napper vikarer først i morgen. (+15 % på børsen)');
      }, fare: true),
      Valg('Ja (+18 000)', (st) {
        laan(st);
        st.bok.add(const Post('Utlån til nabosykehuset', 18000));
        return Effekt('$navn er lånt bort: +18 000, og du er én mann kortere.');
      }),
    ],
    ignorer: (st) {
      laan(st);
      st.vikarPaaslag = 0.15;
      return Effekt(
          'De ringte sjefen din i stedet. $navn dro. Ingen betalte deg noe — '
          'og siden du aldri svarte, napper de vikarer først i morgen òg. '
          '(+15 % på børsen)');
    },
  );
}

/// Tillitsvalgt. Nøling er det eneste utfallet som gir deg begge straffene.
Avbrudd _tillitsvalgt() => Avbrudd(
      id: 'tillitsvalgt',
      stempel: 'TILLITSVALGT',
      tittel: '📋 Krav om nattillegg',
      tekst: '«Folk går på kne. Åtte tusen for natta, så står de i det.» '
          'Hun har protokollen klar.',
      valg: [
        Valg('Nei', (s) {
          s.moral = (s.moral - 10).clamp(0, 100);
          return const Effekt('Kravet avvist. Det ble stille i vaktrommet. (moral −10)');
        }, fare: true),
        Valg('Innvilg (−8 000)', (s) {
          s.bok.add(const Post('Nattillegg', -8000));
          s.moral = (s.moral + 12).clamp(0, 100);
          return const Effekt('Nattillegg innvilget: −8 000, moral +12.');
        }),
      ],
      ignorer: (s) {
        s.bok.add(const Post('Nattillegg — etter protokoll', -8000));
        s.moral = (s.moral - 10).clamp(0, 100);
        return const Effekt(
            'Du svarte ikke. Hun tok det videre. Du betalte likevel: −8 000, moral −10.');
      },
    );

/// Vondt i ryggen. Sender du henne hjem, mister du fire. Ber du henne stå,
/// mister du henne i tre netter.
///
/// Navnet trekkes fra dem som faktisk er på vakt (eller, i det ytterste
/// unntakstilfellet at ingen er det, fra hele stallen) — aldri et navn som
/// ikke finnes i [s.ansatte], jf. [_ferie].
Avbrudd _rygg(GameState s) {
  final paa = s.paaVakt();
  final kandidater = paa.isNotEmpty ? paa : s.ansatte;
  final navn = velg(kandidater).navn;

  void hjem(GameState st) {
    final a = st.ansatte.firstWhere((a) => a.navn == navn,
        orElse: () => st.ansatte.first);
    a.borteIgjen = 1;
  }

  return Avbrudd(
    id: 'rygg',
    stempel: 'PÅ VAKTROMMET',
    tittel: '🩹 $navn har vondt i ryggen',
    tekst: '«Jeg klarer nok natta.» Hun sier det på en måte som gjør at du '
        'skjønner at hun ikke gjør det.',
    valg: [
      Valg('Stå natta', (st) {
        final a = st.ansatte.firstWhere((a) => a.navn == navn,
            orElse: () => st.ansatte.first);
        st.moral = (st.moral - 6).clamp(0, 100);
        a.status = 'sliten';
        return Effekt('$navn står natta. Hun ser ikke på deg. (moral −6)');
      }, fare: true),
      Valg('Send henne hjem', (st) {
        hjem(st);
        st.moral = (st.moral + 5).clamp(0, 100);
        return Effekt('$navn dro hjem. De andre så at du gjorde det. (moral +5, −4 kapasitet)');
      }),
    ],
    ignorer: (st) {
      hjem(st);
      st.moral = (st.moral - 6).clamp(0, 100);
      return Effekt('$navn gikk uten å si fra. (−4 kapasitet, moral −6)');
    },
  );
}
