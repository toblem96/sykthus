import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../theme.dart';

/// Flame-scenen for natten: sengekartet + vandrende vektorpleiere.
/// Sengestatus oppdateres utenfra via [settSeng] mens simuleringen spilles av.
class WardGame extends FlameGame {
  final int antallSenger;
  final int antallPleiere;
  late final List<String> sengStatus; // tom | venter | ok | avvik | alvorlig
  final List<_Pleier> _pleiere = [];
  final _rng = Random();
  double _tid = 0;

  WardGame({required this.antallSenger, required this.antallPleiere}) {
    sengStatus = List.filled(antallSenger, 'tom');
  }

  void settSeng(int i, String st) {
    if (i >= 0 && i < sengStatus.length) sengStatus[i] = st;
  }

  @override
  Color backgroundColor() => Farger.morkBakgrunn;

  @override
  Future<void> onLoad() async {
    final n = min(antallPleiere, 8);
    for (var i = 0; i < n; i++) {
      _pleiere.add(_Pleier(_rng, size));
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    for (final p in _pleiere) {
      p.omrade = size;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _tid += dt;
    for (final p in _pleiere) {
      p.oppdater(dt);
    }
  }

  // ---- layout ----
  static const sengStr = 26.0;
  static const gap = 7.0;
  static const marg = 10.0;

  int get _kolonner =>
      max(1, ((size.x - 2 * marg + gap) / (sengStr + gap)).floor());

  Offset _sengPos(int i) {
    final k = _kolonner;
    final rad = i ~/ k, kol = i % k;
    return Offset(marg + kol * (sengStr + gap), marg + rad * (sengStr + gap));
  }

  /// Høyden scenen trenger for å vise alle sengene + litt gulv til pleierne.
  static double anbefaltHoyde(int senger, double bredde) {
    final k = max(1, ((bredde - 2 * marg + gap) / (sengStr + gap)).floor());
    final rader = (senger / k).ceil();
    return marg * 2 + rader * (sengStr + gap) - gap + 46;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    for (var i = 0; i < sengStatus.length; i++) {
      _tegnSeng(canvas, _sengPos(i), sengStatus[i]);
    }
    for (final p in _pleiere) {
      p.tegn(canvas);
    }
  }

  void _tegnSeng(Canvas canvas, Offset pos, String st) {
    final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(pos.dx, pos.dy, sengStr, sengStr), const Radius.circular(4));
    final c = Offset(pos.dx + sengStr / 2, pos.dy + sengStr / 2);

    switch (st) {
      case 'tom':
        _stipletRamme(canvas, rect, Farger.linje);
      case 'venter':
        // pulserende gul ramme
        final puls = 0.55 + 0.45 * (0.5 + 0.5 * sin(_tid * 4.5));
        canvas.drawRRect(
            rect,
            Paint()
              ..color = Farger.gul.withValues(alpha: puls)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6);
        canvas.drawCircle(c, 2.2, Paint()..color = Farger.gul.withValues(alpha: puls));
      case 'ok':
        canvas.drawRRect(rect, Paint()..color = Farger.gronn);
        _hake(canvas, c, Farger.morkTekst);
      case 'avvik':
        canvas.drawRRect(rect, Paint()..color = Farger.oransje);
        _utrop(canvas, c, Farger.morkTekst);
      case 'alvorlig':
        canvas.drawRRect(rect, Paint()..color = Farger.rod);
        _varsel(canvas, c, Colors.white);
    }
  }

  void _stipletRamme(Canvas canvas, RRect r, Color farge) {
    final paint = Paint()
      ..color = farge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const d = 5.0;
    // topp og bunn
    for (var x = r.left; x < r.right; x += d * 2) {
      canvas.drawLine(Offset(x, r.top), Offset(min(x + d, r.right), r.top), paint);
      canvas.drawLine(Offset(x, r.bottom), Offset(min(x + d, r.right), r.bottom), paint);
    }
    // sider
    for (var y = r.top; y < r.bottom; y += d * 2) {
      canvas.drawLine(Offset(r.left, y), Offset(r.left, min(y + d, r.bottom)), paint);
      canvas.drawLine(Offset(r.right, y), Offset(r.right, min(y + d, r.bottom)), paint);
    }
  }

  void _hake(Canvas canvas, Offset c, Color farge) {
    final p = Paint()
      ..color = farge
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(c.dx - 5.5, c.dy + 0.5)
      ..lineTo(c.dx - 1.5, c.dy + 4.5)
      ..lineTo(c.dx + 5.5, c.dy - 4.5);
    canvas.drawPath(path, p);
  }

  void _utrop(Canvas canvas, Offset c, Color farge) {
    final p = Paint()
      ..color = farge
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(c.dx, c.dy - 5.5), Offset(c.dx, c.dy + 1.5), p);
    canvas.drawCircle(Offset(c.dx, c.dy + 5.2), 1.5, Paint()..color = farge);
  }

  void _varsel(Canvas canvas, Offset c, Color farge) {
    final path = Path()
      ..moveTo(c.dx, c.dy - 6)
      ..lineTo(c.dx + 6.5, c.dy + 5.5)
      ..lineTo(c.dx - 6.5, c.dy + 5.5)
      ..close();
    canvas.drawPath(
        path,
        Paint()
          ..color = farge
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round);
    canvas.drawLine(Offset(c.dx, c.dy - 2), Offset(c.dx, c.dy + 2),
        Paint()..color = farge..strokeWidth = 1.8..strokeCap = StrokeCap.round);
    canvas.drawCircle(Offset(c.dx, c.dy + 3.8), 0.9, Paint()..color = farge);
  }
}

/// En liten vektorpleier som vandrer hvileløst rundt i avdelingen.
class _Pleier {
  final Random rng;
  Vector2 omrade;
  late Offset pos;
  late Offset mal;
  double fart = 0;

  _Pleier(this.rng, this.omrade) {
    pos = _tilfeldig();
    _nyttMal();
  }

  Offset _tilfeldig() => Offset(
        12 + rng.nextDouble() * max(1, omrade.x - 24),
        12 + rng.nextDouble() * max(1, omrade.y - 24),
      );

  void _nyttMal() {
    mal = _tilfeldig();
    fart = 22 + rng.nextDouble() * 26;
  }

  void oppdater(double dt) {
    final d = mal - pos;
    final avstand = d.distance;
    if (avstand < 3) {
      _nyttMal();
      return;
    }
    pos += d / avstand * (fart * dt);
  }

  void tegn(Canvas canvas) {
    // hode + kropp, samme formspråk som PleierFigur
    final skygge = Paint()..color = Colors.black.withValues(alpha: .3);
    canvas.drawOval(
        Rect.fromCenter(center: pos + const Offset(0, 7), width: 12, height: 4), skygge);

    final farge = Paint()..color = Farger.gronn;
    final kropp = Path()
      ..moveTo(pos.dx - 4.5, pos.dy + 7)
      ..quadraticBezierTo(pos.dx - 4, pos.dy - 1, pos.dx, pos.dy - 1.5)
      ..quadraticBezierTo(pos.dx + 4, pos.dy - 1, pos.dx + 4.5, pos.dy + 7)
      ..close();
    canvas.drawPath(kropp, farge);
    canvas.drawCircle(Offset(pos.dx, pos.dy - 5), 3.2, farge);

    final kors = Paint()
      ..color = Farger.morkBakgrunn
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(pos.dx, pos.dy + 1), Offset(pos.dx, pos.dy + 5), kors);
    canvas.drawLine(Offset(pos.dx - 2, pos.dy + 3), Offset(pos.dx + 2, pos.dy + 3), kors);
  }
}
