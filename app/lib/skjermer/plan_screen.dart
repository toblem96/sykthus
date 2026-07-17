import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../spill/beslutninger.dart';
import '../spill/game_state.dart';
import '../spill/meta.dart';
import '../spill/simulering.dart';
import '../tekster.dart';
import '../theme.dart';
import '../widgets/felles.dart';
import '../widgets/vektor.dart';
import 'natt_screen.dart';

/// Fase 1: VAKTBØRSEN — kvelden som spill.
///
/// Klokka går i sanntid fram mot 23:00. Du bemanner ved å ringe inn vikarer
/// fra en «børs» der prisen stiger for hvert minutt og nabosykehusene napper
/// folk foran nesa på deg. Skjemaveldet avbryter, «det går bra»-måleren frister,
/// og dagvakta Turid lærer deg loopen første natt.
class PlanScreen extends StatefulWidget {
  final GameState s;
  const PlanScreen({super.key, required this.s});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

/// Ett tilbud på børsen akkurat nå.
class _Tilbud {
  final int id;
  final String kind; // vikar | gata
  final String navn;
  final String flavor;
  double pris;
  final double stigning; // kr per spillminutt
  _Tilbud(this.id, this.kind, this.navn, this.flavor, this.pris, this.stigning);
}

class _PlanScreenState extends State<PlanScreen> {
  GameState get s => widget.s;

  // Kvelden varer fra 22:41 til 23:00 = 19 spillminutter, spilt av på ~30 sek.
  static const double slutt = 19.0;
  static const double dtMin = 0.16;

  Timer? timer;
  double klokke = 0;
  bool paused = false;
  bool ferdig = false;
  bool advartSlutt = false;

  final List<_Tilbud> tilbud = [];
  int _nesteId = 0;

  // Avbrudd i børsen: skjema, kaffe, kurs eller prosjektforslag. Alle har
  // 2 sekunder — klokka går imens, og alt du gjør (eller lar gå) påvirker
  // spillet. Selve effektene bor i beslutninger.dart.
  Avbrudd? avbrudd;
  double avbruddTid = 0;
  static const double avbruddLengde = 2.0;
  double nesteSkjema = 4.5;
  double nesteTilbud = 5.5;
  final Set<String> vistTilbud = {};

  String? borsMelding;
  double borsMeldingTid = -99;

  @override
  void initState() {
    super.initState();
    s.nyKveld();
    for (var i = 0; i < 3; i++) {
      _spawn(tvingVikar: i < 2);
    }
    final visOnboarding = s.natt == 1 && !meta.harSettIntro;
    paused = visOnboarding;
    timer = Timer.periodic(const Duration(milliseconds: 250), _tikk);
    if (visOnboarding) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _kjorOnboarding());
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  int _rund(num n) => (n / 500).round() * 500;

  void _spawn({bool tvingVikar = false}) {
    if (tvingVikar || rng.nextDouble() < 0.72) {
      final v = velg(borsVikarer);
      tilbud.add(_Tilbud(_nesteId++, 'vikar', v.$1, v.$2,
          s.vikarPris().toDouble() + rnd(5) * 500, 300 + rnd(3) * 100));
    } else {
      tilbud.add(_Tilbud(
          _nesteId++, 'gata', velg(gatenavn), 'høy risiko', 2000, 0));
    }
  }

  void _reisSkjema() {
    nesteSkjema = klokke + 6 + rnd(4);
    _reis(byggAvbrudd('skjema', s));
  }

  /// Reiser et av tilbudene (kaffe/kurs/prosjekt) som passer akkurat nå,
  /// maks én av hver per kveld.
  void _reisTilbud() {
    nesteTilbud = klokke + 7 + rnd(3);
    final pool = ledigeTilbud(s, vistTilbud);
    if (pool.isEmpty) return;
    final id = pool[rnd(pool.length)];
    vistTilbud.add(id);
    _reis(byggAvbrudd(id, s));
  }

  void _reis(Avbrudd a) {
    avbrudd = a;
    avbruddTid = avbruddLengde;
    HapticFeedback.mediumImpact();
  }

  void _flash(String melding) {
    borsMelding = melding;
    borsMeldingTid = klokke;
  }

  /// Spilleren trykte på en knapp. Effekten ligger i valget selv — skjermen
  /// gjør bare som den får beskjed om, og viser hva det kostet.
  void _svar(Valg v) {
    HapticFeedback.selectionClick();
    setState(() {
      _flash(v.gjor(s).melding);
      avbrudd = null;
    });
  }

  /// Fargen på vinduet er det eneste avbruddet ikke bestemmer selv.
  Color _aksent(String id) => switch (id) {
        'kaffe' => Farger.gronn,
        'kurs' => Farger.gronnLys,
        'prosjekt' => Farger.rod,
        _ => Farger.gul,
      };

  void _ansettSykepleier() {
    HapticFeedback.selectionClick();
    final ledig = navnListe.where((n) => !s.ansatte.any((a) => a.navn == n)).toList();
    final navn = ledig.isNotEmpty ? ledig.first : 'Nyansatt ${s.ansatte.length + 1}';
    setState(() {
      s.ansatte.add(Ansatt(navn));
      s.bok.add(Post('Ansettelse — $navn', -400000));
      s.moral = (s.moral + 8).clamp(0, 100);
      _flash('$navn ansatt fast (−400 000).');
    });
  }

  void _ring(_Tilbud t) {
    if (avbrudd != null || ferdig) return;
    HapticFeedback.selectionClick();
    final pris = _rund(t.pris);
    setState(() {
      if (t.kind == 'vikar') {
        s.vikarer++;
        s.bok.add(Post('Vikar «${t.navn}»', -pris, gruppe: 'Vikarer'));
      } else {
        s.gatefolk++;
        s.bok.add(Post('${t.navn} (fra gata)', -pris, gruppe: 'Fra gata'));
      }
      tilbud.removeWhere((o) => o.id == t.id);
      klokke = (klokke + 0.8).clamp(0, slutt); // en telefon tar tid
    });
    if (tilbud.length < 3) _spawn();
  }

  void _tikk(Timer _) {
    if (ferdig || paused) return;
    klokke += dtMin;
    // Prisene stiger også mens du grubler på et avbrudd — det koster å nøle.
    for (final t in tilbud) {
      t.pris += t.stigning * dtMin;
    }
    if (avbrudd != null) {
      avbruddTid -= 0.25; // ett tikk = 250 ms
      if (avbruddTid <= 0) {
        // Tida rant ut. Det koster alltid noe — hva, bestemmer avbruddet selv.
        _flash(avbrudd!.ignorer(s).melding);
        avbrudd = null;
      }
    } else {
      // Nabosykehus napper en vikar
      if (tilbud.length > 2 && rng.nextDouble() < 0.006) {
        final ofr = tilbud.removeAt(rnd(tilbud.length));
        _flash('${ofr.navn}: ${velg(borsRov)}');
      }
      if (tilbud.length < 4 && rng.nextDouble() < 0.05) _spawn();
      if (klokke >= nesteSkjema && klokke < slutt - 1) {
        _reisSkjema();
      } else if (klokke >= nesteTilbud && klokke < slutt - 1.5) {
        _reisTilbud();
      }
    }
    if (borsMelding != null && klokke - borsMeldingTid > 1.6) borsMelding = null;
    if (!advartSlutt && klokke >= slutt - 3) {
      advartSlutt = true;
      HapticFeedback.mediumImpact();
    }
    if (klokke >= slutt) {
      _start();
      return;
    }
    if (mounted) setState(() {});
  }

  void _start() {
    if (ferdig) return;
    ferdig = true;
    timer?.cancel();
    HapticFeedback.heavyImpact();
    final res = simulerNatt(s);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => NattScreen(s: s, res: res)),
    );
  }

  Future<void> _kjorOnboarding() async {
    for (final (kilde, tekst) in onboarding) {
      if (!mounted) return;
      await visMelding(context,
          kilde: kilde, tekst: tekst, aksent: Farger.gronn, knapp: 'Neste →');
    }
    await meta.settIntroSett();
    if (mounted) setState(() => paused = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Topplinje(s: s, visPenger: false),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _klokkePanel(),
                          _kapTiles(),
                          _garBraPanel(),
                          _borsPanel(),
                          if (s.taskforcer > 0) _prosjektPanel(),
                          _egneFolkPanel(),
                          _kostnadFot(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PrimarKnapp(tekst: 'Start vakta nå →', onPressed: _start),
                ],
              ),
            ),
            if (avbrudd != null) _avbruddOverlay(),
          ],
        ),
      ),
    );
  }

  // ---- tydelig kapasitet vs. forventet ----
  Widget _kapTiles() {
    final pas = s.forventetPasienter();
    final kap = s.kapasitet();
    final ok = kap >= pas;
    final farge = ok ? Farger.gronn : (kap >= pas * 0.75 ? Farger.gul : Farger.rod);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: _statFlis('FORVENTET I NATT', '~$pas', '± 4 — anslaget lyver litt', Farger.gul),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _statFlis('DIN KAPASITET', '$kap',
                ok ? 'holder — så vidt' : 'for lite · folk må vente', farge),
          ),
        ],
      ),
    );
  }

  Widget _statFlis(String lbl, String tall, String sub, Color farge) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lbl,
              style: const TextStyle(fontSize: 9.5, letterSpacing: 1.3, color: Farger.dus)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(tall,
                style: mono.copyWith(fontSize: 26, fontWeight: FontWeight.w700, color: farge)),
          ),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 10.5, color: Farger.dus)),
        ],
      ),
    );
  }

  // ---- klokke / nedtelling ----
  String _klokkeStr() {
    final tot = 22 * 60 + 41 + klokke.floor();
    final h = (tot ~/ 60) % 24;
    final m = tot % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  Widget _klokkePanel() {
    final igjen = (slutt - klokke).ceil().clamp(0, 19);
    final naerSlutt = igjen <= 4;
    final klokkeFarge = naerSlutt ? Farger.rod : Farger.gul;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: naerSlutt ? Farger.rod : Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_klokkeStr(),
                  style: mono.copyWith(
                      fontSize: 34, fontWeight: FontWeight.w700, color: klokkeFarge, height: 1)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  igjen <= 0
                      ? 'Dagvakta er borte. Natta starter.'
                      : '$igjen min til dagvakta stikker',
                  style: TextStyle(
                      fontSize: 12.5, color: naerSlutt ? Farger.oransje : Farger.dus),
                ),
              ),
              Text('23:00', style: mono.copyWith(fontSize: 12, color: Farger.dus)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (klokke / slutt).clamp(0, 1),
              minHeight: 6,
              backgroundColor: Farger.morkBakgrunn,
              color: naerSlutt ? Farger.rod : Farger.gronn,
            ),
          ),
        ],
      ),
    );
  }

  // ---- #1 «det går bra»-måler ----
  Widget _garBraPanel() {
    final v = s.garBra;
    final farge = v >= 80
        ? Farger.rod
        : v >= 55
            ? Farger.gul
            : Farger.gronn;
    return Panel(
      tittel: '«Det går bra»-måler',
      hint: 'grønt er farlig',
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth;
              return SizedBox(
                height: 14,
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Farger.morkBakgrunn,
                        border: Border.all(color: Farger.linje),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      width: w * 0.2,
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border(left: BorderSide(color: Farger.rod, width: 1)),
                          color: Farger.rod.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: (w * v / 100).clamp(0, w),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: [Farger.gronnMork, farge]),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$v% — trygt',
                    style: mono.copyWith(fontSize: 11, color: Farger.dus)),
                Text('staten kutter ►',
                    style: mono.copyWith(fontSize: 11, color: Farger.rod)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---- vikarbørsen ----
  Widget _borsPanel() {
    return Panel(
      tittel: 'Vikarbørsen — ledige nå',
      hint: '${tilbud.length} tilbud',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
        child: Column(
          children: [
            if (borsMelding != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                color: Farger.morkBakgrunn,
                child: Text('✗ $borsMelding',
                    style: mono.copyWith(fontSize: 11, color: Farger.rod)),
              ),
            if (tilbud.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text('Byrået leter … vent litt.',
                    style: mono.copyWith(fontSize: 12, color: Farger.dus)),
              ),
            for (var i = 0; i < tilbud.length; i++) _borsRad(tilbud[i], i == tilbud.length - 1),
          ],
        ),
      ),
    );
  }

  Widget _borsRad(_Tilbud t, bool siste) {
    final vikar = t.kind == 'vikar';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: siste
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: Farger.linje))),
      child: Row(
        children: [
          Text(vikar ? '🚕' : '🧢', style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(vikar ? 'Vikar «${t.navn}»' : t.navn,
                    style: const TextStyle(fontSize: 13.5)),
                Text(t.flavor,
                    style: const TextStyle(fontSize: 11, color: Farger.dus)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(kr(_rund(t.pris)),
                  style: mono.copyWith(fontSize: 12.5, color: Farger.gul)),
              if (t.stigning > 0)
                Text('+${_rund(t.stigning)}/min',
                    style: mono.copyWith(fontSize: 9.5, color: Farger.rod)),
            ],
          ),
          const SizedBox(width: 10),
          SmaKnapp(tekst: 'Ring', onPressed: () => _ring(t)),
        ],
      ),
    );
  }

  // ---- prosjektgruppa: kostnaden tydelig fram ----
  Widget _prosjektPanel() {
    final kost = s.taskforceKost * s.taskforcer;
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: Farger.rod.withValues(alpha: 0.55)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          const Text('📊', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Prosjektgruppa ×${s.taskforcer}',
                    style: mono.copyWith(
                        fontSize: 14, fontWeight: FontWeight.w700, color: Farger.rod)),
                const Text('Kom for å «hjelpe». Effektiviserer ingenting.',
                    style: TextStyle(fontSize: 11.5, color: Farger.dus)),
                const Text('Drar først etter 3 netter uten alvorlige avvik.',
                    style: TextStyle(fontSize: 11, color: Farger.dus)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('−${kr(kost)}',
              style: mono.copyWith(
                  fontSize: 14, fontWeight: FontWeight.w700, color: Farger.rod)),
        ],
      ),
    );
  }

  // ---- egne folk: ⚡ og kaffe + kapasitet ----
  Widget _egneFolkPanel() {
    final pas = s.forventetPasienter();
    final kap = s.kapasitet();
    final domFarge = kap >= pas
        ? Farger.gronn
        : (kap >= pas * 0.75 ? Farger.gul : Farger.rod);
    final dom = kap >= pas
        ? 'Dette kan faktisk gå. Mistenkelig.'
        : kap >= pas * 0.75
            ? 'Stramt. Noen kommer til å vente.'
            : 'Dette går galt. Spørsmålet er hvor galt.';
    final harMaskin = meta.har('kaffemaskin');
    return Panel(
      tittel: 'Egne folk',
      hint: '⚡ = dobbel fart, egen risiko',
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            for (var i = 0; i < s.ansatte.length; i++) _pleierRad(i),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('🩺', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Ansett fast sykepleier',
                          style: TextStyle(fontSize: 12.5)),
                      Text('Staten «tillater» det. +4 kapasitet, for alltid. 400 000 kr.',
                          style: const TextStyle(fontSize: 10.5, color: Farger.dus)),
                    ],
                  ),
                ),
                SmaKnapp(tekst: 'Ansett', onPressed: _ansettSykepleier),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('☕', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    harMaskin ? 'Egen kaffemaskin — alltid på' : 'Skikkelig kaffe (1 200 kr)',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                SmaKnapp(
                  tekst: harMaskin
                      ? '✓ Fast'
                      : (s.kaffe ? '✓ Bestilt' : 'Bestill'),
                  onPressed: harMaskin ? null : () => setState(() => s.kaffe = !s.kaffe),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _lonnRad(),
            const SizedBox(height: 10),
            _moralBar(),
            const SizedBox(height: 12),
            Kapasitetsbar(grupper: s.grupper(), behov: pas),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Kapasitet $kap av ~$pas · $dom',
                  style: mono.copyWith(fontSize: 12, color: domFarge)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pleierRad(int i) {
    final a = s.ansatte[i];
    final syk = a.status == 'sykemeldt';
    final sub = syk ? 'sykemeldt · ${a.sykIgjen} n.' : a.status;
    return Opacity(
      opacity: syk ? 0.45 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Farger.panel2,
          border: Border.all(color: Farger.linje),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            PleierFigur(status: syk ? 'syk' : a.status, amf: a.amf),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.navn, style: const TextStyle(fontSize: 13.5)),
                  Text(sub, style: const TextStyle(fontSize: 10.5, color: Farger.dus)),
                ],
              ),
            ),
            if (!syk)
              Row(
                children: [
                  Opacity(
                    opacity: a.amf ? 1 : 0.4,
                    child: const Text('⚡', style: TextStyle(fontSize: 15)),
                  ),
                  Checkbox(
                    value: a.amf,
                    activeColor: Farger.rod,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => setState(() => a.amf = v ?? false),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ---- lønn: kutt for å spare, men moralen faller ----
  Widget _lonnRad() {
    final lav = s.lonn < lonnNormal;
    return Row(
      children: [
        const Text('💵', style: TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lønn/pleier: ${kr(s.lonn)}',
                  style: mono.copyWith(
                      fontSize: 12.5, color: lav ? Farger.oransje : Farger.tekst)),
              Text(lav ? 'Lav lønn → moralen faller, folk kan si opp.' : 'per pleier, per natt',
                  style: const TextStyle(fontSize: 10.5, color: Farger.dus)),
            ],
          ),
        ),
        _lonnKnapp('−', () {
          setState(() => s.lonn = (s.lonn - 500).clamp(lonnMin, lonnMaks));
        }),
        const SizedBox(width: 4),
        _lonnKnapp('+', () {
          setState(() => s.lonn = (s.lonn + 500).clamp(lonnMin, lonnMaks));
        }),
      ],
    );
  }

  Widget _lonnKnapp(String t, VoidCallback onTap) {
    return SizedBox(
      width: 34,
      height: 34,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: Farger.panel2,
          side: const BorderSide(color: Farger.linje),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
        ),
        onPressed: onTap,
        child: Text(t,
            style: const TextStyle(
                color: Farger.tekst, fontWeight: FontWeight.w700, fontSize: 15)),
      ),
    );
  }

  // ---- moral-bar ----
  Widget _moralBar() {
    final v = s.moral;
    final farge = v < 30
        ? Farger.rod
        : v < 55
            ? Farger.gul
            : Farger.gronn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('MORAL',
                style: TextStyle(
                    fontSize: 10, letterSpacing: 1.5, color: Farger.dus, fontWeight: FontWeight.w600)),
            Text('$v%', style: mono.copyWith(fontSize: 11, color: farge)),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: v / 100,
            minHeight: 9,
            backgroundColor: Farger.morkBakgrunn,
            color: farge,
          ),
        ),
      ],
    );
  }

  // ---- kostnadsfot ----
  Widget _kostnadFot() {
    final k = s.nattKostnader();
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Kostnad i natt',
              style: const TextStyle(fontSize: 12.5, color: Farger.dus)),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text('−${kr(k.sum)}',
                  style: mono.copyWith(
                      fontSize: 15, fontWeight: FontWeight.w700, color: Farger.rod)),
            ),
          ),
        ],
      ),
    );
  }

  // ---- avbrudd-overlay: skjema/kaffe/kurs/prosjekt, 2 sek å bestemme seg ----
  Widget _avbruddOverlay() {
    final a = avbrudd!;
    final aksent = _aksent(a.id);
    final frac = (avbruddTid / avbruddLengde).clamp(0.0, 1.0);
    final knapper = [
      for (final v in a.valg)
        SmaKnapp(tekst: v.tekst, fare: v.fare, onPressed: () => _svar(v)),
    ];

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.8),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              decoration: BoxDecoration(
                color: Farger.panel,
                border: Border.all(color: Farger.linje),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(height: 4, color: aksent),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(a.stempel,
                                  style: TextStyle(
                                      color: aksent,
                                      fontSize: 10.5,
                                      letterSpacing: 1.6,
                                      fontWeight: FontWeight.w700)),
                            ),
                            Text('${avbruddTid.clamp(0, avbruddLengde).ceil()} s',
                                style: mono.copyWith(
                                    color: Farger.rod, fontSize: 14, fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: frac,
                            minHeight: 5,
                            backgroundColor: Farger.morkBakgrunn,
                            color: Farger.rod,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(a.tittel,
                            style: const TextStyle(
                                fontSize: 16.5, fontWeight: FontWeight.w700, color: Farger.tekst)),
                        const SizedBox(height: 6),
                        Text(a.tekst,
                            style: const TextStyle(fontSize: 13.5, height: 1.4, color: Farger.dus)),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 10,
                          runSpacing: 8,
                          children: knapper,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
