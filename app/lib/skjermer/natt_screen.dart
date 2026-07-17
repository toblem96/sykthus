import 'dart:async';

import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/material.dart';

import '../spill/game_state.dart';
import '../spill/simulering.dart';
import '../spill/ward_game.dart';
import '../theme.dart';
import '../widgets/felles.dart';
import 'rapport_screen.dart';
import 'slutt_screen.dart';

/// Fase 2: Natten — sengekartet (Flame) og nattloggen spilles av i sanntid.
class NattScreen extends StatefulWidget {
  final GameState s;
  final NattResultat res;
  const NattScreen({super.key, required this.s, required this.res});

  @override
  State<NattScreen> createState() => _NattScreenState();
}

class _NattScreenState extends State<NattScreen> {
  late final WardGame ward;
  final List<NattEvent> logg = [];
  final ScrollController _scroll = ScrollController();

  Timer? timer;
  int klokkeMin = 0;
  int i = 0;
  int fart = 1;
  bool ferdig = false;
  bool tilsyn = false;

  GameState get s => widget.s;
  NattResultat get res => widget.res;

  @override
  void initState() {
    super.initState();
    ward = WardGame(
      antallSenger: res.antall,
      antallPleiere: s.paaVakt().length + s.vikarer,
    );
    timer = Timer.periodic(const Duration(milliseconds: 80), (_) => _tikk(4 * fart));
  }

  @override
  void dispose() {
    timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _kjor(NattEvent e) {
    if (e.seng != null && e.st != null) {
      ward.settSeng(e.seng!, e.st!);
    }
    if (e.txt != null) {
      logg.add(e);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
    if (e.cls == 'alvorlig') {
      s.alvorlige++;
    }
  }

  void _fullfor() {
    timer?.cancel();
    timer = null;
    ferdig = true;
    if (s.alvorlige >= 10) {
      s.alvorlige = 10;
      tilsyn = true;
      logg.add(NattEvent(klokkeMin, txt: 'HELSETILSYNET ER I RESEPSJONEN.', cls: 'sys'));
    }
  }

  void _tikk(int dMin) {
    if (ferdig) return;
    setState(() {
      klokkeMin = (klokkeMin + dMin).clamp(0, nattlengde);
      while (i < res.ev.length && res.ev[i].min <= klokkeMin) {
        _kjor(res.ev[i++]);
        if (s.alvorlige >= 10) {
          _fullfor();
          return;
        }
      }
      if (klokkeMin >= nattlengde) _fullfor();
    });
  }

  void _spol() {
    while (!ferdig && klokkeMin < nattlengde) {
      _tikk(nattlengde);
    }
  }

  void _tilRapport() {
    // Oppgjøret gjøres opp uansett hvordan natta ender — også når
    // Helsetilsynet banker på. Ellers blir boka aldri felt inn i kassa, og
    // sluttskjermen viser en kasse som aldri har flyttet seg.
    final data = morgenOppgjor(s, res);
    if (tilsyn) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SluttScreen(s: s, type: 'tilsyn')),
      );
      return;
    }
    if (data.konkurs) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SluttScreen(s: s, type: 'konkurs')),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => RapportScreen(s: s, data: data)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Topplinje(s: s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Panel(
                      tittel: 'Avdelingen – natt ${s.natt}',
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                            child: Row(
                              children: [
                                Text(kl(klokkeMin),
                                    style: mono.copyWith(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w700,
                                        color: Farger.gronn)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: klokkeMin / nattlengde,
                                      minHeight: 8,
                                      backgroundColor: Farger.morkBakgrunn,
                                      color: Farger.gronnMork,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text('07:00',
                                    style: mono.copyWith(fontSize: 12, color: Farger.dus)),
                              ],
                            ),
                          ),
                          LayoutBuilder(builder: (context, c) {
                            final h = WardGame.anbefaltHoyde(res.antall, c.maxWidth)
                                .clamp(90.0, 260.0);
                            return SizedBox(
                              height: h,
                              child: GameWidget(game: ward),
                            );
                          }),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(12, 6, 12, 10),
                            child: _SengLegende(),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Farger.panel,
                          border: Border.all(color: Farger.linje),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: const BoxDecoration(
                                color: Farger.gronnMork,
                                border:
                                    Border(left: BorderSide(color: Farger.gronn, width: 5)),
                              ),
                              child: const Text('NATTLOGG',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.8,
                                      fontSize: 11.5)),
                            ),
                            Expanded(
                              child: Container(
                                color: Farger.morkBakgrunn,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                child: ListView.builder(
                                  controller: _scroll,
                                  itemCount: logg.length,
                                  itemBuilder: (_, j) => _loggLinje(logg[j]),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (!ferdig)
                Row(
                  children: [
                    SmaKnapp(
                      tekst: fart == 2 ? '▶ Vanlig fart' : '⏩ Dobbel fart',
                      onPressed: () => setState(() => fart = fart == 1 ? 2 : 1),
                    ),
                    const SizedBox(width: 10),
                    SmaKnapp(tekst: 'Spol til morgenen', onPressed: _spol),
                  ],
                )
              else
                PrimarKnapp(
                  tekst: tilsyn ? 'Det banker på døra …' : 'Morgenrapport →',
                  onPressed: _tilRapport,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loggLinje(NattEvent e) {
    final farge = switch (e.cls) {
      'sys' => Farger.dus,
      'penger' => Farger.gul,
      'avvik' => Farger.oransje,
      'alvorlig' => Farger.rod,
      'bra' => Farger.gronn,
      _ => Farger.tekst,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(
              text: '${kl(e.min)}  ',
              style: mono.copyWith(fontSize: 12, color: Farger.dus)),
          TextSpan(
              text: e.txt,
              style: mono.copyWith(
                fontSize: 12,
                color: farge,
                fontWeight: e.cls == 'alvorlig' ? FontWeight.w700 : FontWeight.w400,
                fontStyle: e.cls == 'sys' ? FontStyle.italic : FontStyle.normal,
              )),
        ]),
      ),
    );
  }
}

class _SengLegende extends StatelessWidget {
  const _SengLegende();

  @override
  Widget build(BuildContext context) {
    Widget prikk(Color? fyll, Color kant, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: fyll,
                border: Border.all(color: kant, width: 1.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 5),
            Text(t, style: const TextStyle(fontSize: 11, color: Farger.dus)),
          ],
        );
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      children: [
        prikk(null, Farger.gul, 'venter'),
        prikk(Farger.gronn, Farger.gronn, 'behandlet'),
        prikk(Farger.oransje, Farger.oransje, 'avvik'),
        prikk(Farger.rod, Farger.rod, 'alvorlig avvik'),
      ],
    );
  }
}
