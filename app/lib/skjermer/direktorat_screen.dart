import 'package:flutter/material.dart';

import '../spill/game_state.dart';
import '../spill/meta.dart';
import '../theme.dart';
import '../widgets/felles.dart';
import 'intro_screen.dart';
import 'plan_screen.dart';

/// Mellom løpene: Direktoratet. Her veksler du omdømme (pasienter du reddet)
/// i «forbedringer». Noen virker. Noen er ren fasade. Katalogen sier det ikke.
class DirektoratScreen extends StatefulWidget {
  const DirektoratScreen({super.key});

  @override
  State<DirektoratScreen> createState() => _DirektoratScreenState();
}

class _DirektoratScreenState extends State<DirektoratScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Text('DIREKTORATET',
                      style: mono.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          color: Farger.tekst)),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text('— innkjøp og forbedring —',
                      style: mono.copyWith(color: Farger.dus, fontSize: 12)),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Farger.panel,
                    border: Border.all(color: Farger.linje),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Omdømme',
                          style: mono.copyWith(fontSize: 13, color: Farger.dus)),
                      Text('${meta.omdomme}',
                          style: mono.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Farger.gronn)),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Ett omdømme per pasient du reddet. Brukes her. Katalogen lover '
                    'mye; hva du faktisk fikk, ser du først etter kjøp.',
                    style: const TextStyle(fontSize: 12.5, color: Farger.dus),
                  ),
                ),
                const SizedBox(height: 16),
                for (final o in oppgraderinger) _kort(o),
                const SizedBox(height: 12),
                PrimarKnapp(
                  tekst: 'Ny vakt, samme kaos →',
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => PlanScreen(s: GameState())),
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
    );
  }

  Widget _kort(Oppgradering o) {
    final eid = meta.har(o.id);
    final harRaad = meta.omdomme >= o.pris;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: eid ? Farger.gronnMork : Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(o.navn,
                    style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: eid ? Farger.dus : Farger.tekst)),
              ),
              if (eid)
                Text('✓ eid',
                    style: mono.copyWith(fontSize: 12.5, color: Farger.gronn))
              else
                Text('${o.pris}',
                    style: mono.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: harRaad ? Farger.gul : Farger.dus)),
            ],
          ),
          const SizedBox(height: 5),
          Text(eid ? o.fasit : o.lovnad,
              style: TextStyle(
                  fontSize: 13,
                  fontStyle: eid ? FontStyle.italic : FontStyle.normal,
                  color: Farger.dus)),
          if (!eid) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: SmaKnapp(
                tekst: harRaad ? 'Kjøp' : 'For dyrt',
                onPressed: harRaad
                    ? () async {
                        await meta.kjop(o);
                        if (mounted) setState(() {});
                      }
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
