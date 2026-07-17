import 'package:flutter/material.dart';

import '../spill/game_state.dart';
import '../spill/simulering.dart';
import '../theme.dart';
import '../widgets/felles.dart';
import '../widgets/vektor.dart';
import 'plan_screen.dart';

/// Fase 3: Morgenrapporten — kort oppsummering. Oppgjøret er alt beregnet
/// i [morgenOppgjor]; her vises bare det som betyr noe.
class RapportScreen extends StatefulWidget {
  final GameState s;
  final RapportData data;
  const RapportScreen({super.key, required this.s, required this.data});

  @override
  State<RapportScreen> createState() => _RapportScreenState();
}

class _RapportScreenState extends State<RapportScreen> {
  GameState get s => widget.s;
  RapportData get data => widget.data;

  @override
  void initState() {
    super.initState();
    // Morgenens nyhet (kutt / gratulerer / sluttregning) popper opp.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) visAvis(context, s);
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = data.res;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Topplinje(s: s),
              _KasseBanner(penger: s.penger),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _Flis(
                      lbl: 'Resultat natt ${s.natt}',
                      tall: '${data.netto >= 0 ? '+' : '−'}${kr(data.netto.abs())}',
                      farge: data.netto >= 0 ? Farger.gronn : Farger.rod,
                      sub: '${r.behandlet} av ${r.antall} behandlet',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Flis(
                      lbl: 'Poeng',
                      tall: '${data.dPoeng >= 0 ? '+' : ''}${data.dPoeng}',
                      farge: data.dPoeng >= 0 ? Farger.gronn : Farger.rod,
                      sub: '${r.nyeAlvorlige} alv. · ${r.nyeMindre} avvik',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Panel(
                tittel: 'Oppgjør natt ${s.natt}',
                hint: 'alt, denne gangen',
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _linje('Inngikk natta', data.inngaende, Farger.dus),
                      const Divider(color: Farger.linje, height: 14),
                      for (final p in _gruppert(data.poster))
                        _linje(p.tekst, p.belop,
                            p.belop >= 0 ? Farger.gronn : Farger.rod),
                      const Divider(color: Farger.linje, height: 14),
                      _linje('Står igjen', s.penger,
                          s.penger >= 0 ? Farger.gronn : Farger.rod,
                          fet: true),
                      const SizedBox(height: 12),
                      Sparkline(hist: s.hist),
                    ],
                  ),
                ),
              ),
              if (data.nyeSyke.isNotEmpty)
                Panel(
                  tittel: 'Sykemeldt i dag',
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final syk in data.nyeSyke)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Farger.chipBak,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('🤒 $syk',
                                style: const TextStyle(
                                    fontSize: 12.5, color: Farger.chipTekst)),
                          ),
                      ],
                    ),
                  ),
                ),
              if (data.nyeSluttet.isNotEmpty)
                Panel(
                  tittel: 'Sa opp i dag',
                  hint: 'for lav moral',
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final navn in data.nyeSluttet)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Farger.chipBak,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('🚪 $navn sluttet',
                                style: const TextStyle(
                                    fontSize: 12.5, color: Farger.chipTekst)),
                          ),
                      ],
                    ),
                  ),
                ),
              PrimarKnapp(
                tekst: 'Planlegg natt ${s.natt + 1} →',
                onPressed: () {
                  s.natt++;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => PlanScreen(s: s)),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Like poster slås sammen: fire vikarer blir én «Vikarer ×4»-linje.
  /// Rekkefølgen følger første gang gruppa dukket opp i boka.
  List<Post> _gruppert(List<Post> poster) {
    final sum = <String, int>{};
    final ant = <String, int>{};
    for (final p in poster) {
      final n = p.gruppe ?? p.tekst;
      sum[n] = (sum[n] ?? 0) + p.belop;
      ant[n] = (ant[n] ?? 0) + 1;
    }
    return [
      for (final n in sum.keys)
        Post(ant[n]! > 1 ? '$n ×${ant[n]}' : n, sum[n]!),
    ];
  }

  Widget _linje(String tekst, int belop, Color farge, {bool fet = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(tekst,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12.5,
                    color: fet ? Farger.tekst : Farger.dus,
                    fontWeight: fet ? FontWeight.w700 : FontWeight.w400)),
          ),
          const SizedBox(width: 8),
          Text('${belop > 0 ? '+' : ''}${kr(belop)}',
              style: mono.copyWith(
                  fontSize: fet ? 14 : 12.5,
                  fontWeight: fet ? FontWeight.w800 : FontWeight.w400,
                  color: farge)),
        ],
      ),
    );
  }
}

/// Stor, tydelig visning av kassa. `Topplinje` viser `disponibelt()` (kassa +
/// nattens ugjorte bok) på alle skjermer; denne banneren viser det endelige,
/// oppgjorte tallet — `s.penger` slik det står etter at boka er felt inn.
class _KasseBanner extends StatelessWidget {
  final int penger;
  const _KasseBanner({required this.penger});

  @override
  Widget build(BuildContext context) {
    final farge = penger >= 0 ? Farger.gronn : Farger.rod;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: farge.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('💰 KASSE',
              style: mono.copyWith(
                  fontSize: 12, letterSpacing: 1.6, color: Farger.dus, fontWeight: FontWeight.w700)),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(kr(penger),
                  style: mono.copyWith(
                      fontSize: 30, fontWeight: FontWeight.w800, color: farge)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Flis extends StatelessWidget {
  final String lbl, tall, sub;
  final Color farge;
  const _Flis({required this.lbl, required this.tall, required this.farge, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lbl.toUpperCase(),
              style: const TextStyle(
                  fontSize: 10, letterSpacing: 1.4, color: Farger.dus)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(tall,
                style: mono.copyWith(
                    fontSize: 24, fontWeight: FontWeight.w700, color: farge)),
          ),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 11.5, color: Farger.dus)),
        ],
      ),
    );
  }
}
