// charts/typer/bumpRita.tsx: ritningen av bumpdiagrammet (typer/bump.tsx):
// svaga band varannan plats, platserna till vänster, tidsaxeln, de statiska
// lagren och etiketterna, och linjediagrammets överlägg vid hovring.

import { memo, useContext, type ReactNode } from "react";
import { tema } from "../../design/tema";
import { Etikettkolumn, RitaForm, RitaLager, XAxel } from "../karna/former";
import { GEOMETRI } from "../karna/geometri";
import { TidsOverlagg } from "../karna/Overlagg";
import { RitDelKontext } from "../karna/ritdel";
import { skarp, textAttr } from "../karna/ritstil";
import type { AktivPunkt, Scen } from "../register";
import type { ChartSpec } from "../spec";

/** Platserna till vänster, i axelfärgen; plats 1–3 gröna och feta när topp 3 är markerat. */
function Platser({ scen }: { scen: Scen }): ReactNode {
  const a = textAttr(tema.farg.diagram.axeltext);
  const topp = textAttr(tema.farg.plats.topp.text, 700);
  const harTopp3 = scen.lager.some((l) => l.id === "zon" && l.former.length > 0);
  return (
    <g data-del="yaxel">
      {scen.yTicks.map((tk) => (
        <text key={tk.v} x={scen.plot.x - GEOMETRI.yEtikettLuft} y={tk.y + GEOMETRI.textMitt} textAnchor="end"
          {...(harTopp3 && tk.v <= 3 ? topp : a)}>{tk.text}</text>
      ))}
    </g>
  );
}

const StatiskaBump = memo(function StatiskaBump({ scen }: { scen: Scen }): ReactNode {
  // Topp 3-fältet (zon) ritas först, under platssiffrorna och linjerna
  const zon = scen.lager.filter((l) => l.id === "zon");
  const axel = scen.lager.filter((l) => l.id === "axel");
  const ovriga = scen.lager.filter((l) => l.id !== "axel" && l.id !== "zon");
  return (
    <g data-lager="statisk">
      <RitaLager lager={zon} />
      <Platser scen={scen} />
      <XAxel scen={scen} />
      <RitaLager lager={axel} />
      <RitaLager lager={ovriga} />
      <Etikettkolumn etiketter={scen.etiketter} />
    </g>
  );
});

/**
 * Hovring när alla enheter har egen färg (spec.allaFargade, 2026-10-14): en vit
 * slöja tonar ned allt, och den utpekade enhetens linje, cirklar och namn ritas
 * ovanpå i sin egen färg. Utan utpekad linje bara hjälplinjen vid perioden.
 */
function FargadLyft({ scen, spec, aktiv }: { scen: Scen; spec: ChartSpec; aktiv: AktivPunkt }): ReactNode {
  const tm = tema;
  const xAktiv = scen.stopp.find((p) => p.index === aktiv.index)?.x;
  const hj = tm.diagram.hjalplinje;
  const serie = aktiv.serieId ? spec.serier.find((x) => x.id === aktiv.serieId) : undefined;
  const egen = serie?.fargIndex !== undefined ? tm.diagram.roll.markerad.farg[serie.fargIndex % tm.diagram.roll.markerad.farg.length] : undefined;
  const former = serie ? scen.lager.flatMap((l) => l.former).filter((f) => "serieId" in f && f.serieId === serie.id) : [];
  const etikett = serie ? scen.etiketter.find((e) => e.serieId === serie.id) : undefined;
  return (
    <>
      {serie && <rect x={0} y={0} width={scen.bredd} height={scen.hojd} fill={tm.farg.yta} fillOpacity={0.78} data-sloja="" />}
      {xAktiv !== undefined && (
        <line x1={skarp(xAktiv)} x2={skarp(xAktiv)} y1={scen.plot.y} y2={scen.plot.y + scen.plot.h}
          stroke={tm.farg.text3} strokeOpacity={hj.opacitet} strokeWidth={hj.bredd} data-hjalplinje="" />
      )}
      {serie && (
        <g data-lyft={serie.id}>
          {/* En grå (ej fäst) linje ritas i enhetens egen färg när den lyfts */}
          {former.map((f, i) => <RitaForm key={i} f={f.typ === "linje" && egen ? { ...f, farg: egen, bredd: Math.max(f.bredd, 2.25) } : f} />)}
          {etikett && <Etikettkolumn etiketter={[{ ...etikett, farg: egen ?? etikett.farg, vikt: tm.typ.roll.not.viktStark }]} />}
        </g>
      )}
    </>
  );
}

export function RitaBump({ scen, spec, aktiv }: { scen: Scen; spec: ChartSpec; aktiv: AktivPunkt | null; fasta: string[] }): ReactNode {
  const del = useContext(RitDelKontext);
  return (
    <>
      {del !== "overlagg" && <StatiskaBump scen={scen} />}
      {del !== "statisk" && (
        <g data-lager="overlagg" pointerEvents="none">
          {aktiv && (spec.allaFargade
            ? <FargadLyft scen={scen} spec={spec} aktiv={aktiv} />
            : <TidsOverlagg scen={scen} spec={spec} aktiv={aktiv} />)}
        </g>
      )}
    </>
  );
}

