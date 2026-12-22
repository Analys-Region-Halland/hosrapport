// Tester för öppna data i appen (2026-12-17): regionernas serier i tätt format,
// källväljaren i figuren och bumpdiagrammets fönster i månads- och kvartalsvyn.

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { kpiTillSpec } from "../charts/kpiTillSpec";
import type { RaSektion } from "../data/kontrakt";
import { HALLAND_ID, RIKET_ID, vyFor, type VyId } from "../data/modell";
import { normalisera } from "../data/normalisera";
import Kallval from "../figur/Kallval";
import { kalljamforelse } from "./kallrader";

const DATA = fileURLToPath(new URL("../../public/data/", import.meta.url));
const las = (fil: string) => JSON.parse(readFileSync(DATA + fil, "utf8")) as RaSektion;
const kapitel = (fil: string) => normalisera(las(fil), fil.split("-")[0] as VyId);

const ar = kapitel("ar-skr-tillganglighet.json");
const manad = kapitel("manad-skr-tillganglighet.json");

describe("regionernas serier i tätt format", () => {
  it("varje region hamnar på sin period och riket blir referens", () => {
    const rasektion = las("manad-skr-tillganglighet.json");
    const raindikator = rasektion.kpier.find((x) => x.regioner)!;
    const matt = manad.kpier.find((x) => x.id === raindikator.id)!;
    const { perioder, serier, riket } = raindikator.regioner!;
    for (const [id, varden] of Object.entries(serier)) {
      const punkter = new Map(matt.serier[id].tidsserie.map((p) => [p.period, p.varde]));
      perioder.forEach((period, i) => expect(punkter.get(period), `${id} ${period}`).toBe(varden[i]));
    }
    const sist = new Map(matt.serier[RIKET_ID].tidsserie.map((p) => [p.period, p.varde]));
    expect(sist.get(perioder.at(-1)!)).toBe(riket!.at(-1));
    expect(matt.jamforelse?.typ).toBe("riket");
  });

  it("samma region heter likadant i årets och månadens figurer", () => {
    const namn = (kap: typeof ar) => new Map(kap.enheter.filter((e) => e.niva === "region").map((e) => [e.id, e.namn]));
    const arsnamn = namn(ar);
    for (const [id, regionnamn] of namn(manad)) expect(regionnamn).toBe(arsnamn.get(id));
    expect(arsnamn.size).toBe(21);
  });
});

describe("källväljaren", () => {
  const telefon = ar.kpier.find((x) => x.id === "kolada-n79179")!;

  it("rapportens eget värde är förvalt och den andra källan är en egen indikator", () => {
    expect(telefon.varianter).toMatchObject({ typ: "kalla", etikett: "Källa" });
    expect(telefon.varianter!.val[0].id).toBe(telefon.varianter!.standard);
    expect(telefon.varianter!.val[0].kpi).toBeUndefined();
    expect(telefon.varianter!.val[1].kpi?.serier[HALLAND_ID].senaste).toBeTypeOf("number");
  });

  it("varje källväljare i rapporten har en förklaring och värden att jämföra", () => {
    const filer = ["ar-skr-tillganglighet", "manad-skr-tillganglighet", "ar-skr-kostnader", "ar-skr-sjukdomsforekomst", "ar-skr-syn-pa-varden"];
    for (const fil of filer) {
      const med = kapitel(`${fil}.json`).kpier.filter((x) => x.varianter?.typ === "kalla");
      expect(med.length, fil).toBeGreaterThan(0);
      for (const matt of med) {
        expect(matt.varianter?.om, matt.id).toBeTruthy();
        const { rader, period } = kalljamforelse(matt, vyFor(matt, fil.split("-")[0] as VyId));
        expect(rader.length, matt.id).toBe(matt.varianter!.val.length);
        expect(period, matt.id).toBeTruthy();
        for (const rad of rader) expect(rad.senaste.period, `${matt.id} ${rad.id}`).not.toBe("");
      }
    }
  });

  it("har en tryckt knapp, förklaring bakom en knapp och en tabell med samma period i alla källor", () => {
    const jamforelse = kalljamforelse(telefon, "ar");
    const html = renderToStaticMarkup(
      <Kallval {...jamforelse} aktiv={jamforelse.rader[0].id} onByt={() => {}} fokusnamn="Halland" om={telefon.varianter?.om} />,
    );
    expect(html.split('aria-pressed="true"')).toHaveLength(2);
    expect(html).toContain('aria-expanded="false"');
    expect(html).toContain("Så skiljer sig källorna");
    expect(html).toContain(`Halland ${jamforelse.period}`);
    expect(html).toContain(`Riket ${jamforelse.period}`);
  });

  it("barn- och ungdomspsykiatrin visar Socialstyrelsen först, med SKR-rapportens värde som val", () => {
    const bup = ar.kpier.find((x) => x.id === "kolada-u79119")!;
    expect(bup.varianter).toMatchObject({ standard: "sos" });
    expect(bup.varianter!.val.map((val) => val.id)).toEqual(["sos", "skr"]);
    expect(bup.status).toBe("gul");
    expect(bup.varianter!.val[1].kpi?.status).toBe("rod");
  });

  it("säger vilken källa läget visar, men bara när förvalet har flera", () => {
    const jamforelse = kalljamforelse(telefon, "ar");
    const rita = (forval?: string) => renderToStaticMarkup(
      <Kallval {...jamforelse} aktiv={jamforelse.rader[0].id} onByt={() => {}} fokusnamn="Halland" forval={forval} />,
    );
    expect(rita("SKR-rapporten")).toContain("sammanfattningen visar SKR-rapporten.");
    expect(rita()).not.toContain("sammanfattningen visar");
  });

  it("visas inte med en enda källa", () => {
    const { rader } = kalljamforelse(telefon, "ar");
    expect(renderToStaticMarkup(<Kallval rader={rader.slice(0, 1)} aktiv="" onByt={() => {}} fokusnamn="Halland" />)).toBe("");
  });
});

describe("placeringen månad för månad", () => {
  it("bumpdiagrammet visar de senaste tretton månaderna och säger månad", () => {
    const matt = manad.kpier.find((x) => x.serier[HALLAND_ID].rank !== undefined && x.serier[HALLAND_ID].tidsserie.length > 20)!;
    const spec = kpiTillSpec(matt, manad, { vy: "manad" }, "rang");
    expect(spec.typ).toBe("bump");
    expect(spec.serier.find((x) => x.id === HALLAND_ID)?.platser).toHaveLength(13);
    expect(spec.tabell.kolumner).toHaveLength(14);
    expect(spec.undertitel).toContain("månad för månad");
  });
});
