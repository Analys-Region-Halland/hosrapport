// chatt/kontext.ts: kapitlet som text, underlaget chatten svarar ur. Ren
// funktion av KapitelModell och vy. Försök (december 2026).
//
// Texten innehåller det läsaren kan se i kapitlet: Det viktigaste, varje
// indikator med nummer, status, senaste värde, plats, förändring, mål,
// AI-analysen, faktaunderlaget, verksamhetens kommentar, tidsserier för
// fokusenheten och riket, övriga regioners och de underliggande enheternas
// senaste värden, noter och källa. Talen skrivs som i rapporten (design/format).

import { EXEMPELKOMMENTARER } from "../data/exempelkommentarer";
import { RIKET_ID, vyFor, type EnhetSerie, type KapitelModell, type KpiModell, type Niva, type Punkt, type TalFormat, type VyId } from "../data/modell";
import { BEGREPP, hittaBegrepp } from "../begrepp/register";
import { period, plats, tal, varde } from "../design/format";
import { byggDisposition } from "../rapport/ramDisposition";

/** Antal perioder bakåt i tidsserierna. */
const PERIODER = 24;

const VYNAMN: Record<VyId, string> = { dag: "dag", vecka: "vecka", manad: "månad", kvartal: "kvartal", ar: "år" };
const STATUSNAMN = { gron: "i fas", gul: "bevaka", rod: "avvikelse" } as const;
const RIKTNING = {
  hog: "högre värde är bättre",
  lag: "lägre värde är bättre",
  neutral: "beskrivande mått utan önskad riktning",
} as const;
const ENHETNAMN: Record<TalFormat["enhet"], string> = {
  procent: "procent",
  minuter: "minuter",
  antal: "antal",
  kronor: "kronor",
  kvot: "kvot",
  per_invanare: "per 100 000 invånare",
};
const NIVANAMN: Partial<Record<Niva, string>> = {
  forvaltning: "förvaltningar",
  sjukhus: "sjukhus",
  verksamhet: "verksamheter",
  avdelning: "avdelningar",
  vardcentral: "vårdcentraler",
  ambulansomrade: "ambulansområden",
  ambulansstation: "ambulansstationer",
  kommun: "kommuner",
  mottagning: "mottagningar",
  yrkeskategori: "yrkeskategorier",
  fas: "faser",
};

/** Begreppsmarkering ([[id|text]] och [[id]]) blir ren text. */
export function utanMarkering(text: string): string {
  return text
    .replace(/\[\[([^\]|]+)\|([^\]]+)\]\]/g, "$2")
    .replace(/\[\[([^\]]+)\]\]/g, (_hela, id: string) => hittaBegrepp(BEGREPP, id)?.term ?? id);
}

/** Förändring med enhet i löptext: "+2,1 procentenheter", "-18 minuter". */
function forandring(skillnad: number, format: TalFormat): string {
  const tecken = skillnad > 0 ? "+" : "";
  const text = tecken + tal(skillnad, format.decimaler, "lopande");
  switch (format.enhet) {
    case "procent": return `${text} procentenheter`;
    case "minuter": return `${text} minuter`;
    case "kronor": return `${text} kronor`;
    default: return text;
  }
}

const senastePunkt = (punkter: Punkt[]): Punkt | undefined =>
  [...punkter].reverse().find((punkt) => punkt.varde !== null || punkt.undertryckt);

export function kapitelTillKontext(kap: KapitelModell, vy: VyId): string {
  const rader: string[] = [];
  rader.push(`Kapitel: ${kap.namn}`);
  if (kap.dek) rader.push(`Ingress: ${utanMarkering(kap.dek)}`);
  rader.push(kap.senaste
    ? `Tidsläge: läsaren har valt Senaste månad. ${kap.senaste.antal} av ${kap.kpier.length} mått visar sin senaste månad eller sitt senaste kvartal, övriga finns bara per ${VYNAMN[vy]}. Läsaren byter med valet Visa överst i kapitlet.`
    : `Tidsupplösning: ${VYNAMN[vy]}.`);
  if (kap.period) rader.push(`Senaste period: ${kap.period.text}.${kap.period.nasta ? ` Nästa uppdatering: ${kap.period.nasta}.` : ""}`);
  if (kap.syntetisk) rader.push("Exempeldata: siffrorna i kapitlet är påhittade och beskriver inte verkligheten.");

  if (kap.huvudpunkter.length) {
    rader.push("", "[Det viktigaste]");
    for (const punkt of kap.huvudpunkter) rader.push(`- ${utanMarkering(punkt.text)}`);
  }

  const disp = byggDisposition(kap);
  const kpier = new Map(kap.kpier.map((kpi) => [kpi.id, kpi]));
  const grupper = disp.avsnitt.length
    ? disp.avsnitt.map((avsnitt) => ({
        rubrik: `Avsnitt ${avsnitt.nummer} ${avsnitt.namn}`,
        dek: kap.avsnitt.find((a2) => a2.id === avsnitt.id)?.dek,
        indikatorer: avsnitt.indikatorer,
      }))
    : [{ rubrik: "Indikatorer", dek: undefined, indikatorer: disp.indikatorer }];

  for (const grupp of grupper) {
    rader.push("", `[${grupp.rubrik}]`);
    if (grupp.dek) rader.push(utanMarkering(grupp.dek));
    for (const ind of grupp.indikatorer) {
      const kpi = kpier.get(ind.id);
      if (kpi) rader.push("", ...indikatorText(kpi, ind.nummer, kap, vy));
    }
  }

  if (kap.om_statistiken.length) {
    rader.push("", "[Om statistiken]", ...kap.om_statistiken.map(utanMarkering));
  }
  if (kap.kallor.length) {
    rader.push("", "[Källor]", ...kap.kallor.map((kalla) => `- ${kalla.namn} (${kalla.huvudman}): ${kalla.om}`));
  }
  return rader.join("\n");
}

function indikatorText(kpi: KpiModell, nummer: string, kap: KapitelModell, kapitelVy: VyId): string[] {
  const vy = vyFor(kpi, kapitelVy);
  const enheter = new Map(kap.enheter.map((enhet) => [enhet.id, enhet]));
  const namn = (id: string) => enheter.get(id)?.namn ?? id;
  const vardeText = (tal_: number | null | undefined) => varde(tal_, kpi.format, "lopande");
  const senaste = (serie: EnhetSerie) =>
    serie.tidsserie[serie.tidsserie.length - 1]?.undertryckt ? ".." : vardeText(serie.senaste);
  const serieText = (punkter: Punkt[]) =>
    punkter
      .slice(-PERIODER)
      .map((punkt) => `${period(punkt.period, vy, "kort")} ${varde(punkt.varde, kpi.format, "lopande", punkt.undertryckt)}`)
      .join("; ");

  const rader: string[] = [];
  rader.push(`Indikator ${nummer} ${kpi.namn}`);
  rader.push([
    `Status: ${kpi.status ? STATUSNAMN[kpi.status] : "ingen (beskrivande mått)"}`,
    `Riktning: ${RIKTNING[kpi.riktning]}`,
    `Enhet: ${kpi.enhetText ?? ENHETNAMN[kpi.format.enhet]}`,
  ].join(". ") + ".");
  if (kpi.vy && kpi.upplosningar?.length) rader.push(`Värdena gäller per ${VYNAMN[kpi.vy]}.`);
  else if (kpi.vy) rader.push(`Måttet finns bara per ${VYNAMN[kpi.vy]}, inte per ${VYNAMN[kapitelVy]}.`);
  if (kpi.tillagg) rader.push("Öppet mått som har lagts till i kapitlet. Det ingår inte i SKR:s rapport och räknas inte i läget på startsidan.");
  for (const annan of kpi.upplosningar ?? []) {
    rader.push(`Finns också per ${VYNAMN[annan.vy]}, till och med ${period(annan.till, annan.vy, "lopande")}. Läsaren byter med valet Period i figuren.`);
  }
  if (kpi.beskrivning) rader.push(`Beskrivning: ${utanMarkering(kpi.beskrivning)}`);

  const fakta = kpi.fakta;
  if (fakta) {
    if (fakta.matt) rader.push(`Vad måttet räknar: ${fakta.matt}`);
    if (fakta.riktning) rader.push(`Önskvärd riktning: ${fakta.riktning}`);
    if (fakta.avgransning) rader.push(`Vad måttet inte fångar: ${fakta.avgransning}`);
    if (fakta.teori) rader.push(`Varför talet ligger där det ligger: ${fakta.teori}`);
    if (fakta.faktorer.length) {
      rader.push(`Påverkansfaktorer: ${fakta.faktorer.map((faktor) => `${faktor.rubrik}. ${faktor.text}`).join(" ")}`);
    }
  }
  if (kpi.mal !== undefined) rader.push(`Mål: ${vardeText(kpi.mal)}.`);
  for (const mal of kpi.uppsattning?.mal ?? []) rader.push(`Mål och nivåer: ${mal}`);

  const fokus = kpi.serier[kpi.fokus];
  if (fokus) {
    const punkt = senastePunkt(fokus.tidsserie);
    let text = `${namn(kpi.fokus)}, senaste värde${punkt ? ` (${period(punkt.period, vy, "lopande")})` : ""}: ${senaste(fokus)}`;
    if (fokus.forandring !== undefined) text += `, förändring mot föregående period ${forandring(fokus.forandring, kpi.format)}`;
    if (fokus.rank && fokus.rank_av) text += `, ${plats(fokus.rank, fokus.rank_av)} bland regionerna`;
    rader.push(`${text}.`);
  }
  if (kpi.jamforelse) rader.push(`Jämförelsevärde (${kpi.jamforelse.etikett}): ${vardeText(kpi.jamforelse.varde)}.`);
  if (kpi.analystext) rader.push(`AI-analysen i rapporten: ${utanMarkering(kpi.analystext)}`);

  for (const kommentar of EXEMPELKOMMENTARER[`${kapitelVy}:${kpi.id}`] ?? []) {
    const text = kommentar.text.replace(/^## /gm, "").replace(/\n+/g, " ");
    rader.push(`Verksamhetens kommentar (fiktivt exempel), "${kommentar.title}": ${text}`);
  }

  if (fokus) rader.push(`${namn(kpi.fokus)} över tid: ${serieText(fokus.tidsserie)}`);
  const riket = kpi.fokus !== RIKET_ID ? kpi.serier[RIKET_ID] : undefined;
  if (riket) rader.push(`Riket över tid: ${serieText(riket.tidsserie)}`);

  // Övriga regioner, i rapportens rangordning
  const regioner = Object.values(kpi.serier)
    .filter((serie) => serie.enhet_id !== kpi.fokus && enheter.get(serie.enhet_id)?.niva === "region" && serie.senaste !== null)
    .sort((forsta, andra) => (forsta.rank ?? Infinity) - (andra.rank ?? Infinity));
  if (regioner.length) {
    const lista = regioner.map((serie) => `${namn(serie.enhet_id)} ${vardeText(serie.senaste)}${serie.rank ? ` (plats ${serie.rank})` : ""}`);
    rader.push(`Övriga regioner, senaste period: ${lista.join("; ")}.`);
  }

  // Underliggande enheter per nivå, med överordnad enhet när den inte är fokus
  const perNiva = new Map<Niva, string[]>();
  for (const serie of Object.values(kpi.serier)) {
    const enhet = enheter.get(serie.enhet_id);
    if (!enhet || enhet.id === kpi.fokus || enhet.niva === "region" || enhet.niva === "riket") continue;
    const under = enhet.parent_id && enhet.parent_id !== kpi.fokus ? ` (${namn(enhet.parent_id)})` : "";
    const status = serie.status ? `, ${STATUSNAMN[serie.status]}` : "";
    const lista = perNiva.get(enhet.niva) ?? [];
    lista.push(`${enhet.namn}${under} ${senaste(serie)}${status}`);
    perNiva.set(enhet.niva, lista);
  }
  for (const [niva, lista] of perNiva) {
    rader.push(`Per ${NIVANAMN[niva] ?? niva}, senaste period: ${lista.join("; ")}.`);
  }

  // Källväljaren: samma indikator ur en annan källa, och varför talen skiljer sig
  if (kpi.varianter?.typ === "kalla") {
    for (const val of kpi.varianter.val) {
      const annan = val.kpi?.serier[kpi.fokus];
      const punkt = annan && senastePunkt(annan.tidsserie);
      if (punkt) rader.push(`Samma indikator enligt ${val.etikett}: ${senaste(annan)} (${period(punkt.period, vy, "lopande")}).`);
    }
    if (kpi.varianter.om) rader.push(`Varför källorna ger olika tal: ${kpi.varianter.om}`);
  }
  if (kpi.noter.length) rader.push(`Noter: ${kpi.noter.map((not) => not.text).join(" ")}`);
  if (kpi.kalla) rader.push(`Källa: ${kpi.kalla.namn}.`);
  return rader;
}
