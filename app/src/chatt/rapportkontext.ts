// chatt/rapportkontext.ts: hela rapporten som text, underlaget för chatten på
// startsidan. Läsaren frågar där var saker finns, så texten är en utförlig
// innehållsförteckning med adresser: rapportens sidor, teman, kapitel, avsnitt,
// indikatorer (nummer, status, senaste värde, beskrivning) och begrepp. Ren
// funktion av startsidans modell och de laddade kapitlen. Försök (december 2026).
//
// Adresserna skrivs med nav/route.ts format(), så att chatten kan länka till
// exakt den plats läsaren söker. Svaren får bara länka till adresser som står
// här (chatt/svartext.ts kontrollerar det).

import { alfabetisk, BEGREPP } from "../begrepp/register";
import { period, varde } from "../design/format";
import { vyFor, type KapitelModell, type KpiModell, type Punkt, type VyId } from "../data/modell";
import { format, KAPITELBLOCK, STANDARDVY } from "../nav/route";
import { byggDisposition } from "../rapport/ramDisposition";
import { STATUSORD, type StartKapitel, type StartModell, type StatusRakning } from "../start/startModell";
import { utanMarkering } from "./kontext";

const VYNAMN: Record<VyId, string> = { dag: "dag", vecka: "vecka", manad: "månad", kvartal: "kvartal", ar: "år" };

const rakning = (antal: StatusRakning) =>
  `${antal.gron} ${STATUSORD.gron}, ${antal.gul} ${STATUSORD.gul}, ${antal.rod} ${STATUSORD.rod}`;

const senastePunkt = (punkter: Punkt[]): Punkt | undefined =>
  [...punkter].reverse().find((punkt) => punkt.varde !== null || punkt.undertryckt);

/**
 * Rapporten som text. `kapitel` har de kapitel som gick att ladda, i den vy
 * startsidans länk leder till; kapitel som saknas beskrivs bara med det
 * startsidan visar.
 */
export function rapportTillKontext(modell: StartModell, kapitel: ReadonlyMap<string, KapitelModell>): string {
  const rader: string[] = [];
  rader.push(
    "Rapport: Hälso- och sjukvården i Halland, från Region Halland. Rapporten består av fristående kapitel ordnade i teman.",
    "",
    "[Rapportens sidor]",
    `- Startsidan: innehållsförteckningen med alla kapitel och Läget just nu. Adress: ${format({ sida: "start" })}`,
    `- Sammanfattning: alla kapitels läge och det viktigaste på en sida. Adress: ${format({ sida: "sammanfattning", vy: STANDARDVY })}`,
    `- Begrepp: ordlista med rapportens begrepp. Adress: ${format({ sida: "begrepp" })}`,
    `- Så läser du rapporten: hur status, mål, figurer och jämförelser ska läsas. Adress: ${format({ sida: "las" })}`,
    `- Om rapporten: syfte, källor och metod. Adress: ${format({ sida: "om" })}`,
    "",
    `Läget just nu (SKR-rapportens egna indikatorer och de interna kapitlens, summerat över kapitlen): ${rakning(modell.lage)}.`
      + (modell.tillagg ? ` Kapitlen har dessutom ${modell.tillagg} öppna mått som inte räknas i läget.` : ""),
  );

  for (const tema of modell.teman) {
    rader.push("", `[Tema: ${tema.namn}]`);
    if (tema.mening) rader.push(tema.mening);
    for (const post of tema.kapitel) {
      rader.push("", ...kapitelText(post, kapitel.get(post.id)));
    }
  }

  rader.push("", "[Begrepp]");
  for (const begrepp of alfabetisk(BEGREPP)) {
    rader.push(`- ${begrepp.term}: ${begrepp.kort} Adress: ${format({ sida: "begrepp", id: begrepp.id })}`);
  }
  return rader.join("\n");
}

function kapitelText(post: StartKapitel, kap: KapitelModell | undefined): string[] {
  const till = (block?: string) => format({ sida: "kapitel", id: post.id, vy: post.vy, ...(block ? { "i": block } : {}) });
  const rader: string[] = [];
  rader.push(`Kapitel ${post.nummer} ${post.namn}. Adress: ${till()}`);
  if (post.dek) rader.push(`Om kapitlet: ${post.dek}`);
  rader.push(`${post.meta.join(", ")}. Visas med tidsupplösning ${VYNAMN[post.vy]}. Status: ${rakning(post.status)}.`);
  if (post.notis) rader.push(`Notis: ${post.notis}`);
  if (!kap) return rader;

  if (kap.period) rader.push(`Senaste period: ${kap.period.text}.`);
  if (kap.syntetisk) rader.push("Exempeldata: siffrorna i kapitlet är påhittade och beskriver inte verkligheten.");
  if (kap.huvudpunkter.length) {
    rader.push(`Det viktigaste, adress ${till(KAPITELBLOCK.viktigast)}`);
    for (const punkt of kap.huvudpunkter) rader.push(`- ${utanMarkering(punkt.text)}`);
  }

  const disp = byggDisposition(kap);
  const kpier = new Map(kap.kpier.map((kpi) => [kpi.id, kpi]));
  const indikatorRad = (id: string, nummer: string) => {
    const kpi = kpier.get(id);
    return kpi ? `- ${indikatorText(kpi, nummer, kap, post.vy)} Adress: ${till(id)}` : "";
  };
  for (const avsnitt of disp.avsnitt) {
    rader.push(`Avsnitt ${avsnitt.nummer} ${avsnitt.namn}. Adress: ${till(avsnitt.id)}`);
    for (const ind of avsnitt.indikatorer) rader.push(indikatorRad(ind.id, ind.nummer));
  }
  for (const ind of disp.indikatorer) rader.push(indikatorRad(ind.id, ind.nummer));
  if (kap.om_statistiken.length || kap.kallor.length) {
    rader.push(`Om statistiken och källorna i kapitlet, adress ${till(KAPITELBLOCK.om)}`);
  }
  return rader.filter(Boolean);
}

function indikatorText(kpi: KpiModell, nummer: string, kap: KapitelModell, vy: VyId): string {
  const delar = [`Indikator ${nummer} ${kpi.namn}.`];
  delar.push(kpi.status ? `Status: ${STATUSORD[kpi.status]}.` : "Beskrivande mått utan status.");
  const fokus = kpi.serier[kpi.fokus];
  const punkt = fokus ? senastePunkt(fokus.tidsserie) : undefined;
  if (fokus && punkt) {
    const enhet = kap.enheter.find((enh) => enh.id === kpi.fokus)?.namn ?? kpi.fokus;
    const text = varde(punkt.varde, kpi.format, "lopande", punkt.undertryckt);
    delar.push(`Senaste värde för ${enhet} (${period(punkt.period, vyFor(kpi, vy), "lopande")}): ${text}.`);
  }
  const andra = kpi.upplosningar ?? [];
  if (andra.length) delar.push(`Finns också per ${andra.map((annan) => VYNAMN[annan.vy]).join(" och ")}, med valet Period i figuren.`);
  const om = kpi.beskrivning || kpi.fakta?.matt;
  if (om) delar.push(utanMarkering(om));
  return delar.join(" ");
}
