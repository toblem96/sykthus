# Sykthus på Google Play — framdriftsplan

**Skrevet:** 17. juli 2026
**Valgt kurs:** personlig utviklerkonto · gratis ved lansering · kjøp i appen når vi vil ta betalt

## Beslutningene, og hvorfor

**Personlig konto, ikke organisasjon.** Organisasjonskonto er fritatt fra 12-testerkravet, men
fritaket står ingen steder skriftlig hos Google — det følger bare av at regelen deres kun nevner
personlige kontoer. Prisen for å slippe unna en utelatelse: ENK i Enhetsregisteret koster
[2 181 kr digitalt](https://www.brreg.no/en/how-can-we-help-you/fees-for-registration/) (gratis
fram til 2024 — halve internett tar feil om dette), og drar med seg næringsoppgave og
bokføringsplikt hvert år, for alltid. Raskere er det heller ikke: D-U-N-S tar 5–15 virkedager og
org-verifisering 10–20, mot 14 dagers test + inntil 7 dagers vurdering. Personlig konto koster
25 USD. Punktum.

**Gratis er en enveisdør.** [Google](https://support.google.com/googleplay/android-developer/answer/6334373)
lar deg gjøre en betalt app gratis, aldri motsatt. Vil vi ta betalt senere, må det skje som **kjøp
i appen** — samme pakkenavn, samme anmeldelser. Det krever Play Billing-integrasjon og et
designvalg om hva som skal ligge bak betalingsmuren. Ikke tatt ennå, og ikke nødvendig for
lansering.

**12-testerkravet er en gave.** [Personlige kontoer opprettet etter 13. november 2023](https://support.google.com/googleplay/android-developer/answer/14151465)
må kjøre lukket test med 12 testere påmeldt i 14 **sammenhengende** dager. Google måler faktisk
bruk, ikke installasjoner. Vi trenger de fjorten dagene uansett: ni nye avbrudd har aldri vært
balansert mot hverandre, og «det går bra»-terskelen på 80 er gjettet, ikke målt.

---

## Fase 0 — Blokkere i koden

Alt her kan gjøres nå, uavhengig av Google. To av dem stopper publisering helt.

| # | Sak | Hvorfor |
|---|---|---|
| 0.1 | **Release-signeringsnøkkel** | `android/app/build.gradle.kts:32` sier `signingConfig = signingConfigs.getByName("debug")`. Play avviser debug-signerte apper. **Blokker.** |
| 0.2 | **Bygg AAB, ikke APK** | Play krever Android App Bundle for nye apper. `bygg_apk.ps1` lager APK. Trenger `flutter build appbundle`. **Blokker.** |
| 0.3 | **Appikon** | `mipmap-*/ic_launcher.png` er fortsatt Flutters blå F — 1 443 byte, datert 9. juli. Trenger ekte ikon, helst adaptivt (forgrunn + bakgrunn). |
| 0.4 | **Turid lyver om skjemaet** | `tekster.dart:73`: «du må signere før du får gjort noe annet». Usant siden skjemaet fikk to valg. Onboardingen motsier mekanikken på natt 1. |
| 0.5 | `pubspec.yaml` | `description: "A new Flutter project."` |

### 0.1 i detalj — nøkkelen er det farligste steget i hele planen

```bash
keytool -genkey -v -keystore C:\Users\toble\sykthus-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias sykthus
```

Så `android/key.properties` (**skal aldri i git**):

```properties
storePassword=…
keyPassword=…
keyAlias=sykthus
storeFile=C:/Users/toble/sykthus-release.jks
```

`.gitignore`: legg til `app/android/key.properties` og `*.jks`.

**Mister du denne nøkkelen, mister du appen.** Ikke oppdateringer — appen. Play App Signing gir en
vei tilbake via nøkkelbytte, men bare hvis du melder deg på det ved opplasting. Ta backup av
`.jks`-fila og passordene et sted som overlever at maskinen dør. Dette er ikke en formalitet: det
er den vanligste måten soloutviklere mister appene sine på.

---

## Fase 1 — Konto (uke 1)

1. **Play Console-konto**, 25 USD engangs. Personlig.
2. **ID-verifisering** — pass eller førerkort + adressebekreftelse. 3–7 virkedager. Start her, alt
   annet venter på den.
3. **Handelsstatus (trader status)** — kreves for distribusjon i EU/EØS etter DSA. Gratis app uten
   inntekt = ikke-handler («earn income professionally from apps?» → nei). **Merk:** legger vi inn
   kjøp i appen senere, må dette vurderes på nytt — da tjener du penger på appen, og som handler
   må navn, adresse og telefon stå offentlig i butikkoppføringen.
4. Ingen betalingsprofil/merchant-konto trengs. Den kommer først med kjøp i appen.

---

## Fase 2 — Butikkoppføring (uke 1–2, parallelt med at ID-en behandles)

| Sak | Krav | Status |
|---|---|---|
| Appnavn | 30 tegn | `SYKTHUS` — klart (`AndroidManifest.xml:3`) |
| Kort beskrivelse | 80 tegn | Skrives |
| Full beskrivelse | 4 000 tegn | Skrives |
| Ikon | 512×512 PNG | **Mangler** — se 0.3 |
| Feature graphic | 1024×500 | **Mangler** |
| Skjermbilder telefon | min. 2, helst 4–8 | Tas på S24-en. Vaktbørsen med bunnbaren, et avbrudd med to valg, morgenoppgjøret, sluttskjermen |
| Personvernerklæring | offentlig URL | **Mangler.** Appen er offline og lagrer bare lokalt — erklæringen blir kort, men URL-en må finnes. GitHub Pages holder |
| Data safety-skjema | | «Samler ingen data.» Ingen INTERNET-tillatelse i manifestet, `SharedPreferences` er lokalt |
| Innholdsvurdering (IARC) | spørreskjema | Satire om helsevesen. Ingen vold, gambling eller kjøp. Trolig PEGI 3–7 |
| Målgruppe | | Voksne. Ikke rettet mot barn — da slipper vi Families-kravene |
| App access | | Ingen innlogging. Oppgi «all functionality available without restrictions» |

**Om beskrivelsen:** ikke skriv «nattvaktsimulator» og stopp der. Kroken er satiren — at måleren
som viser at det går bra er fella, at staten kutter når du leverer for godt. Det er den setningen
som får en sykepleier til å trykke installer.

---

## Fase 3 — Lukket test, 14 dager (uke 2–4) ← kritisk sti

1. Opprett lukket spor i Console, last opp AAB-en.
2. **Rekruttér 16, ikke 12.** Folk faller fra, og de 14 dagene må være sammenhengende per tester —
   melder noen seg av og på igjen, nullstilles telleren deres. Fire i buffer er ikke pessimisme,
   det er planlegging.
3. **Testerne er sykepleiere.** Du har laget en satire om nattevaktene deres. De åpner appen
   frivillig, som er akkurat det Google måler — og de kan si om Vaktbørsen føles som en vakt.
   Byttegrupper på Reddit og betalte testertjenester (15–30 USD) gir deg tolv fremmede som klikker
   seg gjennom uten å bry seg; Google slår ned på kunstig engasjement, og du kaster bort de fjorten
   dagene.
4. **Bruk perioden til balanseringen vi utsatte:**
   - «Det går bra»-terskelen på 80 → statskutt. Gjettet, aldri målt. Nå har ni nye avbrudd som
     dytter på måleren.
   - `_rygg`: «Be henne stå natta» er kanskje for billig (moral −6 + `sliten`). Spec-en lovet
     opprinnelig «sykemelding nesten sikker». Se `docs/superpowers/specs/2026-07-16-tydelighet-og-valg-design.md`.
   - Kveldskassa ligger ~36–60k for høyt fordi lønn først bokføres ved oppgjør. Morgenrapporten
     avstemmer det — men føles det som at tallet lyver, må vi gjøre noe.
   - Dukker de 13 avbruddene opp i en rytme som føles variert over åtte netter?
5. Oppdateringer i testperioden er lov og nullstiller **ikke** de 14 dagene. Fiks fritt.

---

## Fase 4 — Produksjon (uke 5)

1. Søk produksjonstilgang i Console. Du får spørsmål om hvordan testingen gikk, hva du endret på
   grunn av tilbakemeldingene, og om appen er klar. Svar konkret — balanseringsendringene fra
   fase 3 er svaret.
2. Vurdering: inntil 7 dager, ofte raskere.
3. Publiser.

---

## Tidslinje

```
Uke 1   Fase 0 (nøkkel, AAB, ikon, Turid) + søk konto + ID-verifisering
Uke 2   Butikkoppføring + personvernerklæring + rekruttér 16 sykepleiere
Uke 2   Last opp AAB til lukket spor  ← 14-dagersklokka starter her
Uke 2-4 Lukket test. Balansér spillet mens klokka går.
Uke 4   Søk produksjonstilgang
Uke 5   Vurdering (inntil 7 d) → LIVE
```

**Realistisk: fem uker.** Kritisk sti er 14 dager lukket test + inntil 7 dagers vurdering; alt
annet kan gjøres parallelt. Det eneste som kan skyve på det er å ikke finne testere — derfor
starter rekrutteringen i uke 1, ikke uke 2.

## Frister vi allerede er innafor

**31. august 2026:** nye apper må ha `targetSdk` 36 (Android 16)
([Google](https://support.google.com/googleplay/android-developer/answer/11926878)). Flutter 3.44
setter 36 som standard — verifisert i `FlutterExtension.kt:34`. Ingenting å gjøre. Blir vi liggende
og somle til etter august, er vi fortsatt dekket.

## Fallgruvene, rangert

1. **Keystore på avveie.** Da er appen tapt. Backup før du gjør noe annet.
2. **Testere som faller fra.** 14 sammenhengende dager per person. Rekruttér 16.
3. **Kunstig engasjement.** Betalte testerfarmer er en snarvei til avslag.
4. **Gratis er permanent.** Vil du selge, må det bli kjøp i appen. Bestem hva som skal ligge bak
   muren før du bygger det, ikke etter.
5. **Personvernerklæringen** blir glemt til slutt og stopper innsendingen. Den er fem linjer. Skriv
   den i uke 1.

## Kilder

- [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465)
- [Set up your app's prices](https://support.google.com/googleplay/android-developer/answer/6334373)
- [Target API level requirements](https://support.google.com/googleplay/android-developer/answer/11926878)
- [Fees for registration — Brønnøysundregistrene](https://www.brreg.no/en/how-can-we-help-you/fees-for-registration/)
- [Required information to create a Play Console developer account](https://support.google.com/googleplay/android-developer/answer/13628312)
