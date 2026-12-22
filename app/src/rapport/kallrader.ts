// rapport/kallrader.ts: raderna i källväljarens jämförelse (figur/Kallval), en
// per källa. Ren funktion. Källorna slutar ofta olika år, så tabellen har både
// värdet samma period i alla källor och det senaste i varje. Annars går det
// inte att se om skillnaden beror på källan eller på perioden.

import { periodKort } from "../charts/text";
import { RIKET_ID } from "../data/modell";
import type { KpiModell, VyId } from "../data/modell";
import { sistaMedVarde, vardeVid } from "../data/normalisera";
import { varde } from "../design/format";
import type { KallvalRad } from "../figur/Kallval";

export interface Kalljamforelse {
  /** Senaste perioden som alla källor har, t.ex. "2024". */
  period?: string;
  rader: KallvalRad[];
}

const fokusserie = (matt: KpiModell) => matt.serier[matt.fokus]?.tidsserie ?? [];

export function kalljamforelse(indikator: KpiModell, vy: VyId): Kalljamforelse {
  const val = (indikator.varianter?.val ?? []).map((rad) => ({ ...rad, kpi: rad.kpi ?? indikator }));
  const perioder = val.length ? fokusserie(val[0].kpi).filter((p) => p.varde !== null).map((p) => p.period) : [];
  const gemensam = perioder.reverse().find((iso) => val.every((rad) => vardeVid(fokusserie(rad.kpi), iso) !== null));
  return {
    ...(gemensam ? { period: periodKort(gemensam, vy) } : {}),
    rader: val.map(({ id, etikett, beskrivning, kpi }) => {
      const punkter = fokusserie(kpi);
      const sist = sistaMedVarde(punkter);
      return {
        id,
        etikett,
        ...(beskrivning ? { beskrivning } : {}),
        ...(gemensam ? { gemensam: {
          fokus: varde(vardeVid(punkter, gemensam), kpi.format),
          riket: varde(vardeVid(kpi.serier[RIKET_ID]?.tidsserie, gemensam), kpi.format),
        } } : {}),
        senaste: {
          varde: varde(sist < 0 ? null : punkter[sist].varde, kpi.format),
          period: sist < 0 ? "" : periodKort(punkter[sist].period, vy),
        },
      };
    }),
  };
}
