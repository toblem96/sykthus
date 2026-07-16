import 'package:flutter/material.dart';

/// Fargepaletten fra web-prototypen (index.html :root).
class Farger {
  static const natt = Color(0xFF0D1A17);
  static const panel = Color(0xFF14231F);
  static const panel2 = Color(0xFF1A2C27);
  static const linje = Color(0xFF2C453D);
  static const tekst = Color(0xFFDCEFE4);
  static const dus = Color(0xFF8FAE9F);
  static const gronn = Color(0xFF57B98A);
  static const gronnLys = Color(0xFF6FD1A1);
  static const gronnMork = Color(0xFF2E5C48);
  static const gul = Color(0xFFF2D24B);
  static const rod = Color(0xFFFF5C47);
  static const oransje = Color(0xFFFFB27D);
  static const morkBakgrunn = Color(0xFF0A1512);
  static const morkTekst = Color(0xFF08120E);
  static const chipBak = Color(0xFF3D211D);
  static const chipTekst = Color(0xFFFFB0A4);

  // validert kategorisk palett (kapasitetsbar)
  static const kPleier = Color(0xFF3FA475);
  static const kAmf = Color(0xFFF04A35);
  static const kAmfMork = Color(0xFFC73A28);
  static const kVikar = Color(0xFF3697D1);
  static const kGata = Color(0xFFB47C26);
}

const mono = TextStyle(fontFamily: 'monospace', fontFamilyFallback: ['Courier']);

ThemeData sykthusTema() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: Farger.natt,
    colorScheme: const ColorScheme.dark(
      primary: Farger.gronn,
      secondary: Farger.gul,
      surface: Farger.panel,
      error: Farger.rod,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: Farger.tekst,
      displayColor: Farger.tekst,
    ),
    dividerColor: Farger.linje,
  );
}
