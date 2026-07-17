# Tydelighet og ekte valg — implementasjonsplan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Gjøre kapasitet og økonomi umulig å misforstå på Vaktbørsen, og gi hvert avbrudd to ekte valg.

**Architecture:** All pengebevegelse samles i én bok (`List<Post>` på `GameState`) som gjøres opp ett sted (`morgenOppgjor`). Kassa i `Topplinje` viser `disponibelt()` = penger + boka, så den faller synlig i det du forplikter penger. Kapasiteten vises ett sted: en `Bunnbar` låst nederst på `PlanScreen`, med grønt for egne folk, rødt for alt du har skaffet deg, og et gult merke for forventede pasienter. Avbruddene får to valg hver, og katalogen vokser fra 4 til 13.

**Tech Stack:** Flutter 3.44.6 (`C:\Users\toble\flutter`), Dart, `flutter_test`. Ingen nye pakker.

## Global Constraints

- **Flutter ligger utenfor PATH.** Alle kommandoer bruker full sti: `/c/Users/toble/flutter/bin/flutter`.
- **Arbeidskatalog for alle test-kommandoer:** `/c/Users/toble/sykthus/app`.
- **Skriv Dart-filer med Write/Edit-verktøyet, aldri via PowerShell `Get-Content|Set-Content`** — PowerShell 5.1 ødelegger norske tegn.
- **Hardt mellomrom (U+00A0) og ekte minustegn (U+2212)** skrives som ` ` / `−` i Dart-kildekode. Se `kr()` i `game_state.dart` og `simulering_test.dart:57`.
- **Alle brukertekster er på norsk bokmål**, i spillets satiriske register. Se `tekster.dart` for tonen.
- **Regelen i `beslutninger.dart`: ingen gratis utvei.** Hvert avbrudd har nøyaktig to valg, og alle tre utfall (valg A, valg B, la tida renne ut) endrer tilstanden. Å nøle skal alltid koste mest.
- **Ingen kode utenfor `morgenOppgjor` endrer `s.penger`.** Alt annet legger poster på `s.bok`.
- **Ingen hardkodede ansattnavn i avbrudd.** Bruk `velg(s.paaVakt())` og les `.navn`.
- **Journalsystemet får et oppdiktet navn** — aldri et ekte produktnavn. Appen skal selges på Play.
- Baseline før arbeidet starter: 15 tester grønne på ~2 sekunder, `flutter analyze` rent.

---

## Filstruktur

| Fil | Ansvar etter endringen |
|---|---|
| `lib/spill/game_state.dart` | `Post`, `Ansatt`, `GameState`. Boka, disponibelt, `gronnKap`/`rodKap`. `Kostnader`, `Gruppe`, `grupper()` slettes. |
| `lib/spill/beslutninger.dart` | Katalogen over 13 avbrudd. Vokser mest — men hvert avbrudd er en isolert funksjon uten kobling til de andre. |
| `lib/spill/simulering.dart` | `simulerNatt` (urørt), `morgenOppgjor` (skrives om til boka), `RapportData`. |
| `lib/widgets/vektor.dart` | `Bunnbar` (ny), `PleierFigur`, `Sparkline`. `Kapasitetsbar` slettes. |
| `lib/widgets/felles.dart` | `Topplinje` mister `visPenger` og viser `disponibelt()`. |
| `lib/skjermer/plan_screen.dart` | Vaktbørsen. Mister `_kapTiles` og `_kostnadFot`, får `Bunnbar` låst nederst. |
| `lib/skjermer/rapport_screen.dart` | Morgenoppgjøret som en kvittering som går opp. |
| `test/*` | Tre nye invarianter: kapasitet delt i to, regnskapet går opp, hvert avbrudd har to valg. |

---

## Task 1: Boka — `Post`, `bok`, `inngaende`, `disponibelt()`

**Files:**
- Modify: `app/lib/spill/game_state.dart`
- Test: `app/test/okonomi_test.dart` (ny)

**Interfaces:**
- Consumes: ingenting.
- Produces: `class Post { final String tekst; final int belop; final String? gruppe; const Post(this.tekst, this.belop, {this.gruppe}); }` — positivt `belop` = inn, negativt = ut. `GameState.bok` (`List<Post>`), `GameState.inngaende` (`int`), `GameState.disponibelt()` (`int`). Alle senere tasks bruker disse.

- [ ] **Step 1: Skriv den feilende testen**

Opprett `app/test/okonomi_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sykthus/spill/game_state.dart';

void main() {
  test('disponibelt = kassa pluss nattens bok', () {
    final s = GameState();
    expect(s.disponibelt(), 250000);

    s.bok.add(const Post('Vikar «Bjørn»', -14500, gruppe: 'Vikarer'));
    expect(s.disponibelt(), 250000 - 14500);
    expect(s.penger, 250000, reason: 'boka skal ikke røre kassa før oppgjøret');

    s.bok.add(const Post('Privat pasient', 40000));
    expect(s.disponibelt(), 250000 - 14500 + 40000);
  });

  test('nyKveld tømmer boka og låser inngående balanse', () {
    final s = GameState();
    s.penger = 180000;
    s.bok.add(const Post('Gammel post', -5000));

    s.nyKveld();

    expect(s.bok, isEmpty);
    expect(s.inngaende, 180000);
    expect(s.disponibelt(), 180000);
  });
}
```

- [ ] **Step 2: Kjør testen og se at den feiler**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/okonomi_test.dart`
Expected: FAIL — «Undefined name 'Post'» / «The method 'disponibelt' isn't defined».

- [ ] **Step 3: Legg til `Post` i `game_state.dart`**

Rett over `class Ansatt`:

```dart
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
```

- [ ] **Step 4: Legg til feltene på `GameState`, og slett det de holdt i live**

`nattKostnader()` og `class Kostnader` leser de tre feltene du nå fjerner, og de
bor i samme fil. Blir de stående, kompilerer ikke `game_state.dart`, og da kan
heller ikke `okonomi_test.dart` kjøre. Slett derfor `class Kostnader`
(`game_state.dart:75-87`) og `nattKostnader()` (`:193-202`) i samme slengen —
Task 3 skulle uansett fjernet dem. Ikke prøv å redde `nattKostnader()` ved å
utlede den fra boka: den har ingen brukere igjen etter Task 3, og en midlertidig
variant tvinger bare Task 2 og 3 til å rive den ut igjen.

`simulering.dart` kaller `nattKostnader()` og blir rød av dette. Det er riktig —
det er en annen fil, den kompileres bare når noe importerer den, og Task 3 fikser
den. `okonomi_test.dart` importerer bare `game_state.dart` og kjører fint.

Erstatt så de tre feltene `vikarKost`, `gataKost` og `adminKost`
(`game_state.dart:117-123`) med:

```dart
  /// Nattens bok. Alt som koster eller gir penger havner her, og gjøres opp
  /// i [morgenOppgjor]. Tømmes av [nyKveld].
  final List<Post> bok = [];

  /// Kassa slik den sto da kvelden begynte — morgenrapportens åpningsbalanse.
  int inngaende = 250000;
```

Legg til metoden rett under `harFastKaffe`:

```dart
  /// Kassa slik den blir hvis natta slutter nå: det du har, minus alt du
  /// allerede har forpliktet deg til. Dette er tallet [Topplinje] viser.
  int disponibelt() => penger + bok.fold(0, (sum, p) => sum + p.belop);
```

- [ ] **Step 5: Oppdater `nyKveld()`**

Erstatt `nyKveld()` (`game_state.dart:206-213`) med:

```dart
  /// Ny kveld på Vaktbørsen: nulls tilbake det du leide sist natt, så du
  /// bemanner ferskt hver gang, og lås åpningsbalansen rapporten skal vise.
  void nyKveld() {
    vikarer = 0;
    gatefolk = 0;
    gataNavn = [];
    bok.clear();
    inngaende = penger;
  }
```

- [ ] **Step 6: Kjør testen og se at den passerer**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/okonomi_test.dart`
Expected: PASS — 2 tester.

Resten av suiten er rød nå: `simulering.dart` kaller `nattKostnader()`, som du
nettopp slettet, og `plan_screen.dart` og `beslutninger.dart` skriver fortsatt
til `vikarKost`/`gataKost`/`adminKost` direkte. Det ryddes i Task 2 og 3. Ikke
prøv å fikse det her.

- [ ] **Step 7: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib/spill/game_state.dart app/test/okonomi_test.dart && git commit -m "feat: nattens bok — Post, disponibelt, inngaende"
```

---

## Task 2: Alt som forplikter penger legges på boka

**Files:**
- Modify: `app/lib/spill/beslutninger.dart` (`_skjema`, `_kaffe`, `_kurs`, `_prosjekt`)
- Modify: `app/lib/skjermer/plan_screen.dart:149-177` (`_ansettSykepleier`, `_ring`)
- Test: `app/test/beslutninger_test.dart:14` (`_avtrykk`), `app/test/okonomi_test.dart`

**Interfaces:**
- Consumes: `Post`, `GameState.bok`, `GameState.disponibelt()` fra Task 1.
- Produces: ingen nye signaturer. Etter denne tasken endrer ingen kode utenfor `morgenOppgjor` `s.penger`.

- [ ] **Step 1: Skriv den feilende testen**

Legg til i `app/test/okonomi_test.dart`:

```dart
  test('ingen avbrudd rører kassa direkte — alt går på boka', () {
    meta.kjopte.clear();
    for (final id in alleAvbrudd) {
      for (var i = 0; i < 3; i++) {
        final s = GameState();
        final a = byggAvbrudd(id, s);
        // i = 0,1 er knappene; i = 2 er «lot tida renne ut».
        if (i < a.valg.length) {
          a.valg[i].gjor(s);
        } else if (i == 2) {
          a.ignorer(s);
        } else {
          continue;
        }
        expect(s.penger, 250000,
            reason: '«$id» endret kassa direkte. Bruk s.bok.add(Post(...)).');
      }
    }
  });
```

Legg til importene øverst i fila:

```dart
import 'package:sykthus/spill/beslutninger.dart';
import 'package:sykthus/spill/meta.dart';
```

- [ ] **Step 2: Kjør testen og se at den feiler**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/okonomi_test.dart`
Expected: FAIL — «kaffe endret kassa direkte» (kaffekjøpet trekker 8 000 fra `s.penger`).

- [ ] **Step 3: Legg skjemagebyret på boka**

I `_skjema()` i `beslutninger.dart`, bytt `s.adminKost += gebyr;` med:

```dart
    s.bok.add(Post('Skjemagebyr', -gebyr, gruppe: 'Skjemagebyr'));
```

- [ ] **Step 4: Legg kaffe, kurs og prosjekt på boka**

I `_kaffe()`, bytt `s.penger -= 8000;` med:

```dart
          s.bok.add(const Post('Kaffemaskin', -8000));
```

I `_kurs()`, bytt `s.penger -= 6000;` med:

```dart
          s.bok.add(const Post('Kompetansehevingskurs', -6000));
```

I `_prosjekt()`, bytt de tre `s.penger -= …` med, i tur og orden:

```dart
          s.bok.add(const Post('Prosjektforslag avslått', -4000));
```
```dart
          s.bok.add(const Post('Omorganisering av vaktrommet', -12000));
```
```dart
        s.bok.add(const Post('Prosjektforslag ubesvart', -6000));
```

- [ ] **Step 5: Legg ansettelse, vikar og gata på boka**

I `plan_screen.dart`, `_ansettSykepleier()`: bytt `s.penger -= 400000;` med

```dart
      s.bok.add(Post('Ansettelse — $navn', -400000));
```

I `_ring()`: bytt `s.vikarKost += pris;` med

```dart
        s.bok.add(Post('Vikar «${t.navn}»', -pris, gruppe: 'Vikarer'));
```

og `s.gataKost += pris;` med

```dart
        s.bok.add(Post('${t.navn} (fra gata)', -pris, gruppe: 'Fra gata'));
```

- [ ] **Step 6: Oppdater avtrykket i `beslutninger_test.dart`**

`_avtrykk` leser `s.adminKost`, som ikke finnes lenger, og `s.penger`, som ikke lenger beveger seg. Bytt `beslutninger_test.dart:13-14` med:

```dart
/// Det avbruddene har lov til å røre. Endres ingen av disse, var utfallet
/// gratis — og da er regelen brutt.
List<int> _avtrykk(GameState s) => [s.disponibelt(), s.moral];
```

I testen «skjema: for sent gir dobbelt gebyr og dobbelt moraltap», bytt de to
`expect(s…adminKost, greaterThan(0))` med:

```dart
      expect(sITide.disponibelt(), lessThan(250000));
      expect(sForSent.disponibelt(), lessThan(250000));
```

- [ ] **Step 7: Kjør begge testfilene**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/okonomi_test.dart test/beslutninger_test.dart`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib app/test && git commit -m "feat: alle forpliktelser går på boka, ikke rett i kassa"
```

---

## Task 3: `morgenOppgjor` gjør opp boka

**Files:**
- Modify: `app/lib/spill/simulering.dart:170-215` (`RapportData`, `morgenOppgjor`) og `:287-307` (prosjektgruppas sluttregning)
- Modify: `app/lib/spill/game_state.dart` — slett `class Kostnader` og `nattKostnader()`
- Test: `app/test/simulering_test.dart`, `app/test/okonomi_test.dart`

**Interfaces:**
- Consumes: `Post`, `bok`, `inngaende` fra Task 1.
- Produces: `RapportData.poster` (`List<Post>`), `RapportData.inngaende` (`int`), `RapportData.netto` (`int`), og getterne `RapportData.inntekt` / `RapportData.utgifter` (`int`). Task 5 tegner rapporten fra disse.

**Bakgrunn:** `morgenOppgjor` har i dag to lekkasjer. Nattens fire direkte trekk (ryddet i Task 2) var den ene. Den andre er prosjektgruppas sluttfaktura på `simulering.dart:303` — den trekkes fra `s.penger` *etter* `s.penger += netto` og *etter* `s.hist.add(...)`, så den er verken med i nattens resultat eller i grafen. Nå blir den en post som alle andre.

- [ ] **Step 1: Skriv den feilende testen**

Legg til i `app/test/okonomi_test.dart`:

```dart
  test('regnskapet går opp: inngående + netto = kassa, og linjene summerer', () {
    for (var run = 0; run < 100; run++) {
      final s = GameState();
      s.natt = 1 + rnd(8);
      s.nyKveld();
      s.bok.add(const Post('Vikar «Bjørn»', -14500, gruppe: 'Vikarer'));
      final inn = s.inngaende;

      final r = simulerNatt(s);
      final data = morgenOppgjor(s, r);

      expect(s.penger, inn + data.netto,
          reason: 'kassa skal flytte seg nøyaktig så mye som oppgjøret sier');
      expect(data.inngaende, inn);
      expect(data.poster.fold<int>(0, (sum, p) => sum + p.belop), data.netto,
          reason: 'linjene rapporten viser skal summere til netto');
      expect(data.netto, data.inntekt - data.utgifter);
      expect(s.hist.last, s.penger);
      expect(s.bok, isEmpty, reason: 'boka skal tømmes, ellers teller '
          'disponibelt() nattens poster to ganger på rapportskjermen');
    }
  });
```

Legg til importen:

```dart
import 'package:sykthus/spill/simulering.dart';
```

- [ ] **Step 2: Kjør testen og se at den feiler**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/okonomi_test.dart`
Expected: FAIL — «The getter 'poster' isn't defined for the class 'RapportData'».

- [ ] **Step 3: (utgår — gjort i Task 1)**

`class Kostnader` og `nattKostnader()` ble slettet i Task 1: de leste feltene som
forsvant der, og bor i samme fil, så `game_state.dart` kompilerte ikke uten.
Bekreft at de er borte (`grep -rn "nattKostnader\|class Kostnader" app/lib`) og
gå videre. Er de der, slett dem nå.

- [ ] **Step 4: Skriv om `RapportData`**

I `simulering.dart`, erstatt feltene `k`, `inntekt`, `utgifter` og `rente` med `poster` og `inngaende`:

```dart
class RapportData {
  final NattResultat res;

  /// Kassa da kvelden begynte.
  final int inngaende;

  /// Alle linjene i nattens oppgjør, i den rekkefølgen de oppsto.
  final List<Post> poster;

  final int netto, dPoeng, kutt;
  final List<String> nyeSyke, nyeSluttet;
  final bool konkurs;

  const RapportData({
    required this.res,
    required this.inngaende,
    required this.poster,
    required this.netto,
    required this.dPoeng,
    required this.kutt,
    required this.nyeSyke,
    required this.nyeSluttet,
    required this.konkurs,
  });

  int get inntekt =>
      poster.where((p) => p.belop > 0).fold(0, (sum, p) => sum + p.belop);

  int get utgifter =>
      -poster.where((p) => p.belop < 0).fold(0, (sum, p) => sum + p.belop);
}
```

- [ ] **Step 5: Skriv om oppgjøret i `morgenOppgjor`**

Erstatt `simulering.dart:194-202` (fra `final k = s.nattKostnader();` til og med `s.hist.add(s.penger);`) med:

```dart
RapportData morgenOppgjor(GameState s, NattResultat r) {
  // 1. Postene som først er kjent nå: bemanningen slik den sto 23:00, og det
  //    natta selv fant på. Alt spilleren forpliktet seg til i kveld ligger
  //    allerede på boka.
  s.bok.add(Post('Refusjon — ${r.behandlet} pasienter', r.behandlet * s.refusjon));
  s.bok.add(Post('Lønn — ${s.paaVakt().length} på vakt', -s.paaVakt().length * s.lonn));

  final amf = s.ansatte.where((a) => a.amf && a.status != 'sykemeldt').length;
  if (amf > 0) s.bok.add(Post('⚡-tillegg ×$amf', -amf * 1500));
  if (s.kaffe && !s.harFastKaffe) {
    s.bok.add(const Post('Kaffe til vaktrommet', -1200));
  }
  if (s.taskforcer > 0) {
    s.bok.add(Post('Prosjektgruppa ×${s.taskforcer}',
        -s.taskforceKost * s.taskforcer));
  }
  if (r.ekstraKost > 0) s.bok.add(Post('Nattens uhell', -r.ekstraKost));

  // 2. Renter regnes av den inngående balansen — som før, der renta ble regnet
  //    før kassa ble oppdatert.
  if (s.inngaende < 0) {
    s.bok.add(Post('Renter på overtrekk', -(s.inngaende.abs() * 0.15).round()));
  }

  // 3. Balansen slik den ligger an nå, før prosjektgruppas eventuelle
  //    sluttfaktura. Konkurs og «det går bra»-måleren leser denne, ikke det
  //    endelige oppgjøret — det er samme rekkefølge som før, der sluttfakturaen
  //    ble trukket etter at netto var regnet ut.
  final forelopigNetto = s.bok.fold(0, (sum, p) => sum + p.belop);
  final forelopig = s.inngaende + forelopigNetto;
  final konkurs = forelopig < -150000;
```

**Rekkefølgen er ikke valgfri.** `braDelta` (`simulering.dart:210-214`) leser
`netto`, og `s.garBra` settes av den før avis-grenene sjekker `s.garBra >= 80`.
Flyttes oppgjøret til slutt uten videre, leser `braDelta` en verdi som ikke
finnes ennå. Bytt derfor `(netto > 0 ? 4 : -5)` i `braDelta` med:

```dart
      (forelopigNetto > 0 ? 4 : -5);
```

Det bevarer dagens oppførsel nøyaktig: `braDelta` så aldri sluttfakturaen før
heller, siden den ble trukket fra `s.penger` etter at `netto` var regnet ut.

- [ ] **Step 6: Flytt sluttfakturaen inn i boka**

I samme funksjon, bytt `final konkurs = s.penger < -150000;` (`simulering.dart:287`) og `var kutt = 0;` — `konkurs` er nå definert i Step 5, så bare `var kutt = 0;` skal stå igjen der.

I sluttregning-grenen, bytt `s.penger -= regning;` med:

```dart
      s.bok.add(Post('Sluttfaktura — prosjektgruppa', -regning));
```

I gren fire, bytt `} else if (s.penger > 330000 || s.garBra >= 80) {` med:

```dart
    } else if (forelopig > 330000 || s.garBra >= 80) {
```

- [ ] **Step 7: Gjør opp til slutt**

Rett før `return RapportData(` på slutten av `morgenOppgjor`, legg inn:

```dart
  // 4. Ett oppgjør, ett sted. Boka tømmes så disponibelt() ikke teller
  //    nattens poster to ganger på rapportskjermen.
  final poster = List<Post>.from(s.bok);
  final netto = s.bok.fold(0, (sum, p) => sum + p.belop);
  s.penger += netto;
  s.hist.add(s.penger);
  s.bok.clear();
```

`netto` her er det endelige tallet, inkludert en eventuell sluttfaktura —
`forelopigNetto` fra Step 5 brukes bare av `braDelta` og konkurs-sjekken.

og oppdater kallet:

```dart
  return RapportData(
    res: r,
    inngaende: s.inngaende,
    poster: poster,
    netto: netto,
    dPoeng: dPoeng,
    kutt: kutt,
    nyeSyke: nyeSyke,
    nyeSluttet: nyeSluttet,
    konkurs: konkurs,
  );
```

`dPoeng`-blokka og `braDelta` står som de er, men flyttes om nødvendig slik at
`netto` er definert før `braDelta` bruker den.

- [ ] **Step 8: Fjern den utdaterte nattkostnad-testen**

Slett testen «nattkostnader: børsprisene er låst, resten regnes ut»
(`simulering_test.dart:27-48`) — `nattKostnader()` finnes ikke lenger, og
invarianten er erstattet av regnskapstesten i Step 1.

I testen «morgenOppgjor: penger og poeng oppdateres riktig», bytt
`expect(data.netto, data.inntekt - data.utgifter - data.rente);` med:

```dart
      expect(data.netto, data.inntekt - data.utgifter);
```

- [ ] **Step 9: Kjør hele suiten**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test`
Expected: PASS. `plan_screen.dart:778` (`_kostnadFot`) er fortsatt rød i analyse — den fjernes i Task 4.

- [ ] **Step 10: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib app/test && git commit -m "feat: morgenoppgjøret gjør opp boka — sluttfakturaen med"
```

---

## Task 4: Kassa alltid synlig, og bare ett pengetall på Børsen

**Files:**
- Modify: `app/lib/widgets/felles.dart:8-48` (`Topplinje`)
- Modify: `app/lib/skjermer/plan_screen.dart:250` og `:262`, `:776-804` (`_kostnadFot`)
- Modify: `app/lib/skjermer/natt_screen.dart:133`

**Interfaces:**
- Consumes: `GameState.disponibelt()` fra Task 1.
- Produces: `Topplinje({required GameState s})` — parameteren `visPenger` finnes ikke lenger.

- [ ] **Step 1: Skriv om `Topplinje`**

Erstatt doc-kommentaren og klassehodet (`felles.dart:8-14`) med:

```dart
/// Toppstripa: natt, kasse, poeng og avvik.
///
/// Kassa viser [GameState.disponibelt] — det du står igjen med hvis natta
/// slutter nå. Den er synlig hele veien, også under Vaktbørsen, så et trykk på
/// «Ansett» på 400 000 faktisk kan ses. Før dette var den skjult om kvelden, og
/// da forsvant beløpet fra et tall spilleren ikke kunne se.
class Topplinje extends StatelessWidget {
  final GameState s;
  const Topplinje({super.key, required this.s});
```

Erstatt `visPenger`-uttrykket (`felles.dart:39-48`) med:

```dart
                child: Text('💰 ${kr(s.disponibelt())}',
                    overflow: TextOverflow.ellipsis,
                    style: mono.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: s.disponibelt() >= 0 ? Farger.gul : Farger.rod)),
```

- [ ] **Step 2: Oppdater de tre kallstedene**

`plan_screen.dart:250`: `Topplinje(s: s, visPenger: false),` → `Topplinje(s: s),`
`natt_screen.dart:133`: `Topplinje(s: s, visPenger: false),` → `Topplinje(s: s),`
`rapport_screen.dart:48` står allerede som `Topplinje(s: s),`.

- [ ] **Step 3: Fjern `_kostnadFot`**

Slett metoden `_kostnadFot()` (`plan_screen.dart:776-804`) og kallet til den
(`plan_screen.dart:262`). Den viste «Kostnad i natt» — en annen delmengde av
økonomien enn kassa, og to konkurrerende pengetall på samme skjerm er nettopp
det denne runden skal bli kvitt.

- [ ] **Step 4: Kjør analyse og tester**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter analyze && /c/Users/toble/flutter/bin/flutter test`
Expected: «No issues found!» og alle tester grønne.

- [ ] **Step 5: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib && git commit -m "feat: kassa synlig hele veien, ett pengetall på Børsen"
```

---

## Task 5: Morgenrapporten som en kvittering som går opp

**Files:**
- Modify: `app/lib/skjermer/rapport_screen.dart:37-90` (Økonomi-panelet)

**Interfaces:**
- Consumes: `RapportData.inngaende`, `.poster`, `.netto` fra Task 3.
- Produces: ingen.

- [ ] **Step 1: Bytt ut Økonomi-panelet**

Erstatt `Panel(tittel: 'Økonomi', …)` (`rapport_screen.dart:73-90`) med:

```dart
              Panel(
                tittel: 'Oppgjør natt ${s.natt}',
                hint: 'alt, denne gangen',
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _linje('Inngikk natta', data.inngaende, Farger.dus),
                      const Divider(color: Farger.linje, height: 14),
                      for (final p in _gruppert(data.poster))
                        _linje(p.tekst, p.belop,
                            p.belop >= 0 ? Farger.gronn : Farger.rod),
                      const Divider(color: Farger.linje, height: 14),
                      _linje('Står igjen', s.penger,
                          s.penger >= 0 ? Farger.gronn : Farger.rod,
                          fet: true),
                      const SizedBox(height: 12),
                      Sparkline(hist: s.hist),
                    ],
                  ),
                ),
              ),
```

- [ ] **Step 2: Legg til hjelperne**

Rett over `Widget _okBar(` i `_RapportScreenState`:

```dart
  /// Like poster slås sammen: fire vikarer blir én «Vikarer ×4»-linje.
  /// Rekkefølgen følger første gang gruppa dukket opp i boka.
  List<Post> _gruppert(List<Post> poster) {
    final sum = <String, int>{};
    final ant = <String, int>{};
    for (final p in poster) {
      final n = p.gruppe ?? p.tekst;
      sum[n] = (sum[n] ?? 0) + p.belop;
      ant[n] = (ant[n] ?? 0) + 1;
    }
    return [
      for (final n in sum.keys)
        Post(ant[n]! > 1 ? '$n ×${ant[n]}' : n, sum[n]!),
    ];
  }

  Widget _linje(String tekst, int belop, Color farge, {bool fet = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(tekst,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12.5,
                    color: fet ? Farger.tekst : Farger.dus,
                    fontWeight: fet ? FontWeight.w700 : FontWeight.w400)),
          ),
          const SizedBox(width: 8),
          Text('${belop > 0 ? '+' : ''}${kr(belop)}',
              style: mono.copyWith(
                  fontSize: fet ? 14 : 12.5,
                  fontWeight: fet ? FontWeight.w800 : FontWeight.w400,
                  color: farge)),
        ],
      ),
    );
  }
```

Slett `_okBar` og `final maks = …` (`rapport_screen.dart:39`, `:158-181`) — ingen
bruker dem lenger. `final maks` var det eneste stedet `max` ble brukt i fila, så
`import 'dart:math';` (`rapport_screen.dart:1`) blir ubrukt og må slettes, ellers
klager `flutter analyze`.

`Post` kommer fra `game_state.dart`, som allerede er importert. Ingen ny import.

- [ ] **Step 3: Kjør analyse og tester**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter analyze && /c/Users/toble/flutter/bin/flutter test`
Expected: «No issues found!», alle tester grønne.

- [ ] **Step 4: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib && git commit -m "feat: morgenrapporten viser åpningsbalanse, linjer og sluttbalanse"
```

---

## Task 6: Kapasiteten delt i grønt og rødt

**Files:**
- Modify: `app/lib/spill/game_state.dart:159-191` — slett `Gruppe` og `grupper()`, skriv om `kapasitet()` og `egenKapasitet()`
- Test: `app/test/kapasitet_test.dart` (ny)

**Interfaces:**
- Consumes: ingenting fra tidligere tasks.
- Produces: `GameState.gronnKap()` (`int`), `GameState.rodKap()` (`int`), feltene `GameState.kapTrekk` (`int`) og `GameState.studenter` (`int`). Task 7 tegner baren fra `gronnKap`/`rodKap`; task 11–13 bruker `kapTrekk` og `studenter`.

**Invariant:** `gronnKap() + rodKap() == kapasitet()`, og totalen skal være uendret fra dagens tall når `kapTrekk` og `studenter` er null.

- [ ] **Step 1: Skriv den feilende testen**

Opprett `app/test/kapasitet_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sykthus/spill/game_state.dart';
import 'package:sykthus/spill/meta.dart';

void main() {
  setUp(() => meta.kjopte.clear());

  test('grønt + rødt er alltid hele kapasiteten', () {
    final s = GameState();
    s.ansatte[0].amf = true;
    s.ansatte[1].status = 'sliten';
    s.ansatte[2].status = 'sliten';
    s.ansatte[2].amf = true;
    s.vikarer = 2;
    s.gatefolk = 3;
    s.studenter = 2;
    s.kapTrekk = 4;

    expect(s.gronnKap() + s.rodKap(), s.kapasitet());
  });

  test('grønt er egne folk, rødt er alt du har skaffet deg', () {
    final s = GameState();
    // 6 friske pleiere à 4 = 24, ingenting leid.
    expect(s.gronnKap(), 24);
    expect(s.rodKap(), 0);
    expect(s.kapasitet(), 24);

    // ⚡ deler pleieren: 4 grønne (det hun uansett yter) + 4 røde (det du
    // presser ut mot 35 % sykemeldingsrisiko).
    s.ansatte[0].amf = true;
    expect(s.gronnKap(), 24);
    expect(s.rodKap(), 4);
    expect(s.kapasitet(), 28, reason: 'en ⚡-pleier gir 8 totalt, som før');

    // En sliten ⚡-pleier gir 3 grønne + 5 røde — fortsatt 8.
    s.ansatte[1].status = 'sliten';
    s.ansatte[1].amf = true;
    expect(s.gronnKap(), 23);
    expect(s.rodKap(), 9);
    expect(s.kapasitet(), 32);

    // Innleide er rene røde.
    s.vikarer = 2;
    s.gatefolk = 1;
    s.studenter = 2;
    expect(s.rodKap(), 9 + 6 + 1 + 4);
  });

  test('kapTrekk spiser av det grønne og aldri under null', () {
    final s = GameState();
    s.kapTrekk = 4;
    expect(s.gronnKap(), 20);
    s.kapTrekk = 999;
    expect(s.gronnKap(), 0);
  });
}
```

- [ ] **Step 2: Kjør testen og se at den feiler**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/kapasitet_test.dart`
Expected: FAIL — «The setter 'studenter' isn't defined».

- [ ] **Step 3: Legg til de to feltene**

I `GameState`, rett under `int gatefolk = 0;`:

```dart
  /// Praksisstudenter i natt: +2 hver, og de er røde — de er lånt bort til deg
  /// mot at noen bruker natta på å veilede dem. Nullstilles av [nyKveld].
  int studenter = 0;

  /// Midlertidig kapasitetstap i natt: papirkaos, en seng som er opptatt av en
  /// betalende pasient. Spiser av det grønne. Nullstilles av [nyKveld].
  int kapTrekk = 0;
```

- [ ] **Step 4: Erstatt `Gruppe`, `grupper()`, `kapasitet()` og `egenKapasitet()`**

Slett `class Gruppe` (`game_state.dart:67-73`), `grupper()` (`:163-175`),
`kapasitet()` (`:177`) og `egenKapasitet()` (`:159-161`). Sett inn i stedet:

```dart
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
```

- [ ] **Step 5: Nullstill de nye feltene i `nyKveld()`**

Legg til i `nyKveld()`:

```dart
    studenter = 0;
    kapTrekk = 0;
```

- [ ] **Step 6: Kjør testene**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/kapasitet_test.dart test/simulering_test.dart`
Expected: PASS. `simulering_test.dart:12` («6 friske pleiere à 4» = 24) og `:24` skal fortsatt stemme — totalen er uendret.

`plan_screen.dart:632` (`Kapasitetsbar(grupper: s.grupper(), …)`) er nå rød. Den fjernes i Task 7.

- [ ] **Step 7: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib app/test && git commit -m "feat: kapasiteten delt i grønt (egne) og rødt (skaffet)"
```

---

## Task 7: Bunnbaren

**Files:**
- Modify: `app/lib/widgets/vektor.dart:8-113` — slett `Kapasitetsbar` og `_KapasitetsbarPainter`, legg til `Bunnbar`
- Modify: `app/lib/skjermer/plan_screen.dart` — fjern `_kapTiles` (`:257`, `:280-326`), fjern baren og domslinja i `_egneFolkPanel` (`:570-579`, `:632-638`), legg `Bunnbar` inn i `build`

**Interfaces:**
- Consumes: `GameState.gronnKap()`, `.rodKap()`, `.forventetPasienter()` fra Task 6.
- Produces: `Bunnbar({required int gronn, required int rod, required int behov})`.

- [ ] **Step 1: Skriv `Bunnbar` i `vektor.dart`**

Slett `Kapasitetsbar` og `_KapasitetsbarPainter` i sin helhet, og sett inn:

```dart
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
      RRect.fromRectAndRadius(
          Rect.fromLTWH(mx - 1.5, top - 4, 3, h + 8), const Radius.circular(2)),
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
    if (maksX != null) dx = dx.clamp(0.0, maksX - tp.width);
    tp.paint(canvas, Offset(dx, senter && maksX == null ? p.dy - tp.height / 2 : p.dy));
  }

  @override
  bool shouldRepaint(_BunnbarPainter old) =>
      old.gronn != gronn || old.rod != rod || old.behov != behov;
}
```

- [ ] **Step 2: Fest baren nederst på Vaktbørsen**

I `plan_screen.dart`, `build()`: fjern `_kapTiles(),` fra `Column`-lista
(`:257`), og legg `Bunnbar` mellom `SizedBox` og startknappen (`:267-268`):

```dart
                  const SizedBox(height: 10),
                  Bunnbar(
                    gronn: s.gronnKap(),
                    rod: s.rodKap(),
                    behov: s.forventetPasienter(),
                  ),
                  PrimarKnapp(tekst: 'Start vakta nå →', onPressed: _start),
```

- [ ] **Step 3: Rydd duplikatet i `_egneFolkPanel`**

Slett `_kapTiles()` og `_statFlis()` (`:280-326`). I `_egneFolkPanel()`: slett
`final pas = …`, `final kap = …`, `final domFarge = …` og `final dom = …`
(`:570-579`), og slett `Kapasitetsbar(...)`, `const SizedBox(height: 6)` og
`Align(... 'Kapasitet $kap av ~$pas · $dom' ...)` (`:632-638`). Behold
`harMaskin`. Bunnbaren er nå eneste sted kapasitet vises.

- [ ] **Step 4: Kjør analyse og tester**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter analyze && /c/Users/toble/flutter/bin/flutter test`
Expected: «No issues found!», alle tester grønne.

- [ ] **Step 5: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib && git commit -m "feat: bunnbaren låst nederst — kapasitet mot forventning, ett sted"
```

---

## Task 8: Skjemaet får to valg, og nekting får en regning

**Files:**
- Modify: `app/lib/spill/game_state.dart` — felt `uleverteSkjema`
- Modify: `app/lib/spill/beslutninger.dart:84-106` (`_skjema`)
- Modify: `app/lib/spill/simulering.dart` (`morgenOppgjor`) — tilsynssaken
- Test: `app/test/beslutninger_test.dart`, `app/test/widget_test.dart:55`, `:75`

**Interfaces:**
- Consumes: `Post`, `bok` fra Task 1.
- Produces: `GameState.uleverteSkjema` (`int`).

- [ ] **Step 1: Skriv de feilende testene**

Legg til i `beslutninger_test.dart`:

```dart
  test('hvert eneste avbrudd har nøyaktig to valg', () {
    for (final id in alleAvbrudd) {
      expect(byggAvbrudd(id, _rigg()).valg.length, 2,
          reason: '«$id» skal ha to valg. Ingenting skal poppe opp som bare '
              'kan kvitteres bort.');
    }
  });

  test('skjema: å nekte er gratis i natt, men noteres', () {
    final s = _rigg();
    final a = byggAvbrudd('skjema', s);
    final nekt = a.valg.firstWhere((v) => v.tekst.contains('Ikke'));
    nekt.gjor(s);

    expect(s.disponibelt(), 250000, reason: 'nekting koster ikke kroner i natt');
    expect(s.moral, 73, reason: 'folk liker en sjef som sier nei til papir');
    expect(s.uleverteSkjema, 1);
  });

  test('skjema: å nøle er verre enn begge valgene', () {
    final s = _rigg();
    byggAvbrudd('skjema', s).ignorer(s);
    expect(s.moral, 70 - 4);
    expect(s.uleverteSkjema, 1, reason: 'nøling gir gebyret OG uleverte skjema');
    expect(s.disponibelt(), lessThan(250000));
  });
```

I testen «skjema: for sent gir dobbelt gebyr og dobbelt moraltap», bytt
`aITide.valg.single.gjor(sITide);` med:

```dart
      aITide.valg.firstWhere((v) => v.tekst == 'Signér').gjor(sITide);
```

- [ ] **Step 2: Kjør og se at de feiler**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/beslutninger_test.dart`
Expected: FAIL — «skjema skal ha to valg. Expected: <2> Actual: <1>».

- [ ] **Step 3: Legg til telleren**

I `GameState`, ved siden av `antSkjema`:

```dart
  /// Skjemaer du har nektet å signere, eller ikke rakk. Hvert morgenoppgjør er
  /// det en sjanse for at tilsynet tar tak i dem — regninga kommer aldri i
  /// natt, men den kommer.
  int uleverteSkjema = 0;
```

- [ ] **Step 4: Skriv om `_skjema`**

Erstatt hele `_skjema()` (`beslutninger.dart:84-106`) med:

```dart
/// Skjemaveldet. Enten betaler du gebyret, eller så nekter du og tar
/// moralgevinsten — mot at tilsynet en gang kommer og henter inn mellomlegget.
/// Rekker du ingen av delene, får du gebyret dobbelt *og* et ulevert skjema.
Avbrudd _skjema() {
  final grunngebyr = 500 + rnd(3) * 500; // 500 | 1 000 | 1 500

  Effekt signer(GameState s, {required bool iTide}) {
    final gebyr = grunngebyr * (iTide ? 1 : 2);
    final moralTap = iTide ? 2 : 4;
    s.bok.add(Post('Skjemagebyr', -gebyr, gruppe: 'Skjemagebyr'));
    s.moral = (s.moral - moralTap).clamp(0, 100);
    s.antSkjema++;
    if (!iTide) s.uleverteSkjema++;
    return Effekt(iTide
        ? 'Skjema signert: −${kr(gebyr)}, moral −$moralTap.'
        : 'Skjema ikke levert i tide! −${kr(gebyr)}, moral −$moralTap. '
            'Det står som ulevert.');
  }

  return Avbrudd(
    id: 'skjema',
    stempel: 'SKJEMA MÅ SIGNERES',
    tittel: velg(skjemaTitler),
    tekst: velg(skjemaTekster),
    valg: [
      Valg('Ikke signér', (s) {
        s.moral = (s.moral + 3).clamp(0, 100);
        s.uleverteSkjema++;
        return const Effekt(
            'Du nektet. Vaktrommet jubler. (moral +3) Tilsynet noterer.');
      }, fare: true),
      Valg('Signér', (s) => signer(s, iTide: true)),
    ],
    ignorer: (s) => signer(s, iTide: false),
  );
}
```

- [ ] **Step 5: Legg tilsynssaken i morgenoppgjøret**

I `morgenOppgjor`, rett etter renteposten (Task 3, Step 5):

```dart
  // Uleverte skjemaer tar tilsynet tak i før eller siden. Sjansen vokser med
  // haugen, men saken behandles under ett — så telleren nullstilles ved treff.
  if (s.uleverteSkjema > 0 &&
      rng.nextDouble() < min(0.6, 0.2 * s.uleverteSkjema)) {
    s.bok.add(const Post('Tilsyn etter ulevert skjema', -20000));
    s.uleverteSkjema = 0;
  }
```

- [ ] **Step 6: Rett opp `widget_test.dart`**

`widget_test.dart:55` og `:75` leser `s.adminKost`. Bytt begge med
`s.disponibelt()`:

```dart
    expect(s.disponibelt(), lessThan(250000));
```
```dart
    expect(s.disponibelt(), lessThanOrEqualTo(250000 - 1000));
```

Testen på linje ~50 heter «avbrudd: å signere kjører katalogens effekt» og
trykker på en knapp i overlayet. Sjekk at den finner `Signér` og ikke bare
«første knapp» — `Ikke signér` ligger nå først. Bytt eventuelt
`find.byType(SmaKnapp).first` med `find.widgetWithText(SmaKnapp, 'Signér')`.

- [ ] **Step 7: Kjør hele suiten**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test`
Expected: PASS.

- [ ] **Step 8: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib app/test && git commit -m "feat: skjemaet er et veddemål, ikke en kvittering"
```

---

## Task 9: `borteIgjen` erstatter `paaKurs`

**Files:**
- Modify: `app/lib/spill/game_state.dart` (`Ansatt`, `paaVakt`)
- Modify: `app/lib/spill/beslutninger.dart:65`, `:149-150`
- Modify: `app/lib/spill/simulering.dart:217-219`
- Test: `app/test/beslutninger_test.dart:111-120`

**Interfaces:**
- Consumes: ingenting.
- Produces: `Ansatt.borteIgjen` (`int`) — antall netter personen er borte. `paaKurs` finnes ikke lenger.

- [ ] **Step 1: Skriv den feilende testen**

Bytt testen «kurs sender nøyaktig to, og bare folk som faktisk er der»
(`beslutninger_test.dart:111-120`) med:

```dart
  test('kurs sender nøyaktig to, og bare folk som faktisk er der', () {
    final s = _rigg();
    s.ansatte[0].status = 'sykemeldt';
    s.ansatte[1].sluttet = true;
    byggAvbrudd('kurs', s).valg.firstWhere((v) => v.tekst.contains('Send')).gjor(s);

    final borte = s.ansatte.where((a) => a.borteIgjen > 0).toList();
    expect(borte.length, 2);
    expect(borte.every((a) => a.borteIgjen == 1), isTrue,
        reason: 'kurs varer én natt');
    expect(borte.any((a) => a.status == 'sykemeldt' || a.sluttet), isFalse);
  });

  test('borteIgjen telles ned i morgenoppgjøret', () {
    final s = _rigg();
    s.ansatte[0].borteIgjen = 3;
    expect(s.paaVakt().any((a) => a.navn == s.ansatte[0].navn), isFalse);

    morgenOppgjor(s, simulerNatt(s));
    expect(s.ansatte[0].borteIgjen, 2);
  });
```

Legg til importen `import 'package:sykthus/spill/simulering.dart';`.

- [ ] **Step 2: Kjør og se at den feiler**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/beslutninger_test.dart`
Expected: FAIL — «The getter 'borteIgjen' isn't defined for the class 'Ansatt'».

- [ ] **Step 3: Bytt feltet på `Ansatt`**

Bytt `bool paaKurs;` med:

```dart
  /// Netter personen er borte: kurs setter 1, ferie setter 4. Telles ned i
  /// [morgenOppgjor].
  int borteIgjen;
```

og i konstruktøren `this.paaKurs = false,` med `this.borteIgjen = 0,`. Oppdater
doc-kommentaren over feltet fra «Sendt på kurs: borte akkurat neste natt» til
«Borte fra vaktlista: kurs, ferie, eller lånt bort til nabosykehuset.»

- [ ] **Step 4: Oppdater de fire bruksstedene**

`game_state.dart` `paaVakt()`:

```dart
  List<Ansatt> paaVakt() => ansatte
      .where((a) => a.status != 'sykemeldt' && !a.sluttet && a.borteIgjen == 0)
      .toList();
```

`beslutninger.dart:65` (i `ledigeTilbud`): `&& !a.paaKurs` → `&& a.borteIgjen == 0`

`beslutninger.dart:149-150` (i `_kurs`):

```dart
            if (!a.sluttet && a.status != 'sykemeldt' && a.borteIgjen == 0 && n < 2) {
              a.borteIgjen = 1;
```

`simulering.dart:217-219`:

```dart
  // Folk som var borte (kurs, ferie) nærmer seg vaktlista igjen.
  for (final a in s.ansatte) {
    if (a.borteIgjen > 0) a.borteIgjen--;
  }
```

- [ ] **Step 5: Kjør hele suiten**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter analyze && /c/Users/toble/flutter/bin/flutter test`
Expected: «No issues found!», alle tester grønne.

- [ ] **Step 6: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib app/test && git commit -m "refactor: borteIgjen erstatter paaKurs — fravær kan vare flere netter"
```

---

## Task 10: `ekstraPasienter` og `vikarPaaslag`

**Files:**
- Modify: `app/lib/spill/game_state.dart` (`forventetPasienter`, `vikarPris`, `nyKveld`)
- Test: `app/test/kapasitet_test.dart`

**Interfaces:**
- Consumes: ingenting.
- Produces: `GameState.ekstraPasienter` (`int`), `GameState.vikarPaaslag` (`double`).

- [ ] **Step 1: Skriv den feilende testen**

Legg til i `kapasitet_test.dart`:

```dart
  test('AMK legger pasienter på anslaget, og nyKveld rydder', () {
    final s = GameState();
    final f0 = s.forventetPasienter();
    s.ekstraPasienter = 3;
    expect(s.forventetPasienter(), f0 + 3);
    s.nyKveld();
    expect(s.forventetPasienter(), f0);
  });

  test('nabosykehuset straffer med påslag på vikarprisen neste kveld', () {
    final s = GameState();
    final p0 = s.vikarPris();

    // Fornærmelsen skjer i kveld …
    s.vikarPaaslag = 0.15;
    expect(s.vikarPris(), p0, reason: 'påslaget gjelder først neste kveld');

    // … og svir neste kveld, når nyKveld gjør det aktivt.
    s.nyKveld();
    expect(s.aktivtPaaslag, 0.15);
    expect(s.vikarPaaslag, 0, reason: 'fornærmelsen er brukt opp');
    expect(s.vikarPris(), greaterThan(p0));

    // Kvelden etter er de over det.
    s.nyKveld();
    expect(s.aktivtPaaslag, 0);
    expect(s.vikarPris(), p0);
  });
```

- [ ] **Step 2: Kjør og se at den feiler**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/kapasitet_test.dart`
Expected: FAIL — «The setter 'ekstraPasienter' isn't defined».

- [ ] **Step 3: Legg til feltene**

I `GameState`, under `studenter`:

```dart
  /// Pasienter AMK har dyttet på deg i kveld, oppå anslaget. Nullstilles av
  /// [nyKveld].
  int ekstraPasienter = 0;

  /// Nabosykehuset er fornærmet: påslag som skal svi *neste* kveld. [nyKveld]
  /// flytter den over i [aktivtPaaslag] og tømmer denne.
  double vikarPaaslag = 0;

  /// Fornærmelsen fra i går, slik den gjelder i kveld. Det er denne
  /// [vikarPris] leser.
  double aktivtPaaslag = 0;
```

To felt, ikke ett: `nyKveld()` kjører i `PlanScreen.initState` *før* børsen
bygges. Setter avbruddet `vikarPaaslag` i kveld N og `nyKveld()` bare nullstilte
det, ville påslaget vært borte før prisen ble lest i kveld N+1. Derfor flytter
`nyKveld()` verdien over i stedet for å slette den.

- [ ] **Step 4: Bruk dem**

```dart
  int forventetPasienter() =>
      max(6, 12 + natt * 2 + _bolge[natt % _bolge.length]) + ekstraPasienter;
```

I `vikarPris()`, bytt returlinja:

```dart
    final pris = (vikarMin + (vikarMaks - vikarMin) * andel) * (1 + aktivtPaaslag);
    return (pris / 500).round() * 500;
```

I `nyKveld()` — flytt påslaget over, ikke slett det:

```dart
    ekstraPasienter = 0;
    aktivtPaaslag = vikarPaaslag;
    vikarPaaslag = 0;
```

- [ ] **Step 5: Kjør testene**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/kapasitet_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib app/test && git commit -m "feat: ekstraPasienter og nabosykehusets påslag"
```

---

## Task 11: Tre nye avbrudd — ferie, praksis, AMK

**Files:**
- Modify: `app/lib/spill/beslutninger.dart` (`alleAvbrudd`, `ledigeTilbud`, `byggAvbrudd`, tre nye funksjoner)

**Interfaces:**
- Consumes: `Post`/`bok` (Task 1), `borteIgjen` (Task 9), `studenter` (Task 6), `ekstraPasienter` (Task 10).
- Produces: id-ene `'ferie'`, `'praksis'`, `'amk'` i `alleAvbrudd`.

Testen «hvert eneste avbrudd har nøyaktig to valg» og «ingen gratis utvei» fra
Task 8 dekker disse automatisk så snart de står i `alleAvbrudd`.

- [ ] **Step 1: Utvid katalogen**

```dart
const alleAvbrudd = [
  'skjema', 'kaffe', 'kurs', 'prosjekt',
  'ferie', 'praksis', 'amk',
];
```

- [ ] **Step 2: Utvid `ledigeTilbud`**

Legg til i `ledigeTilbud`, før `return pool;`:

```dart
  if (s.natt >= 2 && tilstede >= 1 && !vist.contains('ferie')) pool.add('ferie');
  if (s.natt >= 2 && !vist.contains('praksis')) pool.add('praksis');
  if (!vist.contains('amk')) pool.add('amk');
```

- [ ] **Step 3: Utvid `byggAvbrudd`**

```dart
Avbrudd byggAvbrudd(String id, GameState s) => switch (id) {
      'skjema' => _skjema(),
      'kaffe' => _kaffe(),
      'kurs' => _kurs(),
      'prosjekt' => _prosjekt(),
      'ferie' => _ferie(s),
      'praksis' => _praksis(),
      'amk' => _amk(),
      _ => throw ArgumentError('ukjent avbrudd: $id'),
    };
```

- [ ] **Step 4: Skriv de tre avbruddene**

```dart
/// Ferie. Den grusomste av dem alle: nøler du, drar han uansett — og du får
/// moraltrekket i tillegg til hullet i vaktlista.
Avbrudd _ferie(GameState s) {
  final paa = s.paaVakt();
  final navn = paa.isEmpty ? 'Knut' : velg(paa).navn;

  void send(GameState st) {
    final a = st.ansatte.firstWhere((a) => a.navn == navn,
        orElse: () => st.ansatte.first);
    a.borteIgjen = 4;
  }

  return Avbrudd(
    id: 'ferie',
    stempel: 'FERIESØKNAD',
    tittel: '🏖 $navn har søkt om 4 dager',
    tekst: '«Det er sommer. Jeg har ikke hatt fri siden mars.» '
        'Han har rett. Det hjelper ikke.',
    valg: [
      Valg('Avslå', (st) {
        final a = st.ansatte.firstWhere((a) => a.navn == navn,
            orElse: () => st.ansatte.first);
        st.moral = (st.moral - 8).clamp(0, 100);
        if (a.status == 'frisk') a.status = 'sliten';
        return Effekt('Ferien avslått. $navn sier ingenting. (moral −8)');
      }, fare: true),
      Valg('Innvilg', (st) {
        send(st);
        st.moral = (st.moral + 6).clamp(0, 100);
        return Effekt('$navn har fri i fire netter. (moral +6)');
      }),
    ],
    ignorer: (st) {
      send(st);
      st.moral = (st.moral - 10).clamp(0, 100);
      return Effekt('Du svarte aldri på søknaden. $navn dro uansett. (moral −10)');
    },
  );
}

/// Praksisstudenter. Den eneste veien til gratis kapasitet i spillet — prisen
/// er at noen må bruke natta på å veilede dem.
Avbrudd _praksis() => Avbrudd(
      id: 'praksis',
      stempel: 'FRA HØGSKOLEN',
      tittel: '🎒 To studenter i praksis',
      tekst: 'De kan ta blodtrykk og trille senger. Noen må se dem i kortene '
          'hele natta. Høgskolen betaler 6 000 for plassen.',
      valg: [
        Valg('Nei takk', (s) {
          s.garBra = (s.garBra + 6).clamp(0, 100);
          return const Effekt(
              'Nei til studenter. «Avdelingen klarer seg fint.» («det går bra» +6)');
        }, fare: true),
        Valg('Ta imot (+6 000)', (s) {
          s.studenter += 2;
          s.bok.add(const Post('Praksisplass — høgskolen', 6000));
          s.moral = (s.moral - 8).clamp(0, 100);
          return const Effekt(
              'To studenter i natt: +4 kapasitet, +6 000. Noen må veilede. (moral −8)');
        }),
      ],
      ignorer: (s) {
        s.moral = (s.moral - 10).clamp(0, 100);
        return const Effekt(
            'Studentene møtte opp. Ingen visste om dem. De sto i gangen. (moral −10)');
      },
    );

/// AMK. Den eneste som flytter det gule merket mens du ser på.
Avbrudd _amk() => Avbrudd(
      id: 'amk',
      stempel: 'AMK PÅ TELEFONEN',
      tittel: '🚑 «Kan dere ta tre til?»',
      tekst: 'Nabomottaket har stengt. Tre pasienter står og venter på et svar '
          'du ikke har lyst til å gi.',
      valg: [
        Valg('Nei — vi er fulle', (s) {
          s.garBra = (s.garBra + 6).clamp(0, 100);
          return const Effekt(
              'Nei til AMK. Det ble notert at dere var «fulle». («det går bra» +6)');
        }),
        Valg('Ja — send dem', (s) {
          s.ekstraPasienter += 3;
          return const Effekt('Tre til på vei. Refusjon for dem du rekker.');
        }, fare: true),
      ],
      ignorer: (s) {
        s.ekstraPasienter += 3;
        s.moral = (s.moral - 6).clamp(0, 100);
        return const Effekt(
            'Du svarte ikke. De kom likevel. (+3 pasienter, moral −6)');
      },
    );
```

- [ ] **Step 5: Kjør testene**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/beslutninger_test.dart`
Expected: PASS — «hvert eneste avbrudd har nøyaktig to valg» og «ingen gratis utvei» dekker nå 7 avbrudd.

- [ ] **Step 6: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib && git commit -m "feat: avbrudd — ferie, praksis, AMK"
```

---

## Task 12: Tre nye avbrudd — journalsystemet, privat pasient, pressen

**Files:**
- Modify: `app/lib/spill/beslutninger.dart`

**Interfaces:**
- Consumes: `Post`/`bok` (Task 1), `kapTrekk` (Task 6).
- Produces: id-ene `'journal'`, `'privat'`, `'presse'`.

- [ ] **Step 1: Utvid katalog og gate**

```dart
const alleAvbrudd = [
  'skjema', 'kaffe', 'kurs', 'prosjekt',
  'ferie', 'praksis', 'amk',
  'journal', 'privat', 'presse',
];
```

I `ledigeTilbud`:

```dart
  if (s.natt >= 2 && !vist.contains('journal')) pool.add('journal');
  if (s.natt >= 3 && !vist.contains('privat')) pool.add('privat');
  if (s.alvorlige > 0 && !vist.contains('presse')) pool.add('presse');
```

I `byggAvbrudd`:

```dart
      'journal' => _journal(),
      'privat' => _privat(),
      'presse' => _presse(),
```

- [ ] **Step 2: Skriv de tre avbruddene**

Journalsystemet heter **Helseportalen** — oppdiktet, aldri et ekte produktnavn.

```dart
/// Journalsystemet. Det reneste penger-mot-kapasitet-valget i spillet.
Avbrudd _journal() => Avbrudd(
      id: 'journal',
      stempel: 'DRIFTSMELDING',
      tittel: '💻 Helseportalen er nede',
      tekst: '«Vi jobber med saken.» Leverandøren tilbyr hastesupport i natt '
          'for 15 000. Alternativet er penn og papir.',
      valg: [
        Valg('Papir (−4 kap.)', (s) {
          s.kapTrekk += 4;
          return const Effekt('Papir og penn. Alt tar dobbelt så lang tid. (−4 kapasitet)');
        }, fare: true),
        Valg('Hastesupport (−15 000)', (s) {
          s.bok.add(const Post('Hastesupport — Helseportalen', -15000));
          return const Effekt('Support kjøpt: −15 000. Det virket. Nesten med en gang.');
        }),
      ],
      ignorer: (s) {
        s.bok.add(const Post('Hastesupport — Helseportalen', -15000));
        s.kapTrekk += 4;
        return const Effekt(
            'Ingen tok avgjørelsen. Fakturaen kom likevel: −15 000, og −4 kapasitet.');
      },
    );

/// Privat pasient. Den skarpeste satiren i katalogen: du får 40 000 for en seng
/// du ikke har, måleren stiger fordi regnskapet ser bedre ut, og prisen betales
/// av noen i korridoren.
Avbrudd _privat() => Avbrudd(
      id: 'privat',
      stempel: 'HENVENDELSE',
      tittel: '💼 «Jeg betaler for en seng»',
      tekst: 'Han har forsikring og advokat. 40 000 for en natt. '
          'Sengen finnes. Den er bare ikke ledig.',
      valg: [
        Valg('Nei (−6 000)', (s) {
          s.bok.add(const Post('Ledelsens «bistand» etter avslag', -6000));
          s.moral = (s.moral + 6).clamp(0, 100);
          return const Effekt(
              'Du sa nei. Vaktrommet jubler (moral +6). Ledelsen sendte en regning (−6 000).');
        }),
        Valg('Ja (+40 000)', (s) {
          s.bok.add(const Post('Privat pasient', 40000));
          s.kapTrekk += 2;
          s.garBra = (s.garBra + 8).clamp(0, 100);
          return const Effekt(
              'Sengen er hans: +40 000, −2 kapasitet. Regnskapet ser strålende ut. («det går bra» +8)');
        }, fare: true),
      ],
      ignorer: (s) {
        s.kapTrekk += 2;
        return const Effekt(
            'Ingen svarte. Han la seg i sengen uansett. −2 kapasitet, ingen penger.');
      },
    );

/// Pressen. Eneste avbruddet som kan senke «det går bra»-måleren — og det
/// koster deg i kroner å være ærlig.
Avbrudd _presse() => Avbrudd(
      id: 'presse',
      stempel: 'PRESSEHENVENDELSE',
      tittel: '📰 «Stemmer det med korridorpasienter?»',
      tekst: 'Journalisten har tallene alt. Spørsmålet er bare hva du sier.',
      valg: [
        Valg('«Ingen kommentar»', (s) {
          s.garBra = (s.garBra + 8).clamp(0, 100);
          s.moral = (s.moral - 4).clamp(0, 100);
          return const Effekt(
              '«Ingen kommentar.» De ansatte leste det på nett. («det går bra» +8, moral −4)');
        }, fare: true),
        Valg('Svar ærlig (−10 000)', (s) {
          s.garBra = (s.garBra - 12).clamp(0, 100);
          s.bok.add(const Post('Kommunikasjonsbistand — pålagt', -10000));
          return const Effekt(
              'Du fortalte sannheten. Direktoratet sendte en kommunikasjonsrådgiver. (−10 000, «det går bra» −12)');
        }),
      ],
      ignorer: (s) {
        s.moral = (s.moral - 8).clamp(0, 100);
        return const Effekt(
            'Du svarte ikke. Saken kom på trykk med «ønsket ikke å uttale seg». (moral −8)');
      },
    );
```

- [ ] **Step 3: Kjør testene**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter test test/beslutninger_test.dart`
Expected: PASS — 10 avbrudd dekket.

- [ ] **Step 4: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib && git commit -m "feat: avbrudd — Helseportalen, privat pasient, pressen"
```

---

## Task 13: Tre nye avbrudd — nabosykehuset, tillitsvalgt, vondt i ryggen

**Files:**
- Modify: `app/lib/spill/beslutninger.dart`

**Interfaces:**
- Consumes: `Post`/`bok` (Task 1), `borteIgjen` (Task 9), `vikarPaaslag` (Task 10).
- Produces: id-ene `'nabo'`, `'tillitsvalgt'`, `'rygg'`. Etter denne tasken har `alleAvbrudd` 13 id-er.

- [ ] **Step 1: Utvid katalog og gate**

```dart
const alleAvbrudd = [
  'skjema', 'kaffe', 'kurs', 'prosjekt',
  'ferie', 'praksis', 'amk',
  'journal', 'privat', 'presse',
  'nabo', 'tillitsvalgt', 'rygg',
];
```

I `ledigeTilbud`:

```dart
  if (tilstede >= 3 && !vist.contains('nabo')) pool.add('nabo');
  if (s.natt >= 3 && !vist.contains('tillitsvalgt')) pool.add('tillitsvalgt');
  if (tilstede >= 1 && !vist.contains('rygg')) pool.add('rygg');
```

I `byggAvbrudd`:

```dart
      'nabo' => _nabo(s),
      'tillitsvalgt' => _tillitsvalgt(),
      'rygg' => _rygg(s),
```

- [ ] **Step 2: Skriv de tre avbruddene**

```dart
/// Nabosykehuset. Sier du nei, husker de det til i morgen.
Avbrudd _nabo(GameState s) {
  final paa = s.paaVakt();
  final navn = paa.isEmpty ? 'Bente' : velg(paa).navn;

  void laan(GameState st) {
    final a = st.ansatte.firstWhere((a) => a.navn == navn,
        orElse: () => st.ansatte.first);
    a.borteIgjen = 1;
  }

  return Avbrudd(
    id: 'nabo',
    stempel: 'NABOSYKEHUSET RINGER',
    tittel: '🏥 «Kan vi låne $navn i natt?»',
    tekst: 'De har det verre enn deg. De betaler 18 000. '
        'Du har fortsatt en avdeling å drive.',
    valg: [
      Valg('Nei', (st) {
        st.moral = (st.moral + 3).clamp(0, 100);
        st.vikarPaaslag = 0.15;
        return const Effekt(
            'Nei. De husker det — og napper vikarer først i morgen. (+15 % på børsen)');
      }, fare: true),
      Valg('Ja (+18 000)', (st) {
        laan(st);
        st.bok.add(const Post('Utlån til nabosykehuset', 18000));
        return Effekt('$navn er lånt bort: +18 000, og du er én mann kortere.');
      }),
    ],
    ignorer: (st) {
      laan(st);
      return Effekt(
          'De ringte sjefen din i stedet. $navn dro. Ingen betalte deg noe.');
    },
  );
}

/// Tillitsvalgt. Nøling er det eneste utfallet som gir deg begge straffene.
Avbrudd _tillitsvalgt() => Avbrudd(
      id: 'tillitsvalgt',
      stempel: 'TILLITSVALGT',
      tittel: '📋 Krav om nattillegg',
      tekst: '«Folk går på kne. Åtte tusen for natta, så står de i det.» '
          'Hun har protokollen klar.',
      valg: [
        Valg('Nei', (s) {
          s.moral = (s.moral - 10).clamp(0, 100);
          return const Effekt('Kravet avvist. Det ble stille i vaktrommet. (moral −10)');
        }, fare: true),
        Valg('Innvilg (−8 000)', (s) {
          s.bok.add(const Post('Nattillegg', -8000));
          s.moral = (s.moral + 12).clamp(0, 100);
          return const Effekt('Nattillegg innvilget: −8 000, moral +12.');
        }),
      ],
      ignorer: (s) {
        s.bok.add(const Post('Nattillegg — etter protokoll', -8000));
        s.moral = (s.moral - 10).clamp(0, 100);
        return const Effekt(
            'Du svarte ikke. Hun tok det videre. Du betalte likevel: −8 000, moral −10.');
      },
    );

/// Vondt i ryggen. Sender du henne hjem, mister du fire. Ber du henne stå,
/// mister du henne i tre netter.
Avbrudd _rygg(GameState s) {
  final paa = s.paaVakt();
  final navn = paa.isEmpty ? 'Kari' : velg(paa).navn;

  void hjem(GameState st) {
    final a = st.ansatte.firstWhere((a) => a.navn == navn,
        orElse: () => st.ansatte.first);
    a.borteIgjen = 1;
  }

  return Avbrudd(
    id: 'rygg',
    stempel: 'PÅ VAKTROMMET',
    tittel: '🩹 $navn har vondt i ryggen',
    tekst: '«Jeg klarer nok natta.» Hun sier det på en måte som gjør at du '
        'skjønner at hun ikke gjør det.',
    valg: [
      Valg('Stå natta', (st) {
        final a = st.ansatte.firstWhere((a) => a.navn == navn,
            orElse: () => st.ansatte.first);
        st.moral = (st.moral - 6).clamp(0, 100);
        a.status = 'sliten';
        return Effekt('$navn står natta. Hun ser ikke på deg. (moral −6)');
      }, fare: true),
      Valg('Send henne hjem', (st) {
        hjem(st);
        st.moral = (st.moral + 5).clamp(0, 100);
        return Effekt('$navn dro hjem. De andre så at du gjorde det. (moral +5, −4 kapasitet)');
      }),
    ],
    ignorer: (st) {
      hjem(st);
      st.moral = (st.moral - 6).clamp(0, 100);
      return Effekt('$navn gikk uten å si fra. (−4 kapasitet, moral −6)');
    },
  );
}
```

- [ ] **Step 3: Kjør hele suiten**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter analyze && /c/Users/toble/flutter/bin/flutter test`
Expected: «No issues found!», alle tester grønne, 13 avbrudd dekket av begge katalogtestene.

- [ ] **Step 4: Commit**

```bash
cd /c/Users/toble/sykthus && git add app/lib && git commit -m "feat: avbrudd — nabosykehuset, tillitsvalgt, vondt i ryggen"
```

---

## Task 14: Bygg APK og verifiser på telefon

**Files:**
- Ingen kodeendringer med mindre noe faller ut.

- [ ] **Step 1: Kjør alt**

Run: `cd /c/Users/toble/sykthus/app && /c/Users/toble/flutter/bin/flutter analyze && /c/Users/toble/flutter/bin/flutter test`
Expected: «No issues found!», alle tester grønne.

- [ ] **Step 2: Bygg APK**

Byggeskriptet setter Flutter, JDK 17 og Android SDK, og logger til `build_apk.log`.
Lange bygg må startes frakoblet — bakgrunnsmodus dreper prosessen etter 10 minutter:

```powershell
Start-Process powershell -ArgumentList '-File C:\Users\toble\sykthus\app\bygg_apk.ps1' -WindowStyle Hidden
```

Henger bygget uten framdrift (0 % CPU), rydd daemonene først:
`cd /c/Users/toble/sykthus/app/android && ./gradlew --stop`

- [ ] **Step 3: Installer og kjør på telefonen**

```bash
ADB=/c/Users/toble/android-sdk/platform-tools/adb.exe
$ADB install -r /c/Users/toble/sykthus/app/build/app/outputs/flutter-apk/app-release.apk
$ADB shell am start -n no.toble.sykthus/.MainActivity
```

- [ ] **Step 4: Spill én kveld og verifiser de fire punktene**

Sjekklista er hele poenget med runden:

1. Bunnbaren står låst nederst og ruller ikke bort. Ring inn en vikar: det røde vokser, hullet mot det gule merket krymper.
2. Kassa i toppstripa faller i det du trykker «Ring» og «Ansett».
3. Trykk «Ansett»: kassa faller med 400 000, og i morgenrapporten står «Ansettelse — «navn» −400 000» som egen linje.
4. Morgenrapporten summerer seg: inngikk natta + linjene = står igjen.
5. Et skjema popper opp med to knapper — «Ikke signér» og «Signér».
6. Ingen popup har bare én knapp.

- [ ] **Step 5: Commit APK-en er ikke nødvendig** — `*.apk` er gitignorert. Commit eventuelle rettelser fra Step 4 hver for seg.

---

## Egenkontroll av planen

**Spec-dekning:** Punkt 1 → Task 6, 7. Punkt 2 → Task 1–5. Punkt 3 → Task 2 (posten) + Task 4 (synligheten). Punkt 4 → Task 8 (skjemaet) + Task 9–13 (de ni nye). Testkravene i spec-en → Task 1, 3, 6, 8. Rekkefølgen i spec-en er fulgt.

**Avvik fra spec-en, med vilje:**

- Spec-ens tabell «Ny tilstand» manglet to felt som avbruddene faktisk trenger: `kapTrekk` (journalsystemet og privat pasient tar kapasitet uten at det er en person som blir borte) og `studenter` (praksis gir rød kapasitet uten å være innleid). Begge er lagt til i Task 6, og invarianten `gronnKap() + rodKap() == kapasitet()` holder fordi `kapTrekk` spiser av det grønne.
- Spec-en nevnte ikke prosjektgruppas sluttfaktura (`simulering.dart:303`). Den er den samme lekkasjen som punkt 2 handler om — trukket fra kassa etter oppgjøret, usynlig i både nattens resultat og grafen. Den blir en post i Task 3. Dette endrer balanseringen litt: sluttfakturaen på 75 000 lander nå i nattens netto og i sparklinen, der den før falt utenfor.
- Spec-en sa «vikarPaaslag brukes én kveld». Det viste seg å kollidere med at `nyKveld()` kjører før børsen bygges, så påslaget måtte deles i `vikarPaaslag` (settes i kveld N) og `aktivtPaaslag` (leses i kveld N+1). Se Task 10, Step 5.

**Rekkefølge-feller funnet i egenkontrollen, rettet inline:** `braDelta` leser `netto` før oppgjøret finnes (Task 3, Step 5 — løst med `forelopigNetto`), og `import 'dart:math'` i `rapport_screen.dart` blir ubrukt når `_okBar` ryker (Task 5, Step 2).

**Balansering er ikke med i denne planen.** Ni nye avbrudd dytter på `garBra`, `moral` og kassa på måter ingen har spilltestet. Terskelen på 80 for statskutt, moralkurven og tilsynets 20 % × 20 000 må justeres *etter* at Task 14 har vært på telefonen — ikke gjettes på nå.
