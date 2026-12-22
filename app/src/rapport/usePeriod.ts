// rapport/usePeriod.ts: måttet i den period läsaren har valt i figuren
// (2026-12-17). Värdena per kvartal och månad ligger i egna filer, som hämtas
// första gången någon väljer perioden och sedan finns i cachen
// (data/laddning.ts). Medan filen hämtas står den förra perioden kvar, så att
// figuren inte försvinner, och går det inte alls går valet tillbaka till
// förvalet med ett meddelande.

import { useCallback, useEffect, useState } from "react";
import { laddaKapitel } from "../data/laddning";
import { vyFor, type KapitelModell, type KpiModell, type VyId } from "../data/modell";
import { giltigPeriod } from "./perioder";

/** Måttet i en period, med kapitelmodellen som dess enheter slås upp i. */
export interface PeriodensMatt { vy: VyId; kpi: KpiModell; kapitel: KapitelModell }

export interface PeriodTillstand extends PeriodensMatt {
  /** Perioden läsaren har valt. Skiljer sig från `vy` medan värdena hämtas. */
  vald: VyId;
  hamtar: boolean;
  fel: boolean;
  byt(vy: VyId | undefined): void;
}

/**
 * Måttet ur periodens fil under indikatorns eget id, namn och faktaunderlag, så
 * att rubrik, adress och kommentarer gäller samma indikator i alla perioder.
 */
export function somIndikatorn(matt: KpiModell, indikator: KpiModell): KpiModell {
  const ut: KpiModell = { ...matt, id: indikator.id, namn: indikator.namn };
  const fakta = matt.fakta ?? indikator.fakta;
  if (fakta) ut.fakta = fakta;
  if (matt.varianter) {
    const val = matt.varianter.val.map((x) => (x.kpi ? { ...x, kpi: somIndikatorn(x.kpi, indikator) } : x));
    ut.varianter = { ...matt.varianter, val };
  }
  return ut;
}

export function usePeriod(indikator: KpiModell, kapitel: KapitelModell, vy: VyId, start: VyId | undefined): PeriodTillstand {
  const egen = vyFor(indikator, vy);
  const [vald, setVald] = useState<VyId>(() => giltigPeriod(indikator, vy, start));
  const [hamtad, setHamtad] = useState<PeriodensMatt | null>(null);
  const [fel, setFel] = useState(false);

  useEffect(() => {
    const post = indikator.upplosningar?.find((x) => x.vy === vald);
    if (!post) return;
    let avbruten = false;
    laddaKapitel(post.vy, kapitel.id).then((kap) => {
      if (avbruten) return;
      const matt = kap.kpier.find((x) => x.id === post.id);
      if (!matt) throw new Error(`${post.id} saknas i ${post.vy}`);
      setHamtad({ vy: post.vy, kpi: somIndikatorn(matt, indikator), kapitel: kap });
    }).catch(() => {
      if (avbruten) return;
      setFel(true);
      setVald(egen);
    });
    return () => { avbruten = true; };
  }, [indikator, kapitel.id, vald, egen]);

  const byt = useCallback((ny: VyId | undefined) => {
    const period = giltigPeriod(indikator, vy, ny);
    setFel(false);
    setVald(period);
    if (period === egen) setHamtad(null);
  }, [indikator, vy, egen]);

  const visad: PeriodensMatt = vald !== egen && hamtad ? hamtad : { vy: egen, kpi: indikator, kapitel };
  return { ...visad, vald, hamtar: visad.vy !== vald, fel, byt };
}
