import 'dart:math';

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
    final maks = max(max(data.inntekt, data.utgifter + data.rente), 1);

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
                tittel: 'Økonomi',
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _okBar('Inntekt', data.inntekt, maks, Farger.gronn,
                          '+${kr(data.inntekt)}'),
                      const SizedBox(height: 7),
                      _okBar('Utgifter', data.utgifter + data.rente, maks, Farger.rod,
                          '−${kr(data.utgifter + data.rente)}'),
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

  Widget _okBar(String lbl, int verdi, int maks, Color farge, String tekst) {
    return Row(
      children: [
        SizedBox(width: 64, child: Text(lbl, style: const TextStyle(fontSize: 13))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: verdi / maks,
              minHeight: 16,
              backgroundColor: Farger.morkBakgrunn,
              color: farge,
            ),
          ),
        ),
        SizedBox(
          width: 100,
          child: Text(tekst,
              textAlign: TextAlign.right,
              style: mono.copyWith(fontSize: 12, color: farge)),
        ),
      ],
    );
  }
}

/// Stor, tydelig visning av kassa — pengene ser du BARE her, i morgenrapporten.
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
