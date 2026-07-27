# Web-publisering av Sykthus — design

**Dato:** 2026-07-27
**Mål:** Gjøre Flutter-spillet i `app/` tilgjengelig som mobilvennlig webapp på GitHub Pages, slik at venner kan teste det i nettleseren på telefon.

## Valg

- **Hosting:** GitHub Pages (godkjent av bruker). Offentlig repo `sykthus`, webbygg på `gh-pages`-gren. URL: `https://<brukernavn>.github.io/sykthus/`.
- **Kilde:** grenen `tydelighet-og-valg` (nyeste spillinnhold).

## Komponenter

1. **Mobiltilpasning** (`app/web/index.html` + `app/web/manifest.json`)
   - Viewport-meta med `viewport-fit=cover`, uten brukerzoom.
   - Norsk tittel/beskrivelse («SYKTHUS – Nattvaktsimulator»).
   - Fullskjerm (`display: fullscreen` i manifest), tema-farger fra spillets natt-palett (`#0d1a17`).
   - Hindre overscroll/gummistrikk og markering av tekst under spilling.
   - Enkel lasteskjerm i natt-farger mens Flutter-motoren lastes.

2. **Bygg:** `flutter build web --release --base-href /sykthus/`.

3. **Publiseringsskript** (`app/publiser_web.ps1`): bygger og pusher `app/build/web` til `gh-pages` i ett steg. Samme stil som `bygg_web.ps1`.

4. **Hosting-oppsett (engang):** `gh repo create sykthus --public`, push av grener, `gh-pages`-gren med webbygget, aktivere Pages via `gh api`.

## Feilhåndtering / testing

- Bygget verifiseres lokalt (exit-kode + at `build/web/index.html` finnes).
- Publisert side verifiseres i nettleser (lastes, viser spillet, mobil-viewport).
- Eksisterende Flutter-tester røres ikke; ingen spillogikk endres.
