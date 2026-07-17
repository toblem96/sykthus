# Sykthus: tydelighet og ekte valg

**Dato:** 2026-07-16
**Omfang:** Fire endringer i Vaktbørsen og morgenoppgjøret, meldt inn etter spilltest på telefon.

## Problemet

Spilltest på Galaxy S24 (debug-bygg fra 16. juli) ga fire tilbakemeldinger:

1. Kapasitet og forventede pasienter kommer ikke tydelig nok fram.
2. Økonomien er rotete — mange tall, og spilleren kjenner ikke når hen tjener eller taper penger.
3. Ansettelse av sykepleier skal koste 400 000 kr.
4. Ingen pop-up skal ha bare én knapp. Alltid to valg som påvirker økonomi, kapasitet eller noe annet.

Rotårsaken bak punkt 2 og 3 er den samme, og den er strukturell: **pengene forlater kassa på to
måter som ikke snakker sammen.** Noen utgifter trekkes direkte (`s.penger -= 400000` ved
ansettelse, og likeens kaffemaskin, kurs, prosjektforslag). Andre bokføres på natta og gjøres opp
i `morgenOppgjor` via `nattKostnader()` (lønn, vikar, gata, skjemagebyr). Morgenrapportens
«Resultat natt N» regner bare med den andre gruppa. En ansettelse på 400 000 er derfor usynlig i
utgiftslinja, samtidig som kassa har falt med 400 000 — nattens resultat og bevegelsen i kassa
forteller to forskjellige historier. Oppå det er kassa skjult under hele Vaktbørsen
(`Topplinje(visPenger: false)`), så beløpet forsvinner fra et tall spilleren ikke kan se.
Punkt 3 var altså aldri en feil i beløpet. Det var en feil i synligheten.

## 1. Bunnbaren — kapasitet mot forventning

### Oppførsel

En grunn bar låst til bunnen av `PlanScreen`, rett over «Start vakta nå →», utenfor rullelista.
Den ruller aldri bort og oppdateres i samme setState som resten av børsen.

- **Grønt segment** — egne pleiere: 4 per frisk, 3 per sliten, pluss 4 for nattlege (`meta.har('fastlege')`).
- **Rødt segment** — kapasitet du har skaffet deg: de ekstra fra ⚡ (8 − grunnverdien, altså 4 for
  frisk og 5 for sliten), 3 per vikar, 1 per person fra gata.
- **Gult merke** — forventede pasienter, `forventetPasienter()`.
- **Skala** — `max(kapasitet, behov)`, som i dagens `_KapasitetsbarPainter`.

Konsekvensen av skalaen er hele poenget: er du underbemannet, står det gule merket helt til høyre,
og det tomme sporet mellom rød ende og merket **er** pasientene ingen tar imot. Ringer du inn en
vikar, vokser det røde og hullet lukkes. Er du overbemannet, havner merket inne i baren, og alt til
høyre for det er penger du brenner i overkant.

Foten under sporet: «16 egne · 6 leid» til venstre, og til høyre én av
«6 uten pleier» (rød) / «akkurat nok — så vidt» (grønn) / «5 i overkant — og dyrt» (gul).

### Hvorfor rødt for ⚡

Rødt betyr konsekvent «dette har du lånt, og det skal betales tilbake». En ⚡-pleier er dine egne
folk, men de fire ekstra er presset ut mot 35 % sykemeldingsrisiko. Å vise dem som grønne ville
skjult risikoen du har bygd inn i din egen bemanning.

### Kaffe

Kaffe gir **ikke** kapasitet og vises ikke i baren. Den fortsetter å kun senke sykemeldingssjansen
(`−0.06` i `morgenOppgjor`). Vurdert og avvist: 1 200 kr for +6 kapasitet ville vært absurd billig
mot en vikar til 14 500 for +3, og ville krevd ny balansering av noe som virker.

### Kode

- Ny widget `Bunnbar` i `widgets/vektor.dart`, tegnet med `CustomPainter` som dagens bar.
- To nye metoder på `GameState`: `gronnKap()` og `rodKap()`. Invariant: `gronnKap() + rodKap() ==
  kapasitet()` — samme totale kapasitet som i dag, bare delt i to. Dette skal dekkes av en test.
- `egenKapasitet()` (grunnlaget for `vikarPris()`) er et annet begrep og røres ikke.
- Fjernes fra `plan_screen.dart`: `_kapTiles()`, og `Kapasitetsbar` + «Kapasitet X av ~Y · dom»
  nederst i `_egneFolkPanel()`. Bunnbaren er eneste sted kapasitet vises på børsen — samme grep som
  med kassa: ett sted per tall.
- `Kapasitetsbar` og `_KapasitetsbarPainter` blir uten kallsted når `_egneFolkPanel` er ryddet, og
  slettes. `Bunnbar` erstatter dem; den er ikke en variant av dem.

## 2. Én bok — synlig kasse og et regnskap som går opp

### Oppførsel

Kassa står i `Topplinje` på alle skjermer, også Vaktbørsen, og teller synlig ned når du forplikter
penger. Tallet er **disponibelt** = `penger + summen av nattens bok`, altså «dette står du igjen med
hvis natta slutter nå». Under kvelden går det bare nedover; om morgenen kommer refusjonen inn.

Kassa blir samtidig det **eneste** pengetallet på Vaktbørsen. `_kostnadFot` («Kostnad i natt −X»)
fjernes: den viste en annen delmengde av økonomien enn kassa gjør, og to konkurrerende pengetall på
samme skjerm er nettopp det punkt 2 klager på. Ett tall under kvelden, ett fullt oppgjør om morgenen.

Morgenrapporten er et oppgjør som summerer seg eksakt:

```
Inngikk natta      250 000 kr
+ Refusjon          75 600 kr
− Lønn              30 000 kr
− Vikarer           48 000 kr
− Ansettelse       400 000 kr
− Skjemagebyr        1 500 kr
─────────────────────────────
Står igjen        −153 900 kr
```

### Kode

`Kostnader` (sju faste felt) erstattes av en bok:

```dart
class Post {
  final String tekst;   // «Vikar «Bjørn»», «Ansettelse — Nadia», «Tilsyn etter ulevert skjema»
  final int belop;      // positivt = inn, negativt = ut
  const Post(this.tekst, this.belop);
}
```

- `GameState.bok` — `List<Post>` for inneværende natt. Tømmes i `nyKveld()`.
- `GameState.inngaende` — `penger` ved kveldens start, settes i `nyKveld()`. Gir rapporten
  åpningsbalansen.
- `GameState.disponibelt()` — `penger + bok.fold(0, (s, p) => s + p.belop)`. Dette er tallet
  `Topplinje` viser.
- Ingen kode utenfor `morgenOppgjor` rører `s.penger` direkte. Dette gjelder også de fire som i dag
  trekker med én gang: ansettelse (400 000), kaffemaskin (8 000), kurs (6 000) og prosjektforslag
  (4 000 / 12 000 / 6 000).

**Når en post legges på boka** — regelen er om valget kan angres:

- **Straks, i det valget tas:** alt som er irreversibelt. Vikar, folk fra gata, ansettelse,
  kaffemaskin, kurs, prosjektforslag, skjemagebyr og utfallet av hvert avbrudd. Det er disse som
  får kassa til å falle mens du ser på — selve poenget med endringen.
- **I morgenoppgjøret:** alt som følger av bemanningen slik den står 23:00, og som kan skrus av og
  på helt til klokka går ut — lønn, ⚡-tillegget (1 500 per ⚡-pleier), kaffebestillingen (1 200),
  prosjektgruppa. Pluss det som først finnes da: refusjon, `ekstraKost` fra simuleringen, og renter.

`morgenOppgjor` legger til de siste postene, gjør opp (`netto = bok.sum`, `penger += netto`,
`hist.add(penger)`), flytter postene over i `RapportData` og **tømmer `bok`**. Uten tømmingen ville
`disponibelt()` telt nattens poster to ganger på rapportskjermen, siden `penger` da alt inneholder dem.

Rapporten grupperer like poster (fire vikarer blir én «Vikarer ×4»-linje) og lister dem under
åpningsbalansen. Invariant, dekket av test: `inngaende + netto == penger`, og linjene som vises
summerer til `netto`.

Renten (15 % ved overtrekk) blir en vanlig post, «Renter på overtrekk», beregnet av den **inngående**
balansen — som i dag, der renta regnes før `penger += netto`.

## 3. Ansettelse

Ingen endring i beløpet — det er allerede 400 000 (`plan_screen.dart:155`). Trekket flyttes fra
`s.penger -= 400000` til en post på boka, «Ansettelse — «navn»». Da faller kassa synlig i det du
trykker, og beløpet dukker opp som sin egen linje i morgenoppgjøret. Punktet er dermed løst av
endring 2.

## 4. Avbrudd: alltid to valg

### Regelen

Regelen i `beslutninger.dart` står: **ingen gratis utvei.** Hvert avbrudd har tre utfall — valg A,
valg B, og å la de to sekundene renne ut — og alle tre koster noe. Å nøle skal alltid koste mest.
Skjemaet brøt regelen ved å ha én knapp; det er den egentlige feilen i punkt 4.

### Skjemaet, rettet

| Utfall | Effekt |
|---|---|
| **Signér** | Gebyr 500–1 500, moral −2 |
| **Ikke signér** | 0 kr nå, moral +3, skjemaet noteres som ulevert |
| **Renner ut** | Dobbelt gebyr, moral −4, *og* skjemaet noteres som ulevert |

Å nekte er gratis i natt — regninga kommer senere. `GameState.uleverteSkjema` teller opp. I hvert
morgenoppgjør: sjanse `min(0.6, 0.2 × uleverteSkjema)` for en tilsynssak på 20 000 kr, ført som
posten «Tilsyn etter ulevert skjema». Ved treff nullstilles telleren (saken er behandlet).
Forventet kostnad ved å nekte ligger da rundt 4 000 mot 1 000 for å signere — du kjøper moral for
mellomlegget, og risikoen er synlig i regnskapet når den treffer.

Nøling er strengt verre enn begge valgene, som regelen krever.

### Ni nye avbrudd

Alle med to valg og et utfall for å nøle. Navn (Knut, Kari, Bente) er eksempler — koden trekker en
faktisk ansatt med `velg(s.paaVakt())`, aldri et hardkodet navn.

| Avbrudd | Valg A | Valg B | Renner ut | Gate |
|---|---|---|---|---|
| **Ferie: «Knut har søkt 4 dager»** | Innvilg: borte 4 netter, moral +6 | Avslå: moral −8, han blir «sliten» | Moral −10, han drar uansett | natt ≥ 2, ≥1 på vakt |
| **To studenter i praksis** | Ta imot: +4 rødt i natt, +6 000, moral −8 | Nei takk: «det går bra» +6 | Møter opp uten veileder: moral −10, 0 kapasitet | natt ≥ 2 |
| **AMK: kan dere ta tre til?** | Ja: `ekstraPasienter` +3, refusjon for dem du rekker | Nei: «det går bra» +6 | De kommer uansett: +3 og moral −6 | alltid |
| **Journalsystemet er nede** | Hastesupport: −15 000 | Kjør på papir: −4 kapasitet i natt | −15 000 *og* −4 | natt ≥ 2 |
| **Privat pasient vil kjøpe en seng** | Ja: +40 000, −2 kapasitet, «det går bra» +8 | Nei: moral +6, −6 000 fra ledelsen | Han ligger der alt: −2 kapasitet, −6 000 likevel, moral −4 | natt ≥ 3 |
| **VG spør om korridorpasienter** | Svar ærlig: «det går bra» −12, −10 000 | «Ingen kommentar»: «det går bra» +8, moral −4 | «Ønsket ikke å uttale seg»: «det går bra» +8, −10 000, moral −8 | `alvorlige > 0` |
| **Nabosykehuset vil låne Bente** | Ja: +18 000, −4 kapasitet | Nei: moral +3, `vikarPaaslag` = 0.15 neste kveld | De ringer over hodet ditt: Bente drar, 0 kr | ≥3 på vakt |
| **Tillitsvalgt krever nattillegg** | Ja: −8 000, moral +12 | Nei: moral −10 | −8 000 *og* moral −10 | natt ≥ 3 |
| **«Kari» vil hjem med vondt i ryggen** | Send hjem: −4 kapasitet, moral +5 | Be henne stå natta: moral −6, hun blir «sliten» — sykemeldingssjansen stiger 8 pp | Går uten å si fra: −4 og moral −6 | ≥1 på vakt |

Journalsystemet får et oppdiktet navn, ikke et ekte produktnavn — satiren treffer like hardt, og
appen skal selges på Play uten en navngitt leverandør i seg.

**Justert 17. juli:** «Be henne stå natta» lovet opprinnelig at sykemelding neste natt var «nesten
sikker». Det ville krevd et eget tvangsfelt på `Ansatt` — og nølingen måtte fått samme felt, ellers
ville det å ignorere blitt billigere enn å be henne stå. Spec-en er senket til det koden gjør:
hun blir «sliten», og sykemeldingssjansen stiger 8 pp. Føles valget for billig på telefonen, bygger
vi tvangen etterpå.

**Rettet 17. juli, etter kodegjennomgang:** de opprinnelige utfallene for privat pasient og pressen
brøt regelen om at nøling koster mest. Å ignorere privat pasient var *billigere i kroner* enn å si
nei (0 mot 6 000), og å ignorere pressen slapp unna hele regninga på 10 000. Begge er nå strengt
verst: nøling gir deg ulempene fra begge valg og fordelene fra ingen. Regelen er ikke
maskinsjekket på tvers av katalogen — den er ikke vektordominans (`ferie` sin «Avslå» gjør
pleieren sliten, mens nøling sender ham bort, og ingen av dem er verst på *alle* akser), så den er
låst med målrettede tester per avbrudd i stedet.

Totalt blir katalogen 13 avbrudd (skjema, kaffe, kurs, prosjekt + de ni over). `ledigeTilbud` viser
maks én av hver per kveld, så variasjonen kommer på tvers av netter.

### Ny tilstand

| Felt | Hvor | Hvorfor |
|---|---|---|
| `Ansatt.borteIgjen` (int) | `game_state.dart` | Ferie over flere netter. Erstatter `paaKurs` (bool): kurs setter 1, ferie setter 4. `paaVakt()` filtrerer på `borteIgjen > 0`, `morgenOppgjor` teller ned. |
| `GameState.ekstraPasienter` (int) | `game_state.dart` | AMK. `forventetPasienter()` legger det til. Nullstilles i `nyKveld()`. |
| `GameState.vikarPaaslag` (double) | `game_state.dart` | Nabosykehusets hevn. `vikarPris()` ganger med `1 + vikarPaaslag`. Brukes én kveld, nullstilles i `nyKveld()`. |
| `GameState.uleverteSkjema` (int) | `game_state.dart` | Tilsynsrisiko. Løper gjennom hele runden, nullstilles ved treff. |

## Testing

- `beslutninger_test.dart` går gjennom `alleAvbrudd` og verifiserer at hvert avbrudd har nøyaktig
  to valg, og at alle tre utfall (A, B, ignorer) endrer tilstanden. Utvides til de 13.
- Ny test: `gronnKap() + rodKap() == kapasitet()` for et utvalg bemanninger, inkludert ⚡ på sliten
  pleier.
- Ny test: `inngaende + netto == penger` etter `morgenOppgjor`, og at postene som vises summerer til
  `netto` — regnskapet skal gå opp.
- Ny test: ingen kode utenfor `morgenOppgjor` endrer `s.penger` (regresjonsvern mot at den gamle
  to-veis-lekkasjen sniker seg inn igjen).
- `flutter analyze` rent før APK bygges.

## Rekkefølge

1. Boka (`Post`, `bok`, `disponibelt`, `morgenOppgjor` skrevet om) — de andre endringene henger på den.
2. Synlig kasse i `Topplinje`.
3. `gronnKap`/`rodKap` + `Bunnbar`, og fjerning av `_kapTiles` og duplikatet i `_egneFolkPanel`.
4. Skjemaet: to valg + tilsynsmekanikken.
5. Ny tilstand (`borteIgjen`, `ekstraPasienter`, `vikarPaaslag`, `uleverteSkjema`).
6. De ni nye avbruddene.

## Utenfor omfang

- Flere økonomi-avbrudd enn de ni. Vi tar disse først og kjenner på rytmen på telefonen.
- Balansering av `garBra`-terskelen (80 → statskutt) mot at ni nye avbrudd nå dytter på måleren.
  Må spilltestes etterpå, ikke gjettes på nå.
- Release-signering med egen nøkkel. Fortsatt debug-nøkkel til Play-kontoen finnes.
