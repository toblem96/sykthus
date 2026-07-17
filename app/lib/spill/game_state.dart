import 'dart:math';

import '../tekster.dart';
import 'meta.dart';

final rng = Random();

int rnd(int n) => rng.nextInt(n);
T velg<T>(List<T> a) => a[rnd(a.length)];

/// Beløpsformat som i prototypens toLocaleString("nb-NO"):
/// hardt mellomrom som tusenskille og ekte minustegn.
String kr(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return '${n < 0 ? '−' : ''}$b kr';
}

/// 23:00 + [min] minutter, som «HH:MM».
String kl(int min) {
  final t = (23 * 60 + min) % (24 * 60);
  final h = (t ~/ 60).toString().padLeft(2, '0');
  final m = (t % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

const nattlengde = 480;

/// Vikarbyrået leser desperasjonen din: minstepris når du klarer deg selv,
/// opp mot [vikarMaks] når du ikke har en sjanse.
const vikarMin = 12000;
const vikarMaks = 34000;

/// Lønnsspennet du kan sette per pleier per natt på Vaktbørsen.
const lonnNormal = 6000;
const lonnMin = 3000;
const lonnMaks = 8000;

/// Én linje i nattens bok. Positivt beløp er inn, negativt er ut.
///
/// All pengebevegelse går gjennom boka og gjøres opp ett sted, i
/// [morgenOppgjor]. Det er det som gjør at kassa spilleren ser og linjene i
/// morgenrapporten forteller samme historie — før dette fantes det to veier ut
/// av kassa som ikke visste om hverandre.
class Post {
  /// Vises som egen linje i rapporten, eller slås sammen på [gruppe].
  final String tekst;

  final int belop;

  /// Like poster slås sammen under denne etiketten («Vikarer ×4»).
  final String? gruppe;

  const Post(this.tekst, this.belop, {this.gruppe});
}

class Ansatt {
  final String navn;
  String status; // frisk | sliten | sykemeldt
  int sykIgjen;
  bool amf;

  /// Sa opp — for lav moral. Kommer aldri tilbake dette løpet.
  bool sluttet;

  /// Sendt på kurs: borte akkurat neste natt.
  bool paaKurs;

  /// Kjøpt i Direktoratet: blir aldri sykemeldt.
  final bool urokkelig;

  Ansatt(this.navn,
      {this.status = 'frisk',
      this.sykIgjen = 0,
      this.amf = false,
      this.sluttet = false,
      this.paaKurs = false,
      this.urokkelig = false});
}

class Gruppe {
  final String kl; // pleier | amf | lege | vikar | gata
  final String navn;
  final int kap;
  final int ant;
  const Gruppe(this.kl, this.navn, this.kap, this.ant);
}

class Kostnader {
  final int lonn, amf, vikar, gate, taskforce, kaffe, admin;
  const Kostnader({
    required this.lonn,
    required this.amf,
    required this.vikar,
    required this.gate,
    required this.taskforce,
    required this.kaffe,
    required this.admin,
  });
  int get sum => lonn + amf + vikar + gate + taskforce + kaffe + admin;
}

class GameState {
  int natt = 1;
  int penger = 250000;
  int poeng = 0;
  int alvorlige = 0;
  int mindre = 0;
  int behandletTotalt = 0;
  int refusjon = 4200;

  // Prosjektgruppa (før «taskforce»): kommer for å «hjelpe», fakturerer,
  // og trekker seg først etter tre rolige netter — med en solid sluttregning.
  int taskforceKost = 25000;
  int taskforcer = 0;
  bool taskforceKommet = false;
  int rolige = 0; // netter uten alvorlig avvik mens prosjektgruppa er her

  late List<Ansatt> ansatte;

  /// Lønn per pleier per natt. Kutter du, faller moralen.
  int lonn = lonnNormal;

  /// Moral (0–100). Lav moral → mer sykefravær, og til slutt oppsigelser.
  int moral = 70;

  int vikarer = 0;
  int gatefolk = 0;
  List<String> gataNavn = []; // navnene du faktisk ringte inn fra gata

  /// Nattens bok. Alt som koster eller gir penger havner her, og gjøres opp
  /// i [morgenOppgjor]. Tømmes av [nyKveld].
  final List<Post> bok = [];

  /// Kassa slik den sto da kvelden begynte — morgenrapportens åpningsbalanse.
  int inngaende = 250000;

  /// #1 «Det går bra»-måleren (0–100). Leverer du for godt, fylles den —
  /// og over 80 kutter staten. Fella er hele poenget.
  int garBra = 0;

  /// #13 Sannheten til slutt: tørre tellere for sluttskjermen.
  int antKutt = 0;
  int antSkjema = 0;

  bool kaffe = false;

  /// Kaffemaskin kjøpt via morgenbeslutning: gjelder resten av løpet.
  bool kaffemaskinKjopt = false;

  String? avis;
  String? avisType; // kutt | brag | gratulerer | sluttregning | rolig
  List<int> hist = [250000];

  GameState() {
    ansatte = navnListe
        .take(6)
        .map((n) => Ansatt(n, urokkelig: meta.har('bente') && n == 'Bente'))
        .toList();
    kaffe = harFastKaffe;
  }

  /// Egen/kjøpt kaffemaskin: alltid på, alltid gratis.
  bool get harFastKaffe => meta.har('kaffemaskin') || kaffemaskinKjopt;

  /// Kassa slik den blir hvis natta slutter nå: det du har, minus alt du
  /// allerede har forpliktet deg til. Dette er tallet [Topplinje] viser.
  int disponibelt() => penger + bok.fold(0, (sum, p) => sum + p.belop);

  List<Ansatt> paaVakt() => ansatte
      .where((a) => a.status != 'sykemeldt' && !a.sluttet && !a.paaKurs)
      .toList();

  /// Kapasiteten du har uten å kjøpe deg ut av problemet — det er denne
  /// vikarbyrået priser etter.
  int egenKapasitet() => grupper()
      .where((g) => g.kl != 'vikar' && g.kl != 'gata')
      .fold(0, (s, g) => s + g.kap);

  List<Gruppe> grupper() {
    final vakt = paaVakt();
    final vanlig = vakt.where((a) => !a.amf).toList();
    final amf = vakt.where((a) => a.amf).toList();
    return [
      Gruppe('pleier', 'Sykepleier',
          vanlig.fold(0, (s, a) => s + (a.status == 'sliten' ? 3 : 4)), vanlig.length),
      Gruppe('amf', 'Oppgradert ⚡', amf.length * 8, amf.length),
      if (meta.har('fastlege')) const Gruppe('lege', 'Nattlege', 4, 1),
      Gruppe('vikar', 'Vikar', vikarer * 3, vikarer),
      Gruppe('gata', 'Fra gata', gatefolk * 1, gatefolk),
    ];
  }

  int kapasitet() => grupper().fold(0, (s, g) => s + g.kap);

  /// Antall pasienter svinger opp og ned fra natt til natt.
  static const _bolge = [0, 8, -4, 5, -6, 10, 1, -3, 7, -5];
  int forventetPasienter() =>
      max(6, 12 + natt * 2 + _bolge[natt % _bolge.length]);

  /// Prisen per vikar i natt. Byrået tar seg betalt for din desperasjon.
  int vikarPris() {
    final behov = forventetPasienter();
    final mangel = (behov - egenKapasitet()).clamp(0, behov);
    final andel = behov == 0 ? 0.0 : mangel / behov;
    final pris = vikarMin + (vikarMaks - vikarMin) * andel;
    return (pris / 500).round() * 500;
  }

  Kostnader nattKostnader() {
    final vikarSum = bok.fold(0, (sum, p) => sum + (p.gruppe == 'Vikarer' ? p.belop : 0));
    final gataSum = bok.fold(0, (sum, p) => sum + (p.gruppe == 'Gata' ? p.belop : 0));
    final adminSum = bok.fold(0, (sum, p) => sum + (p.gruppe == 'Admin' ? p.belop : 0));

    return Kostnader(
      lonn: paaVakt().length * lonn,
      amf: ansatte.where((a) => a.amf && a.status != 'sykemeldt').length * 1500,
      vikar: vikarSum,
      gate: gataSum,
      taskforce: taskforceKost * taskforcer,
      kaffe: (kaffe && !harFastKaffe) ? 1200 : 0,
      admin: adminSum,
    );
  }

  /// Ny kveld på Vaktbørsen: nulls tilbake det du leide sist natt, så du
  /// bemanner ferskt hver gang, og lås åpningsbalansen rapporten skal vise.
  void nyKveld() {
    vikarer = 0;
    gatefolk = 0;
    gataNavn = [];
    bok.clear();
    inngaende = penger;
  }
}
