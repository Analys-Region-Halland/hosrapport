// rapport/perioder.ts: periodväljaren i figuren (2026-12-17). Rena funktioner.
//
// Tidsupplösningen hör till måttet, inte till kapitlet. Nästan alla mått finns
// per år, ungefär vart tredje också per månad eller kvartal. Därför har ett
// kapitel en enda lista med mått, och läsaren byter period i den figur där det
// går. Förvalet är den längsta perioden: den jämnar ut säsonger, och det är den
// Läget i korthet, sammanfattningen och startsidan visar.

import { periodLopande } from "../charts/text";
import { vyFor, type KpiModell, type VyId } from "../data/modell";
import { nastaPeriod } from "../data/normalisera";
import { VYER } from "../nav/route";
import { senastePeriod } from "./rapportText";

export interface Periodval {
  vy: VyId;
  etikett: string;
  /** Den senaste perioden med värde, ISO. */
  till: string;
}

const ETIKETT: Record<VyId, string> = { dag: "Dag", vecka: "Vecka", manad: "Månad", kvartal: "Kvartal", ar: "År" };
const PER: Record<VyId, string> = { dag: "dag", vecka: "vecka", manad: "månad", kvartal: "kvartal", ar: "år" };

/** Perioderna måttet finns i, den längsta (förvalet) först. En enda när det inte finns något att välja. */
export function periodvalFor(kpi: KpiModell, vy: VyId): Periodval[] {
  const alla = [{ vy: vyFor(kpi, vy), till: senastePeriod(kpi) ?? "" }, ...(kpi.upplosningar ?? [])];
  return alla
    .sort((ena, andra) => VYER.indexOf(andra.vy) - VYER.indexOf(ena.vy))
    .map((val) => ({ vy: val.vy, etikett: ETIKETT[val.vy], till: val.till }));
}

/** Den önskade perioden om måttet finns i den, annars måttets egen. */
export function giltigPeriod(kpi: KpiModell, vy: VyId, onskad: VyId | undefined): VyId {
  return onskad && kpi.upplosningar?.some((val) => val.vy === onskad) ? onskad : vyFor(kpi, vy);
}

/** Dagen efter periodens slut, så att perioder av olika längd går att jämföra. */
const slut = (val: Periodval) => (val.till ? nastaPeriod(val.till, val.vy) : "");

/**
 * Raden bredvid valet: hur långt den valda perioden sträcker sig, och om det
 * finns nyare värden i en annan. Året 2025 och december 2025 är lika färska.
 * `senast` är den senaste perioden i källan som visas, när den inte är förvalet.
 */
export function periodhint(val: Periodval[], aktiv: VyId, senast?: string): string {
  const post = val.find((rad) => rad.vy === aktiv);
  const vald = post && { ...post, till: senast ?? post.till };
  if (!vald?.till) return "";
  const farskast = val.reduce((bast, rad) => (rad.vy !== aktiv && slut(rad) > slut(bast) ? rad : bast), vald);
  const text = `Till och med ${periodLopande(vald.till, vald.vy)}.`;
  return farskast === vald ? text : `${text} Per ${PER[farskast.vy]} finns värden till och med ${periodLopande(farskast.till, farskast.vy)}.`;
}
