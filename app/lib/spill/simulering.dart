import 'dart:math';

import '../tekster.dart';
import 'game_state.dart';

/// Én hendelse i natten: enten en senge-oppdatering, en logglinje, eller begge.
class NattEvent {
  final int min;
  final int? seng;
  final String? st; // venter | ok | avvik | alvorlig
  final String? txt;
  final String cls; // sys | hendelse | penger | bra | avvik | alvorlig
  NattEvent(this.min, {this.seng, this.st, this.txt, this.cls = 'hendelse'});
}

class NattResultat {
  final int antall, behandlet, ubehandlet, nyeAlvorlige, nyeMindre, ekstraKost;
  final List<NattEvent> ev;
  NattResultat({
    required this.antall,
    required this.behandlet,
    required this.ubehandlet,
    required this.nyeAlvorlige,
    required this.nyeMindre,
    required this.ekstraKost,
    required this.ev,
  });
}

/// Hvilket navn den j-te gata-innleide har (fallback til pool om ukjent).
String _gnavn(GameState s, int j) =>
    j < s.gataNavn.length ? s.gataNavn[j] : gatenavn[j % gatenavn.length];

bool _erTobias(String n) => n.startsWith('Tobias');

NattResultat simulerNatt(GameState s) {
  final vakt = s.paaVakt();
  final kap = s.kapasitet();
  // Det faktiske antallet svinger ±4 fra anslaget — gule streken lyver litt.
  final antall = [4, s.forventetPasienter() + rnd(9) - 4].reduce((a, b) => a > b ? a : b);
  final behandlet = antall < kap ? antall : kap;

  // pasient-skjebner
  final pasienter = List.generate(antall, (_) => _Pasient(10 + rnd(420)));
  final idx = List.generate(antall, (i) => i)..shuffle(rng);
  var nyeAlvorlige = 0, nyeMindre = 0;
  for (var j = 0; j < idx.length; j++) {
    final p = pasienter[idx[j]];
    if (j < behandlet) {
      p.utfall = 'ok';
      p.tid = p.arr + 25 + rnd(70);
    } else {
      final sjanseAlv = 0.14 + s.natt * 0.015;
      if (rng.nextDouble() < sjanseAlv) {
        p.utfall = 'alvorlig';
        p.tid = p.arr + 50 + rnd(140);
        nyeAlvorlige++;
      } else if (rng.nextDouble() < 0.7) {
        p.utfall = 'avvik';
        p.tid = p.arr + 50 + rnd(140);
        nyeMindre++;
      } else {
        p.utfall = 'venter';
        p.tid = 999;
      }
    }
  }

  final ev = <NattEvent>[];
  void logg(int min, String txt, [String cls = 'hendelse']) =>
      ev.add(NattEvent(min, txt: txt, cls: cls));
  int t() => 20 + rnd(440);

  final vaktNavn = vakt.map((a) => a.navn + (a.amf ? ' ⚡' : '')).join(', ');
  logg(
      0,
      'På vakt: $vaktNavn'
      '${s.vikarer > 0 ? ' + ${s.vikarer} vikar' : ''}'
      '${s.gatefolk > 0 ? ' + ${s.gatefolk} fra gata' : ''}.',
      'sys');
  logg(4, 'Dagvakta: «Alt er fint.» De løper mot utgangen.', 'sys');
  if (s.kaffe) logg(11, 'Skikkelig kaffe. Noen gråter av glede.', 'bra');
  if (s.moral < 35) logg(18, 'Stemningen på vaktrommet er … lav.', 'avvik');

  // Sengene skifter farge for alle, men bare de første småavvikene får tekst.
  var avvikVist = 0;
  for (var i = 0; i < pasienter.length; i++) {
    final p = pasienter[i];
    ev.add(NattEvent(p.arr, seng: i, st: 'venter'));
    if (p.utfall == 'ok') ev.add(NattEvent(p.tid, seng: i, st: 'ok'));
    if (p.utfall == 'avvik') {
      final vis = avvikVist < 3;
      if (vis) avvikVist++;
      ev.add(NattEvent(p.tid,
          seng: i,
          st: 'avvik',
          txt: vis ? 'Seng ${i + 1}: ${velg(sengAvvik)}' : null,
          cls: 'avvik'));
    }
    if (p.utfall == 'alvorlig') {
      ev.add(NattEvent(p.tid,
          seng: i, st: 'alvorlig', txt: 'Seng ${i + 1}: ${velg(sengAlvorlig)}', cls: 'alvorlig'));
    }
  }

  // Ambient-vitser: litt flere nå, men behold risikoen som teller.
  var ekstraKost = 0;
  final antDrift = 2 + rnd(2);
  for (var j = 0; j < antDrift; j++) {
    final d = velg(driftEvents);
    ekstraKost += d.kost;
    logg(t(), d.txt + (d.kost > 0 ? ' (−${kr(d.kost)})' : ''), d.kost > 0 ? 'penger' : 'hendelse');
  }
  if (s.taskforcer > 0 && rng.nextDouble() < 0.85) logg(t(), velg(prosjektEvents));
  if (s.vikarer > 0 && rng.nextDouble() < 0.7) logg(t(), velg(vikarEvents));

  // Gata bærer ekte risiko — og Tobias er sin helt egen risiko.
  var harTobias = false;
  for (var j = 0; j < s.gatefolk; j++) {
    final n = _gnavn(s, j);
    if (_erTobias(n)) harTobias = true;
    if (rng.nextDouble() < 0.22) {
      nyeAlvorlige++;
      ev.add(NattEvent(t(),
          st: 'alvorlig',
          txt: _erTobias(n) ? velg(tobiasAlvorlig) : gateAlvorlig.replaceAll('{n}', n),
          cls: 'alvorlig'));
    }
  }
  if (s.gatefolk > 0 && rng.nextDouble() < 0.6) {
    final n = _gnavn(s, rnd(s.gatefolk));
    logg(t(), _erTobias(n) ? velg(tobiasEvents) : velg(gateEvents).replaceAll('{n}', n));
  }
  // Tobias skal nesten alltid finne på noe gæren.
  if (harTobias && rng.nextDouble() < 0.85) logg(t(), velg(tobiasEvents));

  // ⚡-folk: samme — risikoen blir, praten kuttes.
  final amfVakt = vakt.where((a) => a.amf).toList();
  for (final a in amfVakt) {
    if (rng.nextDouble() < 0.15) {
      nyeAlvorlige++;
      ev.add(NattEvent(t(), st: 'alvorlig', txt: amfAlvorlig.replaceAll('{n}', a.navn), cls: 'alvorlig'));
    }
  }
  if (amfVakt.isNotEmpty && rng.nextDouble() < 0.6) {
    logg(t(), velg(amfEvents).replaceAll('{n}', velg(amfVakt).navn));
  }

  if (behandlet >= antall) logg(452, 'Alle fikk hjelp. Det blir spørsmål om dette.', 'bra');
  logg(nattlengde, 'Dagvakta kommer. De sier ingenting.', 'sys');

  ev.sort((a, b) => a.min.compareTo(b.min));
  return NattResultat(
    antall: antall,
    behandlet: behandlet,
    ubehandlet: antall - behandlet,
    nyeAlvorlige: nyeAlvorlige,
    nyeMindre: nyeMindre,
    ekstraKost: ekstraKost,
    ev: ev,
  );
}

class _Pasient {
  final int arr;
  String utfall = 'venter';
  int tid = 0;
  _Pasient(this.arr);
}

/// Resultatet av morgenoppgjøret — beregnes ÉN gang før rapporten vises.
class RapportData {
  final NattResultat res;

  /// Kassa da kvelden begynte.
  final int inngaende;

  /// Alle linjene i nattens oppgjør, i den rekkefølgen de oppsto.
  final List<Post> poster;

  final int netto, dPoeng, kutt;
  final List<String> nyeSyke, nyeSluttet;
  final bool konkurs;

  const RapportData({
    required this.res,
    required this.inngaende,
    required this.poster,
    required this.netto,
    required this.dPoeng,
    required this.kutt,
    required this.nyeSyke,
    required this.nyeSluttet,
    required this.konkurs,
  });

  int get inntekt =>
      poster.where((p) => p.belop > 0).fold(0, (sum, p) => sum + p.belop);

  int get utgifter =>
      -poster.where((p) => p.belop < 0).fold(0, (sum, p) => sum + p.belop);
}

RapportData morgenOppgjor(GameState s, NattResultat r) {
  // 1. Postene som først er kjent nå: bemanningen slik den sto 23:00, og det
  //    natta selv fant på. Alt spilleren forpliktet seg til i kveld ligger
  //    allerede på boka.
  s.bok.add(Post('Refusjon — ${r.behandlet} pasienter', r.behandlet * s.refusjon));
  s.bok.add(Post('Lønn — ${s.paaVakt().length} på vakt', -s.paaVakt().length * s.lonn));

  final amf = s.ansatte.where((a) => a.amf && a.status != 'sykemeldt').length;
  if (amf > 0) s.bok.add(Post('⚡-tillegg ×$amf', -amf * 1500));
  if (s.kaffe && !s.harFastKaffe) {
    s.bok.add(const Post('Kaffe til vaktrommet', -1200));
  }
  if (s.taskforcer > 0) {
    s.bok.add(Post('Prosjektgruppa ×${s.taskforcer}',
        -s.taskforceKost * s.taskforcer));
  }
  if (r.ekstraKost > 0) s.bok.add(Post('Nattens uhell', -r.ekstraKost));

  // 2. Renter regnes av den inngående balansen — som før, der renta ble regnet
  //    før kassa ble oppdatert.
  if (s.inngaende < 0) {
    s.bok.add(Post('Renter på overtrekk', -(s.inngaende.abs() * 0.15).round()));
  }

  // Uleverte skjemaer tar tilsynet tak i før eller siden. Sjansen vokser med
  // haugen, men saken behandles under ett — så telleren nullstilles ved treff.
  if (s.uleverteSkjema > 0 &&
      rng.nextDouble() < min(0.6, 0.2 * s.uleverteSkjema)) {
    s.bok.add(const Post('Tilsyn etter ulevert skjema', -20000));
    s.uleverteSkjema = 0;
  }

  // 3. Balansen slik den ligger an nå, før prosjektgruppas eventuelle
  //    sluttfaktura. Konkurs og «det går bra»-måleren leser denne, ikke det
  //    endelige oppgjøret — det er samme rekkefølge som før, der sluttfakturaen
  //    ble trukket etter at netto var regnet ut.
  final forelopigNetto = s.bok.fold(0, (sum, p) => sum + p.belop);
  final forelopig = s.inngaende + forelopigNetto;
  final konkurs = forelopig < -150000;

  final dPoeng = r.behandlet - r.nyeMindre * 2 - r.nyeAlvorlige * 10;
  s.poeng += dPoeng;
  s.mindre += r.nyeMindre;
  s.behandletTotalt += r.behandlet;

  // #1: leverer du godt, stiger «det går bra». Det er en felle — se under.
  final braDelta = (r.behandlet >= r.antall ? 8 : 0) +
      (r.nyeAlvorlige == 0 ? 6 : -10 * r.nyeAlvorlige) -
      r.nyeMindre * 2 +
      (forelopigNetto > 0 ? 4 : -5);
  s.garBra = (s.garBra + braDelta).clamp(0, 100);

  // Folk som var borte (kurs, ferie) nærmer seg vaktlista igjen.
  for (final a in s.ansatte) {
    if (a.borteIgjen > 0) a.borteIgjen--;
  }

  // Sykemeldinger.
  final nyeSyke = <String>[];
  for (final a in s.ansatte) {
    if (a.sluttet) continue;
    if (a.status == 'sykemeldt') {
      if (--a.sykIgjen <= 0) {
        a.status = 'sliten';
        a.sykIgjen = 0;
      }
      continue;
    }
    if (a.urokkelig) continue;
    final sjanse = 0.08 +
        s.natt * 0.015 +
        (a.status == 'sliten' ? 0.08 : 0) +
        (a.amf ? 0.35 : 0) +
        (s.moral < 40 ? 0.08 : 0) -
        (s.kaffe ? 0.06 : 0);
    if (rng.nextDouble() < sjanse) {
      a.status = 'sykemeldt';
      a.sykIgjen = 2 + rnd(2);
      a.amf = false;
      nyeSyke.add('${a.navn} · ${velg(sykegrunner)}');
    } else if (a.amf) {
      a.status = 'sliten';
      a.amf = false;
    } else if (a.status == 'sliten' && rng.nextDouble() < 0.5) {
      a.status = 'frisk';
    } else if (rng.nextDouble() < 0.3) {
      a.status = 'sliten';
    }
  }

  // Moral: lav lønn tærer, god lønn og kaffe hjelper. Bunner det ut, sier
  // noen opp — for godt.
  var dMoral = 0;
  if (s.lonn < lonnNormal) {
    dMoral -= ((lonnNormal - s.lonn) ~/ 500) * 3;
  } else if (s.lonn >= 7000) {
    dMoral += 4;
  } else {
    dMoral += 1;
  }
  if (s.kaffe) dMoral += 2;
  dMoral -= r.nyeAlvorlige * 2;
  s.moral = (s.moral + dMoral).clamp(0, 100);

  // Under 50 % moral kan noen si opp. Sjansen er forsvinnende liten rett under
  // 50, men vokser bratt (kvadratisk) jo lenger ned moralen synker.
  final nyeSluttet = <String>[];
  if (s.moral < 50) {
    final frac = (50 - s.moral) / 50.0; // 0 ved 50, 1 ved 0
    final p = frac * frac * 0.6; // ~2 % ved 40, ~14 % ved 25, ~60 % ved 0
    for (final a in s.ansatte) {
      if (a.sluttet || a.status == 'sykemeldt' || a.urokkelig) continue;
      if (rng.nextDouble() < p) {
        a.sluttet = true;
        nyeSluttet.add(a.navn);
        break; // maks én per natt
      }
    }
  }

  // Egen/kjøpt kaffemaskin holder seg på; ellers avbestilles kaffen.
  s.kaffe = s.harFastKaffe;

  var kutt = 0;

  if (!konkurs) {
    // Prosjektgruppa: teller rolige netter mens den er her.
    if (s.taskforcer > 0) {
      if (r.nyeAlvorlige == 0) {
        s.rolige++;
      } else {
        s.rolige = 0;
      }
    }

    if (s.taskforcer > 0 && s.rolige >= 3) {
      // Etter tre rolige netter trekker de seg — med en heftig sluttfaktura.
      final regning = s.taskforceKost * 3;
      s.bok.add(Post('Sluttfaktura — prosjektgruppa', -regning));
      s.taskforcer = 0;
      s.rolige = 0;
      s.avis = '${velg(prosjektSluttregning)}\n\nSluttfaktura: −${kr(regning)}.';
      s.avisType = 'sluttregning';
    } else if (!s.taskforceKommet && s.alvorlige >= 3) {
      // «Gratulerer» — du har fått en prosjektgruppe. Med litt mer info:
      // den koster deg hver eneste natt til den selv bestemmer seg for å dra.
      s.taskforceKommet = true;
      s.taskforcer = 1;
      s.rolige = 0;
      s.avis = '${velg(prosjektGratulerer)}\n\n'
          'De fakturerer ${kr(s.taskforceKost)} hver natt (og mer for hver natt '
          'som går). De drar først etter 3 netter uten alvorlige avvik — og '
          'sender en solid sluttregning på vei ut.';
      s.avisType = 'gratulerer';
    } else if (forelopig > 330000 || s.garBra >= 80) {
      // Går det for bra, trekker staten støtte — i klingende kroner.
      final kuttKr = 300 + rnd(6) * 100; // 300–800
      s.refusjon = max(1500, s.refusjon - kuttKr);
      s.avis = velg(bragKutt).replaceAll('{p}', kr(kuttKr));
      s.avisType = 'brag';
      s.antKutt++;
      s.garBra = (s.garBra - 30).clamp(0, 100);
      kutt = kuttKr;
    } else if (s.natt >= 3 && rng.nextDouble() < 0.4) {
      final kuttKr = 200 + rnd(5) * 100; // 200–600
      s.refusjon = max(1500, s.refusjon - kuttKr);
      s.avis = velg(kuttAviser).replaceAll('{p}', kr(kuttKr));
      s.avisType = 'kutt';
      s.antKutt++;
      kutt = kuttKr;
    } else {
      s.avis = velg(roligAviser);
      s.avisType = 'rolig';
    }

    // Prosjektgruppa blir dyrere så lenge den er her.
    if (s.taskforcer > 0) {
      s.taskforceKost = (s.taskforceKost * 1.15).round();
    }
  }

  // 4. Ett oppgjør, ett sted. Boka tømmes så disponibelt() ikke teller
  //    nattens poster to ganger på rapportskjermen.
  final poster = List<Post>.from(s.bok);
  final netto = s.bok.fold(0, (sum, p) => sum + p.belop);
  s.penger += netto;
  s.hist.add(s.penger);
  s.bok.clear();

  return RapportData(
    res: r,
    inngaende: s.inngaende,
    poster: poster,
    netto: netto,
    dPoeng: dPoeng,
    kutt: kutt,
    nyeSyke: nyeSyke,
    nyeSluttet: nyeSluttet,
    konkurs: konkurs,
  );
}
