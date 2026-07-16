// All spilltekst.

const navnListe = [
  'Bente', 'Gerd', 'Solveig', 'Kjell-Arne', 'Wenche',
  'Odd-Einar', 'Randi', 'Turid', 'May-Britt', 'Åse',
];

const gatenavn = [
  'Roger fra parkeringen',
  'Kenneth (Rogers kompis)',
  '«Doktor» Tommy',
  'Frank, tidl. dørvakt',
  'Lisbeth fra kiosken',
  'Mannen med hunden',
  'Tobias, norsk naturguide',
];

const sykegrunner = [
  'vond rygg',
  'utbrenthet',
  'møtte prosjektgruppa',
  'influensa (ekte)',
  'mistet troen',
  '«krasjlanding»',
  'allergisk mot ordet «synergi»',
  'lav lønn, høy puls',
];

// Vaktbørsen: vikarene som dukker opp til salgs, med litt flavor.
const borsVikarer = [
  ('Sonja', 'svensk, treg journal'),
  ('Vikar-Per', 'har vært her før'),
  ('Nina', 'nyutdannet, ivrig'),
  ('Roald', 'pensjonist, tar det med ro'),
  ('Amina', 'rutinert, dyr'),
  ('Glenn', 'kommer «kanskje»'),
  ('Tordis', 'kun nattevakter'),
];

// Nabosykehusene som napper vikaren foran nesa på deg.
const borsRov = [
  'Ullevål tok denne.',
  'Napp! Lovisenberg var raskere.',
  'Byrået sendte henne til Ahus.',
  'Borte. «Bedre tilbud et annet sted.»',
];

// Skjemaveldet: dukker opp midt i børsen og stjeler tida di.
const skjemaTitler = [
  'Avviksmelding 4B',
  'HMS-egenerklæring',
  'Kompetansekartlegging',
  'Risiko- og sårbarhetsanalyse',
  'Medvirkningsskjema',
  'Evaluering av evalueringen',
];
const skjemaTekster = [
  'Må signeres før vaktstart. Ingen vet hvorfor.',
  'Digitalt. Krever en app du ikke har.',
  'Fra prosjektgruppa. «Tar to minutter.» Det gjør det ikke.',
  'Fristen gikk ut i går. Signér likevel.',
  'Punkt 1 av 47. Klokka går imens.',
];

// Onboarding: dagvakta Turid forklarer børsen aller første natt.
const onboarding = [
  ('Turid · dagvakt', 'Hei. Turid, dagvakt. Jeg stikker straks — du overtar.'),
  ('Turid · dagvakt',
      'Se klokka øverst. Når den slår 23:00 starter natta, enten du er klar eller ei.'),
  ('Turid · dagvakt',
      'Mangler du folk? Ring vikarbyrået i lista. Men skynd deg — prisen stiger for hvert minutt, og andre sykehus napper dem.'),
  ('Turid · dagvakt',
      'Og kommer det et skjema: du må signere før du får gjort noe annet. Klokka stopper ikke for byråkratiet.'),
  ('Turid · dagvakt',
      'Én ting til: går det for bra, tror staten du klarer deg selv. Da kutter de. Ikke gjør det for pent.'),
  ('Turid · dagvakt', 'Lykke til. Du kommer til å trenge det.'),
];

// Prosjektgruppa (før «taskforce») — dukker opp for å «hjelpe».
const prosjektEvents = [
  'Prosjektgruppa har hengt opp plakat: «Endring starter med DEG».',
  'Prosjektgruppa: 47-siders rapport. Konklusjon: trenger ny rapport.',
  'PowerPoint på pauserommet kl. 03:15. Oppmøte: 0.',
  '«Nattevakt» heter nå «nokturn ressursallokering».',
  'Prosjektgruppa etterlyser «lavthengende frukt». Fruktkurven ble kuttet i fjor.',
  'Prosjektgruppa booket møterom 4 til «workshop om møtekultur».',
  'Ny KPI innført: «trivselsindeks». Måles i et skjema ingen finner.',
  'Prosjektgruppa spør hvor «eierskapet til prosessen» ligger.',
  'Prosjektgruppa har laget en visjon. Den er på engelsk.',
];

// Ankomst — vises som en GRATULERER-popup.
const prosjektGratulerer = [
  'Du har fått din helt egen prosjektgruppe! De gleder seg til å effektivisere. Det gjør ikke du.',
  'GRATULERER! En prosjektgruppe er tildelt avdelingen din. De tar det herfra. Og litt til.',
  'Stort øyeblikk: prosjektgruppa er på plass. De har allerede booket ditt første møte.',
];

// Når de trekker seg etter tre rolige netter — med en solid sluttfaktura.
const prosjektSluttregning = [
  'Prosjektgruppa har «fullført oppdraget» og trekker seg tilbake. Sluttfaktura vedlagt.',
  'Etter tre rolige netter erklærer prosjektgruppa seg ferdig. Regningen er alt annet enn ferdig.',
  'Prosjektgruppa reiser videre. De etterlater en PowerPoint og en enorm regning.',
];

class DriftEvent {
  final String txt;
  final int kost;
  const DriftEvent(this.txt, this.kost);
}

const driftEvents = [
  DriftEvent('Helseplattformen er nede. Igjen.', 0),
  DriftEvent('Printeren har tatt fyr.', 4000),
  DriftEvent('Kaffemaskinen krever egen app. Ingen har appen.', 0),
  DriftEvent('Heisen står. Portør Ragnar krever tillegg.', 2500),
  DriftEvent('IT: passordet ditt utløp kl. 02:00.', 0),
  DriftEvent('Alarmen piper på rom 4. Rom 4 er tomt.', 0),
  DriftEvent('Nye hansker levert. De smelter.', 2000),
  DriftEvent('Brannøvelse kl. 03:40. Ekte eller ikke? Ingen vet.', 0),
  DriftEvent('Vaktmesteren låste medisinrommet «for sikkerhets skyld».', 0),
  DriftEvent('Ny såpe i dispenseren. Lukter «bedriftshelse».', 1500),
  DriftEvent('Wi-Fi-passordet er byttet. Lappen henger på et låst kontor.', 0),
  DriftEvent('Én rullestol igjen. Tre trenger den.', 0),
  DriftEvent('Nattbuffeten: to knekkebrød og en banan fra i går.', 0),
  DriftEvent('Sengevask fakturerte «akutt-tillegg» kl. 01:00.', 3000),
];

const vikarEvents = [
  'Vikaren leter etter «hovedlysbryteren».',
  'Vikaren har låst seg inne på skyllerommet.',
  'Vikaren journalfører på svensk.',
  'Vikaren spør om vi har «den appen».',
  'Vikaren kaller alle «kompis». Også pasientene.',
  'Vikaren fant pauserommet. Blir der.',
];

const amfEvents = [
  '{n} har vasket taket.',
  '{n} journalførte neste uke. I forkant.',
  '{n} sorterte pasientene alfabetisk. Fysisk.',
  '{n} løper. Ingen vet hvor.',
  '{n} rengjorde noe som ikke skulle rengjøres.',
  '{n} svarte på tre ringesnorer samtidig. Med føttene.',
];

const amfAlvorlig = '{n} ga medisin i rekordfart. Til feil pasienter.';

const gateEvents = [
  '{n} deler ut Paracet på magefølelse.',
  '{n}: «Prøvd å restarte kroppen?»',
  '{n} tar Vipps for ekstra pute.',
  '{n} tar blodtrykk med en strikk og optimisme.',
  '{n} har døpt om rom 3 til «loungen».',
];

const gateAlvorlig = '{n} koblet ut «den pipete maskinen».';

// Tobias, norsk naturguide — litt gæren. Egne linjer (ingen {n}).
const tobiasEvents = [
  'Tobias tar pasientene med på «en liten kveldstur». I gangen.',
  'Tobias peker på taklampa: «Der har vi Nordstjerna, folkens.»',
  'Tobias lærer rom 2 å tenne bål. Med et pannelys.',
  'Tobias har merket rømningsveien med kongler.',
  'Tobias mener «frisk fjelluft» kurerer alt. Åpner et vindu i 4. etasje.',
  'Tobias holder foredrag om elg for en sovende pasient.',
  'Tobias har satt opp lavvo på vaktrommet.',
  'Tobias kaller nattevakta «ekspedisjon Sykthus».',
];
const tobiasAlvorlig = [
  'Tobias tok seng 5 med på «bærsanking». De er ikke tilbake.',
  'Tobias serverte «naturens eget beroligende». Det var det ikke.',
  'Tobias klatret ut vinduet for å «sjekke været». Med en pasient.',
];

const sengAvvik = [
  'ventet 3 t på smertestillende.',
  'fikk naboens middag.',
  'ringesnora besvart med rop.',
  'fikk feil pille. «Følte seg fin.»',
  'ble vasket med håndsprit. Nødløsning.',
  'delte rom med en tom rullestol i 4 timer.',
];

const sengAlvorlig = [
  'uten tilsyn i 5 timer.',
  'feilmedisinert. Ser ting.',
  'skrev ut seg selv. Usett.',
  'fall. Snora var «utkoblet av prosjektgruppa».',
  'forvekslet med naboen. Begge fikk feil.',
];

// Staten kutter — nå i KRONER, ikke prosent. {p} = kronebeløp (ferdig formatert).
const kuttAviser = [
  'Staten kutter refusjonen med {p}: «Effektivisering er den nye omsorgen.»',
  'Kutt på {p} per pasient. Ministeren: «Løp litt fortere.»',
  '{p} mindre per pasient. Pengene går til en helseapp som ikke virker.',
  'Refusjonen ned {p}. Departementet sender en oppmuntrende e-post.',
  '{p} kuttet per pasient. Nytt utvalg skal utrede utvalget.',
];

// Når det går for bra: staten «ser at du klarer deg» og tar penger.
const bragKutt = [
  'Overskudd på Sykthus! Staten tar {p} per pasient: «Dere klarer dere jo fint.»',
  '{p} kuttet per pasient. «Sunn drift betyr mindre behov», sier departementet.',
  'Ministeren roser resultatet og tar {p} per pasient. Ros er gratis.',
  '{p} mindre per pasient: pengene omfordeles til et sykehus som «sliter mer».',
];

// Morgenoppslag de nettene staten ennå ikke har begynt å kutte.
const roligAviser = [
  'Ministeren: «Sykthus er et fyrtårn.» Ingen bevilgning følger.',
  'Nattevakta roses i lokalavisa. Budsjettet står stille.',
  'Departementet «følger situasjonen tett». Det er alt.',
  'Ingen kutt i natt. Noen på toppen glemte det nok.',
];

