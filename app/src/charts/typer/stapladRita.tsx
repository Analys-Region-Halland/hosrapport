// charts/typer/stapladRita.tsx: ritningen av väntetidsprofilen (typer/staplad.tsx
// räknar scenen). De statiska lagren är tidsdiagrammens, memoiserade på scenen.
// Överlägget drar en svart ram runt stapeln under pekaren och en hjälplinje
// från plotytans överkant ned till stapeln; övriga staplar tonas inte ned.

import { useContext, type ReactNode } from "react";
import { tema } from "../../design/tema";
import { StatiskaLager } from "../karna/former";
import { RitDelKontext } from "../karna/ritdel";
import { skarp } from "../karna/ritstil";
import type { AktivPunkt, Form, Scen } from "../register";
import type { ChartSpec } from "../spec";

type Rekt = Extract<Form, { typ: "rekt" }>;

function Overlagg({ scen, aktiv }: { scen: Scen; aktiv: AktivPunkt }): ReactNode {
  const delar = scen.lager.find((l) => l.id === "fokus")?.former
    .filter((f): f is Rekt => f.typ === "rekt" && f.index === aktiv.index) ?? [];
  if (!delar.length) return null;
  const tm = tema;
  const topp = Math.min(...delar.map((d) => d.y));
  const botten = Math.max(...delar.map((d) => d.y + d.h));
  const x0 = delar[0].x, bredd = delar[0].b;
  const hj = tm.diagram.hjalplinje;
  const xm = skarp(x0 + bredd/2);
  return (
    <g data-lyft={delar[0].serieId}>
      {topp > scen.plot.y + 1 && (
        <line x1={xm} x2={xm} y1={scen.plot.y} y2={topp} stroke={tm.farg.text3} strokeOpacity={hj.opacitet}
          strokeWidth={hj.bredd} data-hjalplinje="" />
      )}
      <rect x={x0} y={topp} width={bredd} height={botten - topp} fill="none" stroke={tm.farg.black}
        strokeWidth={tm.diagram.staplad.ram} data-markerad={aktiv.index} />
    </g>
  );
}

export function RitaStaplad({ scen, aktiv }: { scen: Scen; spec: ChartSpec; aktiv: AktivPunkt | null; fasta: string[] }): ReactNode {
  const del = useContext(RitDelKontext);
  return (
    <>
      {del !== "overlagg" && <StatiskaLager scen={scen} />}
      {del !== "statisk" && (
        <g data-lager="overlagg" pointerEvents="none">
          {aktiv && <Overlagg scen={scen} aktiv={aktiv} />}
        </g>
      )}
    </>
  );
}
