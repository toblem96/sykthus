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

  /// Borte fra vaktlista: kurs, ferie, eller lånt bort til nabosykehuset.
  int borteIgjen;

  /// Kjøpt i Direktoratet: blir aldri sykemeldt.
  final bool urokkelig;

  Ansatt(this.navn,
      {this.status = 'frisk',
      this.sykIgjen = 0,
      this.amf = false,
      this.sluttet = false,
      this.borteIgjen = 0,
      this.urokkelig = false});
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

  /// Praksisstudenter i natt: +2 hver, og de er røde — de er lånt bort til deg
  /// mot at noen bruker natta på å veilede dem. Nullstilles av [nyKveld].
  int studenter = 0;

  /// Pasienter AMK har dyttet på deg i kveld, oppå anslaget. Nullstilles av
  /// [nyKveld].
  int ekstraPasienter = 0;

  /// Nabosykehuset er fornærmet: påslag som skal svi *neste* kveld. [nyKveld]
  /// flytter den over i [aktivtPaaslag] og tømmer denne.
  double vikarPaaslag = 0;

  /// Fornærmelsen fra i går, slik den gjelder i kveld. Det er denne
  /// [vikarPris] leser.
  double aktivtPaaslag = 0;

  /// Midlertidig kapasitetstap i natt: papirkaos, en seng som er opptatt av en
  /// betalende pasient. Spiser av det grønne. Nullstilles av [nyKveld].
  int kapTrekk = 0;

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

  /// Skjemaer du har nektet å signere, eller ikke rakk. Hvert morgenoppgjør er
  /// det en sjanse for at tilsynet tar tak i dem — regninga kommer aldri i
  /// natt, men den kommer.
  int uleverteSkjema = 0;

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
      .where((a) => a.status != 'sykemeldt' && !a.sluttet && a.borteIgjen == 0)
      .toList();

  /// Grunnverdien til én pleier: sliten yter mindre.
  int _grunn(Ansatt a) => a.status == 'sliten' ? 3 : 4;

  /// Grønn kapasitet: det dine egne folk yter av seg selv, pluss nattlegen om
  /// du har kjøpt en. [kapTrekk] spiser av denne — det er dine folk som blir
  /// tatt av gulvet.
  int gronnKap() {
    var g = 0;
    for (final a in paaVakt()) {
      g += _grunn(a);
    }
    if (meta.har('fastlege')) g += 4;
    return max(0, g - kapTrekk);
  }

  /// Rød kapasitet: alt du har skaffet deg og skal betale for på et vis. De
  /// ekstra fra ⚡ (en ⚡-pleier yter 8 i alt), vikarer, folk fra gata og
  /// studenter.
  int rodKap() {
    var r = 0;
    for (final a in paaVakt().where((a) => a.amf)) {
      r += 8 - _grunn(a);
    }
    return r + vikarer * 3 + gatefolk * 1 + studenter * 2;
  }

  int kapasitet() => gronnKap() + rodKap();

  /// Kapasiteten du har uten å kjøpe deg ut av problemet — det er denne
  /// vikarbyrået priser etter.
  int egenKapasitet() => kapasitet() - vikarer * 3 - gatefolk * 1 - studenter * 2;

  /// Antall pasienter svinger opp og ned fra natt til natt.
  static const _bolge = [0, 8, -4, 5, -6, 10, 1, -3, 7, -5];
  int forventetPasienter() =>
      max(6, 12 + natt * 2 + _bolge[natt % _bolge.length]) + ekstraPasienter;

  /// Prisen per vikar i natt. Byrået tar seg betalt for din desperasjon.
  int vikarPris() {
    final behov = forventetPasienter();
    final mangel = (behov - egenKapasitet()).clamp(0, behov);
    final andel = behov == 0 ? 0.0 : mangel / behov;
    final pris =
        (vikarMin + (vikarMaks - vikarMin) * andel) * (1 + aktivtPaaslag);
    return (pris / 500).round() * 500;
  }

  /// Ny kveld på Vaktbørsen: nulls tilbake det du leide sist natt, så du
  /// bemanner ferskt hver gang, og lås åpningsbalansen rapporten skal vise.
  void nyKveld() {
    vikarer = 0;
    gatefolk = 0;
    studenter = 0;
    kapTrekk = 0;
    ekstraPasienter = 0;
    aktivtPaaslag = vikarPaaslag;
    vikarPaaslag = 0;
    gataNavn = [];
    bok.clear();
    inngaende = penger;
  }
}
