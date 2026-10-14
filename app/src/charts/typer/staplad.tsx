// charts/typer/staplad.tsx: renderare för diagramtypen "staplad", väntetidsprofilen
// (kapitlet Tillgänglighet). Byggd på stapel.tsx.
//
// En stapel per period med högst fyra segment nedifrån och upp (0–30, 31–60,
// 61–90 och över 90 dagar). Stapelns höjd är antalet, så att man ser både hur
// stor kön är och hur stor del av den som har passerat gränserna. Segmenten
// har färgerna i farg.diagram.profil och skiljs med en vit fog. Inga
// legender: segmentens namn står i etikettkolumnen i höjd med segmenten i den
// sista stapeln (stilguiden 6.4). Dolda perioder (minsta antal) får ingen
// stapel; noten förklarar.
//
// Interaktion (karna/interaktion.ts, tid): perioden under pekaren får en svart
// ram och en hjälplinje från plotytans överkant; tooltipen visar antal och
// andel per segment, uppifrån, och summan. Tangentbord: ← → mellan staplar,
// Home/End, Escape.

import { DASH, HART, period, tal, varde } from "../../design/format";
import { standardHojd, tema, type Tema } from "../../design/tema";
import { hogermarginal, placeraEtiketter } from "../karna/etiketter";
import { GEOMETRI } from "../karna/geometri";
import { tidsinteraktion } from "../karna/interaktion";
import { textbredd } from "../karna/matt";
import { skarp } from "../karna/ritstil";
import { linjarSkala, tickText, tidsaxel, tidsTicks, vardeTicks, type Tidsaxel } from "../karna/skalor";
import { liveText } from "../karna/tooltipDelar";
import { vardeVid, type Inmatning, type PunktIndex, type TooltipModell, type TooltipRad } from "../karna/tooltipModell";
import type { AktivPunkt, Etikett, Form, Lager, Renderare, Scen, Stopp } from "../register";
import type { ChartSpec, SpecSerie } from "../spec";
import { stapelGeometri } from "./stapel";
import { RitaStaplad } from "./stapladRita";

type Rekt = Extract<Form, { typ: "rekt" }>;
type Fyrtal = [number, number, number, number];

/** Segmentens serier nedifrån och upp. */
export const segmentSerier = (spec: ChartSpec): SpecSerie[] =>
  spec.serier.filter((serie) => serie.roll === "segment").sort((s1, s2) => (s1.segmentIndex ?? 0) - (s2.segmentIndex ?? 0));

/** Segmentets fyllnadsfärg och etikettfärg (etiketten måste klara 4,5:1). */
export function segmentFarg(index: number, tm: Tema = tema): { fyll: string; text: string } {
  const p = tm.farg.diagram.profil, pt = tm.farg.diagram.profilText;
  return { fyll: p[Math.min(index, p.length - 1)], text: pt[Math.min(index, pt.length - 1)] };
}

/** En yta ur [x, y, bredd, höjd]. */
function yta([x, y, b, h]: Fyrtal) {
  return { x, y, b, h };
}

/** En rektangel som ritform. */
function rekt(serieId: string, index: number, ruta: Fyrtal, farg: string): Rekt {
  return { typ: "rekt", serieId, index, ...yta(ruta), farg };
}

/** Ett pekarmål. */
function stoppVid(serieId: string, index: number, [x, y]: [number, number], varde_: number): Stopp {
  return { serieId, index, x, y, varde: varde_ };
}

function layout(spec: ChartSpec, storlek: { bredd: number; hojd: number }, tm: Tema): Scen {
  const { bredd, hojd } = storlek;
  const axel = tidsaxel(spec);
  const antal = axel.perioder.length;
  const smal = bredd < GEOMETRI.smal;
  const format = spec.y.format;
  const segment = segmentSerier(spec);

  // Antalet per segment på periodrutnätet; null = dold eller saknas
  const varden = segment.map((serie) => {
    const rad: (number | null)[] = Array.from({ length: antal }, () => null);
    serie.punkter?.forEach((p) => {
      const i = axel.index.get(p.period.slice(0, 10));
      if (i !== undefined && p.varde !== null && Number.isFinite(p.varde)) rad[i] = p.varde;
    });
    return rad;
  });
  const summa = Array.from({ length: antal }, (_, i) =>
    (varden.every((rad) => rad[i] !== null) ? varden.reduce((acc, rad) => acc + (rad[i] as number), 0) : null));
  const finns = summa.filter((v): v is number => v !== null);

  const vt = vardeTicks(0, Math.max(0, ...finns), smal, true);
  const tickTexter = vt.ticks.map((v) => tickText(v, format, vt.decimaler));
  const vanster = Math.ceil(Math.max(0, ...tickTexter.map((txt) => textbredd(txt))) + GEOMETRI.yKolumnLuft);

  // Etiketterna: segmentens namn vid sista stapeln med värde
  const sista = summa.reduce<number>((acc, v, i) => (v === null ? acc : i), -1);
  const etikettUnderlag = segment.map((serie, k) => ({
    serieId: serie.id, text: serie.namn, farg: segmentFarg(serie.segmentIndex ?? k, tm).text,
    vikt: 600, interaktiv: false, prioritet: k === segment.length - 1 ? 3 : 2,
  }));
  const sistaText = antal ? period(axel.perioder[antal - 1], axel.vy, "axel") : "";
  const hoger = Math.max(hogermarginal(etikettUnderlag, bredd), Math.ceil(textbredd(sistaText)/2) + GEOMETRI.hogerMin/2);

  const plot = yta([
    vanster,
    GEOMETRI.marginalTopp,
    Math.max(1, bredd - vanster - hoger),
    Math.max(1, hojd - GEOMETRI.marginalTopp - GEOMETRI.axelrad),
  ]);
  const geo = stapelGeometri(antal, plot, tm);
  const ys = linjarSkala([vt.ticks[0], vt.ticks[vt.ticks.length - 1]], plot.y + plot.h, plot.y);
  const y0 = ys(0);
  const fog = tm.diagram.staplad.fog;

  const former: Form[] = [];
  const stopp: Stopp[] = [];
  const toppSerie = segment[segment.length - 1];
  const mittVid = new Map<string, number>();
  summa.forEach((sum, i) => {
    if (sum === null || !toppSerie) return;
    let bas = 0;
    segment.forEach((serie, k) => {
      const v = varden[k][i] as number;
      const yTopp = ys(bas + v), yBotten = ys(bas);
      if (v > 0) {
        // Fogen tas från segmentets överkant, utom för det översta
        const fogHar = k < segment.length - 1 ? fog : 0;
        const ruta: Fyrtal = [geo.mitt(i) - geo.bredd/2, yTopp + fogHar, geo.bredd, Math.max(0, yBotten - yTopp - fogHar)];
        former.push(rekt(serie.id, i, ruta, segmentFarg(serie.segmentIndex ?? k, tm).fyll));
      }
      if (i === sista) mittVid.set(serie.id, (yTopp + yBotten)/2);
      bas += v;
    });
    stopp.push(stoppVid(toppSerie.id, i, [geo.mitt(i), ys(sum)], sum));
  });

  const lager: Lager[] = [
    { id: "fokus", serieIds: segment.map((serie) => serie.id), former },
    {
      id: "punkter", serieIds: [], former: [{
        typ: "streck", x1: plot.x, y1: skarp(y0), x2: plot.x + plot.b, y2: skarp(y0),
        farg: tm.farg.diagram.nollinje, bredd: tm.diagram.nollinje, streck: null,
      }],
    },
  ];

  // Etikettkolumnen till höger om sista stapeln
  const hogerKant = sista >= 0 ? geo.mitt(sista) + geo.bredd/2 : plot.x + plot.b;
  const placerade = sista < 0 ? [] : placeraEtiketter(
    etikettUnderlag.map((e) => ({ ...e, ankarY: mittVid.get(e.serieId) ?? y0 })),
    plot.y + tm.rum[1], plot.y + plot.h, bredd,
  );
  const kolumnX = hogerKant + tm.diagram.etikett.kolumnAvstand - GEOMETRI.koppling.start;
  const etiketter: Etikett[] = placerade.map((e) => {
    const [x, y] = [kolumnX, e.y];
    return {
      serieId: e.serieId, text: e.rader.join(" "), rader: e.rader, helText: e.text, x, y,
      textbredd: Math.max(...e.rader.map((rad) => textbredd(rad, e.vikt))),
      ankarX: hogerKant + 2, ankarY: e.ankarY, farg: e.farg, vikt: e.vikt, interaktiv: false,
    };
  });

  const xTicks = tidsTicks(axel, geo.mitt).map((tk) => {
    const [v, x, text] = [axel.perioder[tk.index], tk.x, tk.text];
    return { v, x, text };
  });
  const yTicks = vt.ticks.map((v, i) => {
    const [y, text] = [ys(v), tickTexter[i]];
    return { v, y, text };
  });
  return { bredd, hojd, plot, xTicks, yTicks, lager, etiketter, stopp };
}

// ── Tooltip ──

/** Antal och andel per segment uppifrån, och summan, för en period. */
export function stapladTooltip(spec: ChartSpec, axel: Tidsaxel, pi: PunktIndex, aktiv: AktivPunkt, _satt: Inmatning): TooltipModell {
  const i = aktiv.index;
  const iso = axel.perioder[i];
  const rubrik = iso ? period(iso, axel.vy, "kort") : "";
  const format = spec.y.format;
  const segment = segmentSerier(spec);
  const varden = segment.map((serie) => vardeVid(pi, serie.id, i));
  const rader: TooltipRad[] = [];
  const noter: string[] = [];
  if (varden.every((v) => v !== null)) {
    const sum = (varden as number[]).reduce((acc, v) => acc + v, 0);
    for (let k = segment.length - 1; k >= 0; k--) {
      const serie = segment[k];
      const v = varden[k] as number;
      rader.push({
        serieId: serie.id, namn: serie.namn, varde: varde(v, format),
        plats: sum > 0 ? `${tal((100*v)/sum, 1)}${HART}%` : DASH,
        farg: segmentFarg(serie.segmentIndex ?? k).fyll, fet: false,
      });
    }
    rader.push({ serieId: null, namn: "Totalt", varde: varde(sum, format), plats: null, farg: null, fet: true });
  } else {
    noter.push(spec.staplad?.undertryckt[i] ? "Värdet visas inte enligt regeln om minsta antal." : `Inget värde ${rubrik}.`);
  }
  return { rubrik, nyMetod: false, rader, noter, uppmaning: null, live: liveText(rubrik, rader, noter, null) };
}

export const staplad: Renderare = {
  typ: "staplad",
  minstaBredd: 240,
  hojd: (bredd) => standardHojd(bredd),
  layout,
  Rita: RitaStaplad,
  interaktion: tidsinteraktion(stapladTooltip),
};
