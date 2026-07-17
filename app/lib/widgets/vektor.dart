import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Bunnbaren: kapasitet mot forventning, låst nederst på Vaktbørsen.
///
/// Grønt er egne folk, rødt er alt du har skaffet deg, gult merke er
/// pasientene som ventes. Sporet skaleres til det største av kapasitet og
/// behov, så det tomme feltet mellom rød ende og merket *er* pasientene ingen
/// tar imot — spilleren skal slippe å regne det ut selv mens klokka går.
class Bunnbar extends StatelessWidget {
  final int gronn, rod, behov;
  const Bunnbar({super.key, required this.gronn, required this.rod, required this.behov});

  @override
  Widget build(BuildContext context) {
    final kap = gronn + rod;
    final mangel = behov - kap;
    final (dom, domFarge) = mangel > 0
        ? ('$mangel uten pleier', Farger.rod)
        : mangel == 0
            ? ('akkurat nok — så vidt', Farger.gronn)
            : ('${-mangel} i overkant — og dyrt', Farger.gul);

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 8),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Farger.panel,
        border: Border.all(color: mangel > 0 ? Farger.rod : Farger.linje),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 26,
            child: CustomPaint(
              size: Size.infinite,
              painter: _BunnbarPainter(gronn, rod, behov),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$gronn egne · $rod leid',
                  style: mono.copyWith(fontSize: 11, color: Farger.dus)),
              Text(dom,
                  style: mono.copyWith(
                      fontSize: 11, fontWeight: FontWeight.w700, color: domFarge)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BunnbarPainter extends CustomPainter {
  final int gronn, rod, behov;
  _BunnbarPainter(this.gronn, this.rod, this.behov);

  @override
  void paint(Canvas canvas, Size size) {
    const h = 16.0;
    final top = size.height - h;
    final skala = max(max(gronn + rod, behov), 1);
    double bredde(int v) => v / skala * size.width;

    // spor
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(0, top, size.width, h), const Radius.circular(3)),
      Paint()..color = Farger.morkBakgrunn,
    );

    // grønt, så rødt
    var x = 0.0;
    for (final (v, c) in [(gronn, Farger.kPleier), (rod, Farger.kAmf)]) {
      final w = bredde(v);
      if (w <= 0) continue;
      canvas.drawRect(Rect.fromLTWH(x, top + 1, w, h - 2), Paint()..color = c);
      if (w > 16) {
        _tekst(canvas, '$v', Offset(x + w / 2, top + h / 2), Farger.morkTekst, 10,
            senter: true);
      }
      x += w;
    }

    // gult merke for forventede pasienter
    final mx = bredde(behov).clamp(1.5, size.width - 1.5);
    canvas.drawRRect(
      // Merket holdes flush med sporets bunn (h + 4, ikke h + 8) — ellers
      // stikker det 4 px under selve tegneflaten på alle verdier, og blør inn
      // i raden med tallene rett under.
      RRect.fromRectAndRadius(
          Rect.fromLTWH(mx - 1.5, top - 4, 3, h + 4), const Radius.circular(2)),
      Paint()..color = Farger.gul,
    );
    _tekst(canvas, '~$behov ventes', Offset(mx, 0), Farger.gul, 10,
        senter: true, maksX: size.width);
  }

  void _tekst(Canvas canvas, String s, Offset p, Color farge, double str,
      {bool senter = false, double? maksX}) {
    final tp = TextPainter(
      text: TextSpan(
          text: s,
          style: TextStyle(
              color: farge,
              fontSize: str,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace')),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = senter ? p.dx - tp.width / 2 : p.dx;
    // maksX - tp.width kan bli negativt hvis merketeksten er bredere enn hele
    // sporet (svært smal skjerm + tresifret behov). clamp krever lower <=
    // upper, så vi bunner ut på 0.0 i stedet for å krasje.
    if (maksX != null) dx = dx.clamp(0.0, max(0.0, maksX - tp.width));
    tp.paint(canvas, Offset(dx, senter && maksX == null ? p.dy - tp.height / 2 : p.dy));
  }

  @override
  bool shouldRepaint(_BunnbarPainter old) =>
      old.gronn != gronn || old.rod != rod || old.behov != behov;
}

/// Kasse-graf natt for natt (sparkline), tegnet i kode.
class Sparkline extends StatelessWidget {
  final List<int> hist;
  const Sparkline({super.key, required this.hist});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: CustomPaint(size: Size.infinite, painter: _SparklinePainter(hist)),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<int> hist;
  _SparklinePainter(this.hist);

  @override
  void paint(Canvas canvas, Size size) {
    const p = 6.0;
    final mn = min(0, hist.reduce(min));
    final mx = hist.reduce(max);
    final span = (mx - mn) == 0 ? 1 : (mx - mn);
    double xAt(int i) => p + i * (size.width - 2 * p) / max(1, hist.length - 1);
    double yAt(num v) => size.height - p - (v - mn) / span * (size.height - 2 * p);

    final siste = hist.last;
    final farge = siste >= 0 ? Farger.gronn : Farger.rod;

    if (mn < 0) {
      final null0 = yAt(0);
      final strek = Paint()
        ..color = Farger.linje
        ..strokeWidth = 1;
      var x = p;
      while (x < size.width - p) {
        canvas.drawLine(Offset(x, null0), Offset(min(x + 4, size.width - p), null0), strek);
        x += 8;
      }
    }

    final path = Path()..moveTo(xAt(0), yAt(hist[0]));
    for (var i = 1; i < hist.length; i++) {
      path.lineTo(xAt(i), yAt(hist[i]));
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = farge
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    canvas.drawCircle(Offset(xAt(hist.length - 1), yAt(siste)), 4, Paint()..color = farge);
  }

  @override
  bool shouldRepaint(_SparklinePainter old) => old.hist != hist;
}

/// Liten vektortegnet pleierfigur: hode, skuldre og kors på brystet.
/// Farge etter status (frisk/sliten/syk) — erstatter prototypens fargeprikk.
class PleierFigur extends StatelessWidget {
  final String status; // frisk | sliten | syk
  final bool amf;
  const PleierFigur({super.key, required this.status, this.amf = false});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(24, 28),
      painter: _PleierFigurPainter(status, amf),
    );
  }
}

class _PleierFigurPainter extends CustomPainter {
  final String status;
  final bool amf;
  _PleierFigurPainter(this.status, this.amf);

  @override
  void paint(Canvas canvas, Size size) {
    final farge = switch (status) {
      'sliten' => Farger.gul,
      'syk' => Farger.rod,
      _ => Farger.gronn,
    };
    final w = size.width, h = size.height;

    // hode
    canvas.drawCircle(Offset(w / 2, h * 0.24), w * 0.2, Paint()..color = farge);
    // kropp (skuldre → trapes)
    final kropp = Path()
      ..moveTo(w * 0.14, h)
      ..quadraticBezierTo(w * 0.16, h * 0.52, w * 0.5, h * 0.5)
      ..quadraticBezierTo(w * 0.84, h * 0.52, w * 0.86, h)
      ..close();
    canvas.drawPath(kropp, Paint()..color = farge);
    // kors på brystet
    final kors = Paint()
      ..color = Farger.morkBakgrunn
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w / 2, h * 0.62), Offset(w / 2, h * 0.86), kors);
    canvas.drawLine(Offset(w * 0.36, h * 0.74), Offset(w * 0.64, h * 0.74), kors);

    if (amf) {
      // lite lyn ved skulderen
      final lyn = Path()
        ..moveTo(w * 0.86, h * 0.3)
        ..lineTo(w * 0.72, h * 0.52)
        ..lineTo(w * 0.82, h * 0.54)
        ..lineTo(w * 0.68, h * 0.78)
        ..lineTo(w * 0.92, h * 0.5)
        ..lineTo(w * 0.8, h * 0.48)
        ..close();
      canvas.drawPath(lyn, Paint()..color = Farger.gul);
    }
  }

  @override
  bool shouldRepaint(_PleierFigurPainter old) =>
      old.status != status || old.amf != amf;
}
