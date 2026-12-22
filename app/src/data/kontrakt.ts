// data/kontrakt.ts: rå JSON från R (kontrakt v1, så som R skriver
// app/public/data/ i dag) och en enkel kontroll av formen. Ägare: WP1.
//
// Typerna beskriver dagens filer. De är skrivna med src/types.ts (fryst, raderas
// i WP12b) som förlaga men importerar inte därifrån. Bara normalisera.ts och
// laddning.ts läser råformatet; all annan kod läser KapitelModell (modell.ts).
// Kontrakt v2 är parkerat med WP8 (arkitektur avsnitt 5 och 8).

import type { Fakta, Kalla, KallaRef, Not, Status, TalFormat, VyId } from "./modell";

export type KontraktVersion = 1 | 2;

// ── Manifestet (index.json) ──

/** Kort sammanfattning per kapitel i manifestet. */
export interface RaSektionSummering {
  id: string;
  namn: string;
  n_kpier: number;
  n_delar: number;
  /** Läget räknat på rapportens egna indikatorer, utan de tillagda öppna måtten. */
  status: { gron: number; gul: number; rod: number };
  /** Så många av n_kpier är tillagda öppna mått, som inte räknas i status. */
  n_tillagg?: number;
  /** Kapitlets egen senaste period (kontrakt v2), när den skiljer sig från vyns. */
  period?: string;
  nasta_period?: { datum: string; etikett: string };
}

/** En tidsupplösning i manifestet. */
export interface RaManifestVy {
  vy: VyId;
  etikett: string;
  period: string;
  datum: string;
  uppdaterad: string;
  jmf_etikett: string;
  analys: string;
  analys_rubrik?: string;
  dagar_period?: { start: string; slut: string; etikett: string };
  nasta_period?: { datum: string; etikett: string };
  sektioner: RaSektionSummering[];
}

/** Manifestet som R skriver: en post per tidsupplösning. */
export type RaManifest = { kontrakt_version?: KontraktVersion } & Partial<Record<VyId, RaManifestVy>>;

// ── En sektionsfil ({vy}-{kapitel}.json) ──

/** En punkt i en tidsserie. Förväntat intervall finns bara för interna mått. */
export interface RaPunkt {
  period: string;
  etikett: string;
  varde: number;
  yhat?: number;
  yhat_lower_80?: number;
  yhat_upper_80?: number;
  yhat_lower?: number;
  yhat_upper?: number;
  signal?: Status;
  /** Antalet bakom värdet, när källan anger det. */
  n?: number;
}

/**
 * Regionernas värden i tätt format (öppna data, R/gemensam/regional-kpi.R): en
 * lista per region, i samma ordning som `perioder`. Ersätter kontext_serier och
 * riket_serie, som blir för stora med 22 enheter och 70 månader per indikator.
 */
export interface RaRegioner {
  perioder: string[];
  serier: Record<string, (number | null)[]>;
  riket?: (number | null)[];
}

/** Sjukhusen eller kommunerna under regionen, i samma ordning som regionernas perioder. */
export interface RaUnder {
  niva: "sjukhus" | "kommun";
  serier: Record<string, (number | null)[]>;
}

/** Källväljaren: samma indikator ur en annan källa, med förklaring till skillnaden. */
export interface RaVarianter {
  etikett: string;
  typ?: "kalla";
  standard: string;
  om?: string;
  val: { id: string; etikett: string; beskrivning?: string; kpi?: RaKpi }[];
}

/** Övriga regioner (Kolada-id) som jämförelse. */
export interface RaKontextSerie {
  id: string;
  namn: string;
  tidsserie: { period: string; etikett: string; varde: number }[];
}

/** Underliggande enhet, i dag sjukhus eller ambulansområde. */
export interface RaUndernivaa {
  id: string;
  namn: string;
  senaste: number;
  forandring: number;
  status: Status;
  tidsserie: RaPunkt[];
  dagar?: RaPunkt[];
}

/** Jämförelsevärde: riket (Kolada) eller samma period föregående år (internt). */
export interface RaReferens {
  period: string;
  etikett: string;
  varde: number;
  forandring: number;
}

export interface RaKpi {
  id: string;
  namn: string;
  enhet: "procent" | "minuter" | "antal";
  inverterad: boolean;
  utan_mal?: boolean;
  senaste: number;
  forandring: number;
  forandringar: { etikett: string; varde: number }[];
  status: Status;
  status_fg?: Status;
  analystext: string;
  analys_rubrik?: string;
  fakta?: Fakta;
  beskrivning?: string;
  kalla?: Kalla;
  malniva?: number;
  rank?: number;
  rank_av?: number;
  tidsserie: RaPunkt[];
  dagar?: RaPunkt[];
  dagar_sammanfattning?: { n_dagar: number; n_i_fas: number; n_bevaka: number; n_avvikelse: number };
  referens?: RaReferens;
  referens_serie?: RaPunkt[];
  kontext_serier?: RaKontextSerie[];
  riket_serie?: { period: string; etikett: string; varde: number }[];
  topp3_band?: { period: string; etikett: string; lo: number; hi: number }[];
  undernivaer?: RaUndernivaa[];
  // ── Öppna data (R/teman/oppen/) ──
  regioner?: RaRegioner;
  under?: RaUnder;
  /** Formatet när `enhet` inte räcker (dagar, kronor, två decimaler). */
  format?: TalFormat;
  /** Enheten i undertiteln: "procent av ordinarie arbetstid". */
  enhetstext?: string;
  noter?: Not[];
  varianter?: RaVarianter;
  /** Måttets egen period, när källan inte har kapitlets: "manad" för ett mått utan årsvärden. */
  vy?: VyId;
  /** De kortare perioder måttet också finns i, med dess id i den periodens fil och den senaste perioden. */
  upplosningar?: { vy: VyId; id: string; till: string }[];
  /** Mått som har lagts till och inte ingår i SKR:s rapport. */
  tillagg?: boolean;
}

/** Tematisk del (avsnitt) med indikatorer i visningsordning. */
export interface RaDel {
  id: string;
  namn: string;
  analys: string;
  analys_rubrik?: string;
  /** Avsnittets inledning, en eller två meningar (R/teman/oppen/texter). */
  dek?: string;
  kpi_ids: string[];
}

/** En sektionsfil ({vy}-{kapitel}.json) som R skriver. */
export interface RaSektion {
  kontrakt_version?: KontraktVersion;
  id: string;
  namn: string;
  analys: string;
  analys_rubrik?: string;
  inledning?: string[];
  kallor?: KallaRef[];
  leverans?: KallaRef[];
  kpier: RaKpi[];
  delar?: RaDel[];
  /** Det viktigaste ur textbanken (R/teman/oppen/texter). Saknas det väljer normalisera punkterna med regler. */
  huvudpunkter?: { text: string; kpi_id?: string; ton: "positiv" | "negativ" | "neutral" }[];
  /** Regionernas namn per id, för serierna i tätt format. */
  regionnamn?: Record<string, string>;
  /** Kapitlets egen senaste period (öppna data per månad och kvartal). */
  period?: { iso: string; text: string };
  /** Filen hör till samma kapitel i en annan vy: måtten hämtas när läsaren byter period i figuren. */
  hor_till?: VyId;
}

// ── Kontroll ──

const arObjekt = (v: unknown): v is Record<string, unknown> =>
  typeof v === "object" && v !== null && !Array.isArray(v);

/** Vilken kontraktsversion en sektion eller ett manifest följer. Saknas fältet är det v1. */
export function kontraktVersion(raw: unknown): KontraktVersion {
  return arObjekt(raw) && raw.kontrakt_version === 2 ? 2 : 1;
}

/** Regionernas serier i tätt format: lika många värden som perioder, annars hamnar de på fel period. */
function regionfel(regioner: unknown, namn: string): string[] {
  if (!arObjekt(regioner) || !Array.isArray(regioner.perioder) || !arObjekt(regioner.serier)) return [`${namn}: regioner saknar perioder eller serier`];
  const antal = regioner.perioder.length;
  return Object.entries(regioner.serier)
    .filter(([, varden]) => !Array.isArray(varden) || varden.length !== antal)
    .map(([id]) => `${namn}: regionen ${id} har fel antal värden`);
}

/**
 * Kontrollerar att en sektionsfil har den form normalisera läser. Tom lista =
 * giltig. Ingen fullständig schemavalidering (schema och ajv är parkerade med
 * WP8), bara det som annars skulle ge fel längre fram.
 */
export function valideraKontrakt(raw: unknown): string[] {
  if (!arObjekt(raw)) return ["Sektionen är inte ett objekt"];
  const fel: string[] = [];
  if (typeof raw.id !== "string") fel.push("Sektionen saknar id");
  if (typeof raw.namn !== "string") fel.push("Sektionen saknar namn");
  if (!Array.isArray(raw.kpier)) return [...fel, "Sektionen saknar kpier"];
  const kpier: unknown[] = raw.kpier;
  kpier.forEach((k, i) => {
    if (!arObjekt(k)) { fel.push(`kpier[${i}] är inte ett objekt`); return; }
    const namn = typeof k.id === "string" ? k.id : `kpier[${i}]`;
    if (typeof k.id !== "string") fel.push(`${namn}: saknar id`);
    if (typeof k.namn !== "string") fel.push(`${namn}: saknar namn`);
    if (!["procent", "minuter", "antal"].includes(String(k.enhet))) fel.push(`${namn}: okänd enhet ${String(k.enhet)}`);
    if (!Array.isArray(k.tidsserie)) { fel.push(`${namn}: saknar tidsserie`); return; }
    const serie: unknown[] = k.tidsserie;
    serie.forEach((p, j) => {
      if (!arObjekt(p) || typeof p.period !== "string" || !/^\d{4}-\d{2}-\d{2}/.test(p.period)) {
        fel.push(`${namn}: tidsserie[${j}] saknar ISO-period`);
      } else if (p.varde !== null && typeof p.varde !== "number") {
        fel.push(`${namn}: tidsserie[${j}] har ett värde som inte är ett tal`);
      }
    });
    if (k.regioner !== undefined) fel.push(...regionfel(k.regioner, namn));
  });
  if (raw.delar !== undefined) {
    if (!Array.isArray(raw.delar)) return [...fel, "delar är inte en lista"];
    const ids = new Set(kpier.map((k) => (arObjekt(k) ? k.id : undefined)));
    const delar: unknown[] = raw.delar;
    delar.forEach((d, i) => {
      if (!arObjekt(d) || !Array.isArray(d.kpi_ids)) { fel.push(`delar[${i}] saknar kpi_ids`); return; }
      const kpiIds: unknown[] = d.kpi_ids;
      kpiIds.forEach((id) => { if (!ids.has(id)) fel.push(`delar[${i}]: okänd indikator ${String(id)}`); });
    });
  }
  return fel;
}

// ── Kontrakt v2 (kapitlet Tillgänglighet, R/teman/tillganglighet/bygg.R) ──
//
// Sektionen skrivs nästan i KapitelModells form: enheterna som träd (parent_id),
// en serie per enhet med n och undertryckning, format, riktning, mål, varianter
// per gräns och väntetidsprofilen. normaliseraV2 lägger bara serierna på ett
// gemensamt periodrutnät och sätter etiketter.

export interface RaPunktV2 { period: string; varde: number | null; n?: number; undertryckt?: boolean }

export interface RaSerieV2 {
  senaste: number | null;
  forandring?: number;
  status?: Status;
  tidsserie: RaPunktV2[];
}

export interface RaKpiV2 {
  id: string;
  namn: string;
  format: { enhet: "procent" | "antal" | "minuter" | "kronor" | "kvot" | "per_invanare"; decimaler: number; etikett: string };
  aggregering: "medel" | "summa" | "andel";
  riktning: "hog" | "lag" | "neutral";
  status: Status | null;
  mal?: number | null;
  fokus: string;
  beskrivning?: string;
  analystext: string;
  fakta?: Fakta;
  kalla?: Kalla;
  noter?: { typ: "seriebrott" | "fotnot" | "lucka" | "undertryckt" | "skala"; period?: string; text: string; begrepp_id?: string }[];
  serier: Record<string, RaSerieV2>;
  jamforelse?: { typ: "foregaende_period"; varde: number; period: string };
  varianter?: { etikett: string; standard: string; val: { id: string; etikett: string; beskrivning?: string; kpi?: RaKpiV2 }[] };
  profil?: { segment: { id: string; etikett: string }[]; serier: Record<string, { period: string; antal: number[] | null; undertryckt?: boolean }[]> };
  uppsattning?: {
    finns: string; valt: string; varfor: string; mal?: string[]; beslut?: string[];
    matt?: { id: number; namn: string }[]; tabell?: string;
  };
}

export interface RaSektionV2 {
  kontrakt_version: 2;
  id: string;
  namn: string;
  dek?: string;
  period?: { iso: string; text: string };
  nasta_period?: { datum: string; etikett: string };
  syntetisk?: boolean;
  min_n?: number;
  enheter: { id: string; namn: string; kortnamn?: string; niva: string; parent_id: string | null; ordning?: number }[];
  avsnitt: { id: string; namn: string; dek?: string; kpi_ids: string[] }[];
  huvudpunkter?: { text: string; kpi_id?: string; ton: "positiv" | "negativ" | "neutral" }[];
  inledning?: string[];
  kallor?: KallaRef[];
  kpier: RaKpiV2[];
}

/** Kontrollerar formen på en v2-sektion. Tom lista = giltig. */
export function valideraKontraktV2(raw: unknown): string[] {
  if (!arObjekt(raw)) return ["Sektionen är inte ett objekt"];
  const fel: string[] = [];
  if (typeof raw.id !== "string") fel.push("Sektionen saknar id");
  if (!Array.isArray(raw.enheter)) fel.push("Sektionen saknar enheter");
  if (!Array.isArray(raw.avsnitt)) fel.push("Sektionen saknar avsnitt");
  if (!Array.isArray(raw.kpier)) return [...fel, "Sektionen saknar kpier"];
  const kpier: unknown[] = raw.kpier;
  kpier.forEach((k, i) => {
    if (!arObjekt(k) || typeof k.id !== "string") { fel.push(`kpier[${i}] saknar id`); return; }
    if (!arObjekt(k.serier)) fel.push(`${k.id}: saknar serier`);
    if (!arObjekt(k.format)) fel.push(`${k.id}: saknar format`);
    if (typeof k.fokus !== "string" || !arObjekt(k.serier) || !arObjekt(k.serier[k.fokus])) fel.push(`${k.id}: saknar fokusens serie`);
  });
  return fel;
}
