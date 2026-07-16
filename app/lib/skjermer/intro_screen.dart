import 'package:flutter/material.dart';

import '../spill/game_state.dart';
import '../spill/meta.dart';
import '../theme.dart';
import '../widgets/felles.dart';
import 'direktorat_screen.dart';
import 'plan_screen.dart';

class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      style: TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6,
                          color: Colors.white,
                          height: 1),
                      children: [
                        TextSpan(text: 'SYK'),
                        TextSpan(text: 'THUS', style: TextStyle(color: Farger.gronn)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('— nattvaktsimulator —',
                      style: mono.copyWith(color: Farger.dus, fontSize: 13)),
                  const SizedBox(height: 20),
                  const Lysror(),
                  const SizedBox(height: 22),
                  const _Punkt('🌙', 'Bemann kvelden mot klokka. Natten går av seg selv.'),
                  const _Punkt('💸', 'Går det for bra, kutter staten. Går det galt, kommer taskforcen.'),
                  const _Punkt('⚠️', '10 alvorlige avvik → Helsetilsynet stenger.'),
                  const SizedBox(height: 28),
                  PrimarKnapp(
                    tekst: 'Ta på deg vesten →',
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => PlanScreen(s: GameState())),
                      );
                    },
                  ),
                  if (meta.omdomme > 0 || meta.kjopte.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const DirektoratScreen()),
                        );
                      },
                      child: Text('Direktoratet · ${meta.omdomme} omdømme',
                          style: const TextStyle(color: Farger.dus, fontSize: 13)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Det blafrende lysrøret fra intro-skjermen, tegnet med gradient og glød.
class Lysror extends StatelessWidget {
  const Lysror({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(colors: [
          Colors.transparent,
          const Color(0xFFDCFFE0).withValues(alpha: .09),
          const Color(0xFFDCFFE0).withValues(alpha: .37),
          const Color(0xFFDCFFE0).withValues(alpha: .09),
          Colors.transparent,
        ], stops: const [0, .15, .5, .85, 1]),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB8FFD0).withValues(alpha: .11),
            blurRadius: 24,
            spreadRadius: 4,
          ),
        ],
      ),
    );
  }
}

class _Punkt extends StatelessWidget {
  final String ikon;
  final String tekst;
  const _Punkt(this.ikon, this.tekst);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Farger.linje, width: 1)),
      ),
      child: Row(
        children: [
          SizedBox(width: 40, child: Text(ikon, style: const TextStyle(fontSize: 22))),
          const SizedBox(width: 10),
          Expanded(child: Text(tekst, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }
}
