// data/modell.ts: rapportens datamodell efter normalisering (docs/arkitektur.md 4.1).
// Ägare: WP1. Skapad av WP0 med slutliga typer så att alla paket kompilerar mot
// varandra från början. Ny kod importerar härifrån, aldrig från src/types.ts.
//
// Konventioner från normalisera (WP1):
//   - Regioner och riket har parent_id null. Riket är regionernas referens men
//     inte deras förälder, så att brödsmulan börjar på Region Halland.
//   - Underliggande enheter har parent_id = överordnad enhet ("0013" för sjukhus).
//   - Alla serier i en indikator ligger på samma periodrutnät: en punkt per
//     periodsteg, luckor som varde: null. Samma gäller `dagar`.
//   - EnhetSerie.senaste för regioner och riket är värdet samma period som
//     fokusenhetens senaste värde (rangordningens period).

/** Kolada-id för Region Halland, normalt fokus. */
export const HALLAND_ID = "0013";
/** Kolada-id för riket. */
export const RIKET_ID = "0000";

export type Status = "gron" | "gul" | "rod";
export type VyId = "dag" | "vecka" | "manad" | "kvartal" | "ar";
// Tillägg i WP10: ambulansområde och ambulansstation, så att ambulansuppdragens
// enheter (Nord och Syd) inte kallas sjukhus och kan borras ned till stationer.
export type Niva =
  | "riket" | "region" | "forvaltning" | "sjukhus" | "verksamhet" | "avdelning" | "vardcentral"
  | "ambulansomrade" | "ambulansstation"
  // Tillägg för kapitlet Tillgänglighet: kommunerna (vårdcentralerna i kommunen),
  // mottagningar, och två dimensioner som summerar till regionen men inte är
  // organisation (ingen nedborrning, egen flik i figuren).
  | "kommun" | "mottagning" | "yrkeskategori" | "fas";

/** Nivåer som är dimensioner, inte organisation. */
export const DIMENSIONER: readonly Niva[] = ["yrkeskategori", "fas"];

export interface Enhet {
  id: string;              // Kolada-kod för regioner ("0013" = Region Halland, "0000" = riket), annars slug
  namn: string;
  kortnamn?: string;       // för etiketter under 520 px
  niva: Niva;
  parent_id: string | null;
  ordning?: number;        // naturlig ordning när den är meningsbärande
}

export interface Punkt {
  period: string;          // ISO-datum för periodens början
  etikett: string;
  varde: number | null;    // null = saknas eller undertryckt
  n?: number;
  undertryckt?: boolean;
  yhat?: number; lo80?: number; hi80?: number; lo95?: number; hi95?: number;
  signal?: Status;
}

export interface EnhetSerie {
  enhet_id: string;
  senaste: number | null;
  forandring?: number;
  status?: Status;
  rank?: number;
  rank_av?: number;
  tidsserie: Punkt[];
  dagar?: Punkt[];
}

export interface TalFormat {
  enhet: "procent" | "minuter" | "antal" | "kronor" | "kvot" | "per_invanare";
  decimaler: number;
  etikett: string;         // "%", "min", "kr", "per 100 000 inv."
}

export interface Not {
  typ: "seriebrott" | "fotnot" | "lucka" | "undertryckt" | "skala";
  period?: string;
  text: string;
  begrepp_id?: string;
}

export interface Huvudpunkt {
  text: string;
  kpi_id?: string;
  ton: "positiv" | "negativ" | "neutral";
  /** Ur textbanken, alltså skriven om årets värde. Saknas när punkten är vald med regler. */
  skriven?: true;
}

export interface KpiModell {
  id: string;
  namn: string;
  format: TalFormat;
  aggregering: "medel" | "summa" | "andel";
  riktning: "hog" | "lag" | "neutral";      // ersätter inverterad + utan_mal
  status: Status | null;                      // null för beskrivande mått
  status_fg?: Status;
  fokus: string;                              // enhet_id, normalt "0013"
  serier: Record<string, EnhetSerie>;         // fokus, jämförbara (regioner, riket) och underliggande
  jamforelse?: { typ: "riket" | "foregaende_period"; varde: number; etikett: string; period: string };
  topp3_band?: { period: string; lo: number; hi: number }[];
  analystext: string;
  fakta?: Fakta;                              // oförändrad typ från R
  kalla?: Kalla;                              // oförändrad typ från R
  beskrivning?: string;
  noter: Not[];
  /** Enheten i undertiteln när formatet inte säger nog: "procent av ordinarie arbetstid". */
  enhetText?: string;
  dagar_sammanfattning?: { n_dagar: number; n_i_fas: number; n_bevaka: number; n_avvikelse: number };
  /** Målvärde i indikatorns format (interna kapitel). Ritas som mållinje. */
  mal?: number;
  /** Samma indikator med andra gränser (30, 60, 90 dagar). Läsaren väljer ovanför analysen. */
  varianter?: KpiVarianter;
  /** Väntetidsprofilen: antal per väntetidsintervall, per enhet och period. */
  profil?: Profil;
  /** Uppsättningen i datalagret: vad som finns, hur och varför det redovisas, mål och beslut. */
  uppsattning?: Uppsattning;
  /**
   * Måttets egen period, när den inte är kapitlets, till exempel ett mått som
   * bara finns per månad i ett årskapitel. Läs perioden med vyFor(kpi, vy),
   * aldrig kapitlets vy direkt.
   */
  vy?: VyId;
  /** De kortare perioder måttet också finns i. Läsaren byter i figuren (rapport/usePeriod.ts). */
  upplosningar?: Upplosning[];
  /** Öppet mått som har lagts till och inte ingår i SKR:s rapport. Räknas inte i läget på startsidan. */
  tillagg?: boolean;
}

/** Måttet i en annan period, med dess id i den periodens fil och den senaste perioden (ISO). */
export interface Upplosning { vy: VyId; id: string; till: string }

/** Måttets period, dess egen om den har en, annars kapitlets. */
export const vyFor = (kpi: Pick<KpiModell, "vy">, vy: VyId): VyId => kpi.vy ?? vy;

/** Rutan "Datalagret och redovisningen" (kapitlet Tillgänglighet). */
export interface Uppsattning {
  finns: string;
  valt: string;
  varfor: string;
  /** Nationellt mål, riksnivå och regionens exempelmål, med källa i texten. */
  mal: string[];
  /** Det som behöver beslutas, målnivån först. */
  beslut: string[];
  /** Måtten i datalagrets modell: D_Mått_ID och namn. */
  matt: { id: number; namn: string }[];
  /** Tabellen måtten hämtas ur (fryst eller daglig). */
  tabell: string;
}

/**
 * Varianter av en indikator (kapitlet Tillgänglighet): samma mått med en annan
 * gräns. Standardvarianten är indikatorn själv och saknar därför `kpi`; den
 * används i Läget i korthet, statusen och huvudpunkterna.
 */
export interface KpiVariant { id: string; etikett: string; beskrivning?: string; kpi?: KpiModell }
export interface KpiVarianter {
  etikett: string;
  standard: string;
  val: KpiVariant[];
  /**
   * "kalla": valen är olika källor till samma indikator (öppna data, 2026-12-17).
   * Då står väljaren i figuren, med en förklaring till varför talen skiljer sig.
   */
  typ?: "kalla";
  /** Varför valen ger olika tal. */
  om?: string;
}

/** En period i väntetidsprofilen: ett antal per segment; null = dold eller saknas. */
export interface ProfilPunkt { period: string; antal: number[] | null; undertryckt?: boolean }
export interface Profil { segment: { id: string; etikett: string }[]; serier: Record<string, ProfilPunkt[]> }

export interface AvsnittModell { id: string; namn: string; dek?: string; kpi_ids: string[] }

export interface KapitelModell {
  id: string; namn: string; dek?: string;
  huvudpunkter: Huvudpunkt[];
  enheter: Enhet[];
  avsnitt: AvsnittModell[];                   // tom = kapitel utan avsnitt
  kpier: KpiModell[];
  om_statistiken: string[];                   // dagens `inledning`
  kallor: KallaRef[]; leverans: KallaRef[];
  /** Kapitlets egen senaste period och nästa uppdatering (kontrakt v2), när de skiljer sig från vyns. */
  period?: { iso: string; text: string; nasta?: string };
  /**
   * Kapitlet i tidsläget Senaste månad (rapport/tidslage.ts): så många av måtten
   * visar en månad eller ett kvartal. Övriga finns bara per år. `period` är då
   * den senaste perioden bland dem. Saknas i årsläget.
   */
  senaste?: { antal: number };
  /** Kapitlets egen vy, när den är en annan än sidans (akutflödet i sammanfattningens Senaste månad). */
  vy?: VyId;
  /** Exempeldata: siffrorna är syntetiska. */
  syntetisk?: boolean;
  /**
   * Enheternas rangordning visas som placering över tid (bumpdiagram), och en
   * enhet får sin placering bland syskonen som egen flik (kapitlet
   * Tillgänglighet, 2026-10-14). Utan flaggan: punktdiagram för senaste perioden.
   */
  rangordningOverTid?: boolean;
  /**
   * Ingen streckad referens till överordnad nivå i enheternas grafer; målet
   * ritas i stället (kapitlet Tillgänglighet, 2026-10-14: regionens snitt bland
   * verksamheterna var otydligt, och riket finns inte i datalagret).
   */
  malIStalletForReferens?: boolean;
}

// ── Typer som R levererar oförändrade. Kopierade från src/types.ts (fryst,
//    raderas i WP12b) så att ny kod inte behöver importera därifrån. ──

/** Varifrån en indikator kommer, bortom leveranskanalen. Byggs i R/teman/kolada/kallor.R. */
export interface Kalla {
  /** Nyckel i källregistret, t.ex. "riksstroke". "okand" = ej klassificerad. */
  id: string;
  /** Källans namn så som den ska stå i rapporten. */
  namn: string;
  /** Vem som ansvarar för källan. */
  huvudman: string;
  /** Sorts källa, t.ex. "Nationellt kvalitetsregister". */
  typ: string;
  /** Vad källan är och vad den innebär för tolkningen. */
  om: string;
  url?: string;
  /** Hur ofta källan ger nya siffror. */
  uppdatering?: string;
  /** Koladas egen källformulering, ordagrant ur indikatorbeskrivningen. */
  kolada_kalla?: string;
  /** Databasen uppgiften är hämtad ur, när det inte är källan själv: "Vården i siffror". */
  via?: string;
}

/** Källa i ett kapitels källförteckning: som Kalla, plus antal indikatorer som vilar på den. */
export interface KallaRef extends Omit<Kalla, "kolada_kalla"> {
  n_indikatorer?: number;
  /** Leveransväg som bara gäller de tillagda öppna måtten, inte rapportens egna. */
  oppen?: boolean;
}

/** En påverkansfaktor: kort etikett, förklaring och vid behov en hänvisning. */
export interface Paverkansfaktor {
  rubrik: string;
  text: string;
  kalla?: { namn: string; url?: string };
}

/** Redaktionellt faktaunderlag per indikator (R/teman/kolada/indikatorfakta.R). */
export interface Fakta {
  /** Vad indikatorn räknar, i klartext (täljare och nämnare). */
  matt: string;
  /** Önskvärd riktning, inklusive målnivå där en sådan finns. */
  riktning: string;
  /** Vad måttet inte fångar, och vem som ingår i underlaget. */
  avgransning: string;
  /** Mekanismen: varför talet ligger där det ligger och rör sig som det gör. */
  teori: string;
  /** Det som drar i talet. */
  faktorer: Paverkansfaktor[];
}
