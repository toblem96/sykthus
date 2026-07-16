import 'package:flutter/material.dart';

import '../spill/game_state.dart';
import '../theme.dart';

/// Topplinja med logo, natt, penger/refusjon, poeng og avviksmåler.
///
/// Når [visPenger] er false (planlegging og natt), skjules kassabeholdningen —
/// du får ikke vite hvor mye du har før morgenrapporten. I stedet vises hvor
/// mye du tjener per pasient, godt synlig.
class Topplinje extends StatelessWidget {
  final GameState s;
  final bool visPenger;
  const Topplinje({super.key, required this.s, this.visPenger = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Logo(),
              const SizedBox(width: 14),
              Text('Natt ', style: mono.copyWith(fontSize: 14)),
              Text('${s.natt}',
                  style: mono.copyWith(
                      fontSize: 14, fontWeight: FontWeight.w700, color: Farger.gul)),
              const SizedBox(width: 14),
              Expanded(
                child: visPenger
                    ? Text('💰 ${kr(s.penger)}',
                        overflow: TextOverflow.ellipsis,
                        style: mono.copyWith(
                            fontSize: 14, fontWeight: FontWeight.w700, color: Farger.gul))
                    : Text('💵 +${kr(s.refusjon)} / pasient',
                        overflow: TextOverflow.ellipsis,
                        style: mono.copyWith(
                            fontSize: 14, fontWeight: FontWeight.w700, color: Farger.gronnLys)),
              ),
              Text('★ ', style: mono.copyWith(fontSize: 14)),
              Text('${s.poeng}',
                  style: mono.copyWith(
                      fontSize: 14, fontWeight: FontWeight.w700, color: Farger.gronn)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('AVVIK',
                  style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      color: Farger.dus,
                      fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              for (var i = 0; i < 10; i++)
                Container(
                  width: 15,
                  height: 15,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: i < s.alvorlige ? Farger.rod : Colors.transparent,
                    border: Border.all(
                        color: i < s.alvorlige ? Farger.rod : Farger.dus, width: 1.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: const BoxDecoration(
        color: Farger.gronnMork,
        border: Border(left: BorderSide(color: Farger.gronn, width: 5)),
        borderRadius: BorderRadius.horizontal(right: Radius.circular(3)),
      ),
      child: const Text('SYKTHUS',
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.5,
              fontSize: 13)),
    );
  }
}

/// Panel med grønt «skilt» som overskrift, som i prototypen.
class Panel extends StatelessWidget {
  final String tittel;
  final String? hint;
  final Widget child;
  const Panel({super.key, required this.tittel, this.hint, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: const BoxDecoration(
              color: Farger.gronnMork,
              border: Border(left: BorderSide(color: Farger.gronn, width: 5)),
              borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(tittel.toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                          fontSize: 11.5)),
                ),
                if (hint != null)
                  Text(hint!,
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: .8), fontSize: 10.5)),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Primærknapp — grønn, rop-caps, hele bredden.
class PrimarKnapp extends StatelessWidget {
  final String tekst;
  final VoidCallback onPressed;
  const PrimarKnapp({super.key, required this.tekst, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Farger.gronn,
          foregroundColor: Farger.morkTekst,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
          textStyle: const TextStyle(
              fontWeight: FontWeight.w800, letterSpacing: 1.2, fontSize: 15),
        ),
        onPressed: onPressed,
        child: Text(tekst.toUpperCase()),
      ),
    );
  }
}

/// Liten sekundærknapp i prototypens stil.
class SmaKnapp extends StatelessWidget {
  final String tekst;
  final VoidCallback? onPressed;
  final bool fare;
  const SmaKnapp({super.key, required this.tekst, this.onPressed, this.fare = false});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: fare ? Farger.chipTekst : Farger.tekst,
        backgroundColor: Farger.panel2,
        side: BorderSide(color: fare ? const Color(0xFF5A3B35) : Farger.linje),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        minimumSize: const Size(0, 34),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
        textStyle: const TextStyle(fontSize: 13),
      ),
      onPressed: onPressed,
      child: Text(tekst),
    );
  }
}

/// «NTB»-avisstripe.
class Avis extends StatelessWidget {
  final String kilde;
  final String tekst;
  const Avis({super.key, required this.kilde, required this.tekst});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: Farger.morkBakgrunn,
        border: Border(
          left: BorderSide(color: Farger.gul, width: 5),
          top: BorderSide(color: Farger.linje),
          right: BorderSide(color: Farger.linje),
          bottom: BorderSide(color: Farger.linje),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kilde.toUpperCase(),
              style: const TextStyle(
                  color: Farger.gul,
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(tekst, style: const TextStyle(fontSize: 13.5)),
        ],
      ),
    );
  }
}

/// Felles «kort» for alle pop-ups: avrundet panel med en fin topp-stripe,
/// en kilde-etikett med prikk, en tynn skillelinje og innholdet under.
class _Dialogkort extends StatelessWidget {
  final String kilde;
  final Color aksent;
  final List<Widget> barn;
  const _Dialogkort({required this.kilde, required this.aksent, required this.barn});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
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
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(color: aksent, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(kilde.toUpperCase(),
                                style: TextStyle(
                                    color: aksent,
                                    fontSize: 10.5,
                                    letterSpacing: 1.8,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(height: 1, color: Farger.linje),
                      const SizedBox(height: 14),
                      ...barn,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Enkel melding til spilleren, med ett «OK».
Future<void> visMelding(
  BuildContext context, {
  required String kilde,
  required String tekst,
  Color aksent = Farger.gul,
  String knapp = 'OK',
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: .74),
    builder: (ctx) => _Dialogkort(
      kilde: kilde,
      aksent: aksent,
      barn: [
        Text(tekst,
            style: const TextStyle(fontSize: 15, height: 1.5, color: Farger.tekst)),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerRight,
          child: SmaKnapp(tekst: knapp, onPressed: () => Navigator.of(ctx).pop()),
        ),
      ],
    ),
  );
}

/// Viser morgenens avis som pop-up og tømmer den. Rolige netter forstyrrer
/// ikke — bare faktiske hendelser popper opp.
Future<void> visAvis(BuildContext context, GameState s) async {
  final type = s.avisType;
  final tekst = s.avis;
  s.avis = null;
  s.avisType = null;
  if (tekst == null || type == null || type == 'rolig') return;
  final (kilde, aksent) = switch (type) {
    'kutt' || 'brag' => ('NTB · pengenytt', Farger.rod),
    'sluttregning' => ('Prosjektgruppa · faktura', Farger.rod),
    'gratulerer' => ('🎉 Gratulerer!', Farger.gronn),
    _ => ('NTB · morgennytt', Farger.gronn),
  };
  await visMelding(context, kilde: kilde, tekst: tekst, aksent: aksent);
}
