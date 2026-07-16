import 'package:flutter/material.dart';

import '../spill/game_state.dart';
import '../spill/meta.dart';
import '../theme.dart';
import '../widgets/felles.dart';
import 'direktorat_screen.dart';
import 'intro_screen.dart';

/// Slutten: Helsetilsynet stenger, eller kassa er tom.
class SluttScreen extends StatefulWidget {
  final GameState s;
  final String type; // tilsyn | konkurs
  const SluttScreen({super.key, required this.s, required this.type});

  @override
  State<SluttScreen> createState() => _SluttScreenState();
}

class _SluttScreenState extends State<SluttScreen> {
  int rekord = 0;
  int tjentOmdomme = 0;

  @override
  void initState() {
    super.initState();
    _avslutt();
  }

  Future<void> _avslutt() async {
    tjentOmdomme = widget.s.behandletTotalt;
    await meta.avsluttLop(widget.s.natt, widget.s.behandletTotalt);
    if (mounted) setState(() => rekord = meta.rekord);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final tilsyn = widget.type == 'tilsyn';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 5,
                          color: Colors.white,
                          height: 1.05),
                      children: [
                        TextSpan(text: 'VAKTA'),
                        TextSpan(text: ' ER OVER', style: TextStyle(color: Farger.gronn)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Lysror(),
                  const SizedBox(height: 20),
                  Text(
                    tilsyn ? 'Helsetilsynet har stengt avdelingen.' : 'Konkurs.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700, color: Farger.rod),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tilsyn
                        ? 'Du forfremmes – som tradisjonen tilsier – til direktoratet. Dobbel lønn, null pasienter.'
                        : 'Driften er outsourcet til McKinstein & Døl. Taskforcen overlever. Selvfølgelig.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14.5),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                          child: _fl('Netter', '${s.natt}', 'rekord: $rekord', Farger.tekst)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _fl('Pasienter', '${s.behandletTotalt}',
                              '${s.mindre} mindre avvik', Farger.gronn)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _fl('Poeng', '${s.poeng}', 'kasse: ${kr(s.penger)}',
                              s.poeng >= 0 ? Farger.gronn : Farger.rod)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: Farger.panel,
                      border: Border.all(color: Farger.gronnMork),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '+$tjentOmdomme omdømme til Direktoratet · totalt ${meta.omdomme}',
                      textAlign: TextAlign.center,
                      style: mono.copyWith(fontSize: 13, color: Farger.gronn),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Sannheten(s: s),
                  const SizedBox(height: 14),
                  PrimarKnapp(
                    tekst: 'Til Direktoratet →',
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const DirektoratScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const IntroScreen()),
                      );
                    },
                    child: const Text('Til forsiden',
                        style: TextStyle(color: Farger.dus, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fl(String lbl, String tall, String sub, Color farge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Text(lbl.toUpperCase(),
              style: const TextStyle(fontSize: 9.5, letterSpacing: 1.2, color: Farger.dus)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(tall,
                style:
                    mono.copyWith(fontSize: 22, fontWeight: FontWeight.w700, color: farge)),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(sub, style: const TextStyle(fontSize: 10.5, color: Farger.dus)),
          ),
        ],
      ),
    );
  }
}

/// #13 «Sannheten til slutt»: ikke skryt, bare tørre tall om hva løpet var.
class _Sannheten extends StatelessWidget {
  final GameState s;
  const _Sannheten({required this.s});

  @override
  Widget build(BuildContext context) {
    final linjer = <String>[
      'Du reddet ${s.behandletTotalt}. Du husker ingen av dem.',
      'Staten kuttet ${s.antKutt} ${s.antKutt == 1 ? 'gang' : 'ganger'}.',
      'Du signerte ${s.antSkjema} skjema. Ingen av dem hjalp noen.',
      if (s.taskforceKommet)
        'Prosjektgruppa kom «for å hjelpe». Regningen kom også.'
      else
        'Prosjektgruppa rakk aldri fram. Det var flaks.',
      'Sluttmoral blant folka: ${s.moral} %.',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
      decoration: BoxDecoration(
        color: Farger.morkBakgrunn,
        border: Border.all(color: Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SANNHETEN',
              style: mono.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 2,
                  color: Farger.dus,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final l in linjer)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('· $l',
                  style: mono.copyWith(fontSize: 12, height: 1.35, color: Farger.tekst)),
            ),
        ],
      ),
    );
  }
}
