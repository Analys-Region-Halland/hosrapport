// charts/karna/malfalt.ts: fältet mellan en linje och mållinjen (interna
// kapitel, 2026-10-14). Där linjen ligger över målet är fältet svagt grönt, där
// den ligger under svagt rött. Ytan följer linjens kurva (curveMonotoneX) och
// klipps lodrätt vid mållinjen, så att kanten ligger exakt mot linjen även där
// den korsar målet. Luckor i serien bryter fältet. Måttets riktning avgör vad
// som är bra: för mått där lägre är bättre byter färgerna sida.

import { area, curveMonotoneX } from "d3";
import type { Tema } from "../../design/tema";
import type { Form } from "../register";

/** Ett värde per periodindex; null = lucka. */
export type MalPunkt = [number, number | null];

export function malFalt(
  serieId: string,
  punkter: MalPunkt[],
  xVid: (index: number) => number,
  yVid: (varde: number) => number,
  mal: number,
  ytan: { topp: number; botten: number },
  tm: Tema,
  lagreArBattre = false,
): Form[] {
  if (!punkter.some((p) => p[1] !== null)) return [];
  const yMal = yVid(mal);
  const gen = area<MalPunkt>()
    .defined((p) => p[1] !== null)
    .curve(curveMonotoneX)
    .x((p) => xVid(p[0]))
    .y0(yMal)
    .y1((p) => yVid(p[1] as number));
  const bana = gen(punkter) ?? "";
  if (!bana) return [];
  const falt = tm.diagram.malfalt;
  const over = lagreArBattre ? falt.under : falt.over;
  const under = lagreArBattre ? falt.over : falt.under;
  return [
    { typ: "falt", serieId: `${serieId}-over-mal`, bana, farg: over, klipp: { fran: ytan.topp, till: yMal } },
    { typ: "falt", serieId: `${serieId}-under-mal`, bana, farg: under, klipp: { fran: yMal, till: ytan.botten } },
  ];
}
