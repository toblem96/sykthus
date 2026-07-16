import 'package:shared_preferences/shared_preferences.dart';

/// En permanent oppgradering kjøpt i Direktoratet.
///
/// Halvparten er ekte. Halvparten er byråkrati — men det står det ikke på boksen,
/// og det er hele poenget: du oppdager det først når pengene er brukt.
class Oppgradering {
  final String id;
  final String navn;

  /// Det som står i katalogen. Lover alltid mer enn den holder.
  final String lovnad;

  /// Det som står etter kjøp. Her kommer sannheten.
  final String fasit;

  final int pris;

  /// Om den faktisk gjør noe i simuleringen.
  final bool ekte;

  const Oppgradering(this.id, this.navn, this.lovnad, this.fasit, this.pris,
      {this.ekte = false});
}

const oppgraderinger = [
  Oppgradering(
    'fastlege',
    '🩺 Fast nattlege',
    'Én lege som faktisk er til stede. +4 kapasitet hver natt.',
    'Hun er her. Hun er sliten. Hun er her.',
    120,
    ekte: true,
  ),
  Oppgradering(
    'perm',
    '📕 Ny prosedyreperm',
    'Kvalitetssikrer alle ledd i pasientforløpet.',
    'Permen står i hylla. Ingen målbar effekt.',
    60,
  ),
  Oppgradering(
    'kaffemaskin',
    '☕ Egen kaffemaskin',
    'Skikkelig kaffe hver natt. Gratis. For alltid.',
    'Den virker. Det er nesten rart.',
    90,
    ekte: true,
  ),
  Oppgradering(
    'hms',
    '🦺 HMS-kurs (digitalt)',
    'Obligatorisk. Reduserer risiko i alle ledd.',
    'Kurset er bestått. Ingen målbar effekt.',
    60,
  ),
  Oppgradering(
    'bente',
    '🛡️ Bente slutter aldri',
    'Bente blir aldri sykemeldt. Bente er evig.',
    'Bente er evig. Bente har sett ting.',
    150,
    ekte: true,
  ),
  Oppgradering(
    'logo',
    '✨ Ny visuell profil',
    'Sykthus™ – Vi bryr oss, hele natten.',
    'Skiltene er byttet. Ingen målbar effekt.',
    100,
  ),
];

/// Alt som overlever et løp. Lagres på telefonen.
class Meta {
  int omdomme = 0;
  int rekord = 0;
  Set<String> kjopte = {};

  /// #15 Onboarding: dagvakta Turid brifer deg bare aller første natt.
  bool harSettIntro = false;

  bool har(String id) => kjopte.contains(id);

  Future<void> last() async {
    try {
      final p = await SharedPreferences.getInstance();
      omdomme = p.getInt('sykthus-omdomme') ?? 0;
      rekord = p.getInt('sykthus-rekord') ?? 0;
      kjopte = (p.getStringList('sykthus-kjopte') ?? []).toSet();
      harSettIntro = p.getBool('sykthus-intro') ?? false;
    } catch (_) {
      // Uten lagring spiller man bare uten historikk. Det får så være.
    }
  }

  Future<void> lagre() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('sykthus-omdomme', omdomme);
      await p.setInt('sykthus-rekord', rekord);
      await p.setStringList('sykthus-kjopte', kjopte.toList());
      await p.setBool('sykthus-intro', harSettIntro);
    } catch (_) {}
  }

  Future<void> settIntroSett() async {
    harSettIntro = true;
    await lagre();
  }

  /// Etter et løp: pasientene du faktisk reddet er det eneste som teller.
  Future<void> avsluttLop(int netter, int behandletTotalt) async {
    omdomme += behandletTotalt;
    if (netter > rekord) rekord = netter;
    await lagre();
  }

  Future<bool> kjop(Oppgradering o) async {
    if (har(o.id) || omdomme < o.pris) return false;
    omdomme -= o.pris;
    kjopte.add(o.id);
    await lagre();
    return true;
  }
}

/// Global — lastes i main() før appen starter, og leses av [GameState].
final meta = Meta();
