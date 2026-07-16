import 'dart:math';

import 'package:flutter/material.dart';

import '../spill/game_state.dart';
import '../theme.dart';

/// Kapasitetsbaren fra kveldsmøtet: fargede segmenter per gruppe
/// og en stiplet gul behovs-linje. Alt tegnet i kode.
class Kapasitetsbar extends StatelessWidget {
  final List<Gruppe> grupper;
  final int behov;
  const Kapasitetsbar({super.key, required this.grupper, required this.behov});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 62,
      child: CustomPaint(
        size: Size.infinite,
        painter: _KapasitetsbarPainter(grupper, behov),
      ),
    );
  }
}

class _KapasitetsbarPainter extends CustomPainter {
  final List<Gruppe> grupper;
  final int behov;
  _KapasitetsbarPainter(this.grupper, this.behov);

  static const farger = {
    'pleier': Farger.kPleier,
    'amf': Farger.kAmf,
    'vikar': Farger.kVikar,
    'gata': Farger.kGata,
  };

  @override
  void paint(Canvas canvas, Size size) {
    const barTop = 24.0;
    final barH = size.height - barTop - 4;
    final kap = grupper.fold(0, (s, g) => s + g.kap);
    final skala = max(max(kap, behov), 1);

    // bakgrunn
    final bak = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, barTop, size.width, barH), const Radius.circular(4));
    canvas.drawRRect(bak, Paint()..color = Farger.morkBakgrunn);

    // segmenter
    var x = 2.0;
    final synlige = grupper.where((g) => g.kap > 0).toList();
    for (final g in synlige) {
      final w = g.kap / skala * (size.width - 4) - 2;
      if (w <= 0) continue;
      final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, barTop + 2, w, barH - 4), const Radius.circular(3));
      canvas.drawRRect(rect, Paint()..color = farger[g.kl]!);

      if (g.kl == 'amf') {
        // diagonale striper for ⚡-segmentet
        canvas.save();
        canvas.clipRRect(rect);
        final stripe = Paint()
          ..color = Farger.kAmfMork
          ..strokeWidth = 5;
        for (var sx = x - barH; sx < x + w + barH; sx += 11) {
          canvas.drawLine(
              Offset(sx, barTop + barH), Offset(sx + barH, barTop), stripe);
        }
        canvas.restore();
      }

      // kapasitetstall midt i segmentet
      if (w > 18) {
        final tp = TextPainter(
          text: TextSpan(
              text: '${g.kap}',
              style: mono.copyWith(
                  color: Farger.morkTekst, fontWeight: FontWeight.w700, fontSize: 12)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas,
            Offset(x + w / 2 - tp.width / 2, barTop + barH / 2 - tp.height / 2));
      }
      x += w + 2;
    }

    // stiplet behovslinje
    final behovX = min(1.0, behov / skala) * (size.width - 4) + 2;
    final strek = Paint()
      ..color = Farger.gul
      ..strokeWidth = 2;
    var y = barTop - 5.0;
    while (y < barTop + barH + 5) {
      canvas.drawLine(Offset(behovX, y), Offset(behovX, min(y + 4, barTop + barH + 5)), strek);
      y += 8;
    }
    final lapp = TextPainter(
      text: TextSpan(
          text: '~$behov ±4 pasienter?',
          style: mono.copyWith(color: Farger.gul, fontSize: 11)),
      textDirection: TextDirection.ltr,
    )..layout();
    final lappX = (behovX - lapp.width / 2).clamp(0.0, size.width - lapp.width);
    lapp.paint(canvas, Offset(lappX, 2));
  }

  @override
  bool shouldRepaint(_KapasitetsbarPainter old) =>
      old.behov != behov || old.grupper != grupper;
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
