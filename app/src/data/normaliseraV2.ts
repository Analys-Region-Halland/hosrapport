// data/normaliseraV2.ts: kontrakt v2 (R/teman/tillganglighet/bygg.R) till
// KapitelModell. Filen är redan nästan i modellens form; här läggs serierna och
// väntetidsprofilen på ett gemensamt periodrutnät, etiketter sätts och
// varianterna normaliseras på samma sätt som indikatorn. Rena funktioner.
//
// Skillnader mot v1: enheterna kommer som träd ur datan (flera nivåer och
// dimensioner), varje punkt kan ha n och undertryckt, och en indikator kan ha
// mål, varianter (andra gränser) och en väntetidsprofil.

import { period as periodText } from "../design/format";
import { valideraKontraktV2 } from "./kontrakt";
import type { RaKpiV2, RaSektionV2 } from "./kontrakt";
import type { Enhet, EnhetSerie, KapitelModell, KpiModell, KpiVariant, Niva, Profil, Punkt, VyId } from "./modell";
import { fyllLuckor, huvudpunkter, periodRutnat } from "./normalisera";

const isoDag = (text: string) => text.slice(0, 10);
const tal = (varde: unknown): number | null => (typeof varde === "number" && Number.isFinite(varde) ? varde : null);

/** Alla perioder som förekommer i en indikator, dess varianter och profil. */
function perioder(rak: RaKpiV2): string[] {
  const ut: string[] = [];
  for (const serie of Object.values(rak.serier)) for (const p of serie.tidsserie) ut.push(isoDag(p.period));
  for (const val of rak.varianter?.val ?? []) if (val.kpi) ut.push(...perioder(val.kpi));
  for (const serie of Object.values(rak.profil?.serier ?? {})) for (const p of serie) ut.push(isoDag(p.period));
  return ut;
}

function kpiV2(rak: RaKpiV2, rutnat: string[], vy: VyId): KpiModell {
  const serier: Record<string, EnhetSerie> = {};
  for (const [id, raSerie] of Object.entries(rak.serier)) {
    const punkter: Punkt[] = raSerie.tidsserie.map((p) => {
      const iso = isoDag(p.period);
      const ut: Punkt = { period: iso, etikett: periodText(iso, vy, "axel"), varde: tal(p.varde) };
      if (typeof p.n === "number") ut.n = p.n;
      if (p.undertryckt) { ut.undertryckt = true; ut.varde = null; }
      return ut;
    });
    const serie: EnhetSerie = { enhet_id: id, senaste: tal(raSerie.senaste), tidsserie: fyllLuckor(punkter, rutnat, vy) };
    if (tal(raSerie.forandring) !== null) serie.forandring = raSerie.forandring;
    if (raSerie.status) serie.status = raSerie.status;
    serier[id] = serie;
  }

  const kpi: KpiModell = {
    id: rak.id,
    namn: rak.namn,
    format: rak.format,
    aggregering: rak.aggregering,
    riktning: rak.riktning,
    status: rak.riktning === "neutral" ? null : rak.status ?? null,
    fokus: rak.fokus,
    serier,
    analystext: rak.analystext ?? "",
    noter: (rak.noter ?? []).map((not) => ({ ...not })),
  };
  const mal = tal(rak.mal);
  if (mal !== null) kpi.mal = mal;
  if (rak.beskrivning) kpi.beskrivning = rak.beskrivning;
  if (rak.fakta) kpi.fakta = rak.fakta;
  if (rak.kalla) kpi.kalla = rak.kalla;
  if (rak.jamforelse && tal(rak.jamforelse.varde) !== null) {
    const iso = isoDag(rak.jamforelse.period);
    kpi.jamforelse = { typ: "foregaende_period", varde: rak.jamforelse.varde, etikett: periodText(iso, vy, "kort"), period: iso };
  }
  if (rak.profil) {
    const profil: Profil = { segment: rak.profil.segment.map((seg) => ({ ...seg })), serier: {} };
    for (const [id, raProfil] of Object.entries(rak.profil.serier)) {
      const per = new Map(raProfil.map((p) => [isoDag(p.period), p]));
      profil.serier[id] = rutnat.map((iso) => {
        const p = per.get(iso);
        const antal = p && Array.isArray(p.antal) && p.antal.every((tal_) => typeof tal_ === "number") ? [...p.antal] : null;
        return { period: iso, antal, ...(p?.undertryckt ? { undertryckt: true } : {}) };
      });
    }
    kpi.profil = profil;
  }
  if (rak.uppsattning) {
    const upp = rak.uppsattning;
    kpi.uppsattning = {
      finns: upp.finns, valt: upp.valt, varfor: upp.varfor,
      mal: [...(upp.mal ?? [])], beslut: [...(upp.beslut ?? [])],
      matt: (upp.matt ?? []).map((m) => ({ ...m })), tabell: upp.tabell ?? "",
    };
  }
  if (rak.varianter?.val.length) {
    kpi.varianter = {
      etikett: rak.varianter.etikett,
      standard: rak.varianter.standard,
      val: rak.varianter.val.map((val) => {
        const ut: KpiVariant = { id: val.id, etikett: val.etikett };
        if (val.beskrivning) ut.beskrivning = val.beskrivning;
        if (val.kpi) {
          const variant = kpiV2(val.kpi, rutnat, vy);
          // Varianten visar samma väntetidsprofil och uppsättning som indikatorn
          if (kpi.profil) variant.profil = kpi.profil;
          if (kpi.uppsattning) variant.uppsattning = kpi.uppsattning;
          ut.kpi = variant;
        }
        return ut;
      }),
    };
  }
  return kpi;
}

/** En v2-sektion som KapitelModell. */
export function normaliseraV2(raw: unknown, vy: VyId): KapitelModell {
  const fel = valideraKontraktV2(raw);
  if (fel.length) throw new Error(`Ogiltig kapitelfil (v2): ${fel.slice(0, 3).join("; ")}`);
  const sek = raw as RaSektionV2;

  const enheter: Enhet[] = sek.enheter.map((raEnhet) => {
    const ut: Enhet = { id: raEnhet.id, namn: raEnhet.namn, niva: raEnhet.niva as Niva, parent_id: raEnhet.parent_id ?? null };
    if (raEnhet.kortnamn) ut.kortnamn = raEnhet.kortnamn;
    if (typeof raEnhet.ordning === "number") ut.ordning = raEnhet.ordning;
    return ut;
  });
  const kpier = sek.kpier.map((rak) => kpiV2(rak, periodRutnat(perioder(rak), vy), vy));

  const kap: KapitelModell = {
    id: sek.id,
    namn: sek.namn,
    huvudpunkter: sek.huvudpunkter?.length ? sek.huvudpunkter.map((h) => ({ ...h })) : huvudpunkter(kpier, vy),
    enheter,
    avsnitt: sek.avsnitt.map((avs) => ({ id: avs.id, namn: avs.namn, ...(avs.dek ? { dek: avs.dek } : {}), kpi_ids: [...avs.kpi_ids] })),
    kpier,
    om_statistiken: sek.inledning ?? [],
    kallor: sek.kallor ?? [],
    leverans: [],
  };
  if (sek.dek) kap.dek = sek.dek;
  if (sek.period) {
    kap.period = { iso: isoDag(sek.period.iso), text: sek.period.text, ...(sek.nasta_period ? { nasta: sek.nasta_period.datum } : {}) };
  }
  if (sek.syntetisk) kap.syntetisk = true;
  // Interna kapitel i kontrakt v2 rangordnar enheterna över tid (bumpdiagram)
  kap.rangordningOverTid = true;
  kap.malIStalletForReferens = true;
  return kap;
}
