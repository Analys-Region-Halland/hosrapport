// Tester för periodväljaren i figuren (2026-12-17): vilka perioder som går att
// välja, raden bredvid, måttet i en annan period och mått med egen period.

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import type { RaManifest, RaSektion } from "../data/kontrakt";
import { vyFor, type KpiModell, type VyId } from "../data/modell";
import { normalisera } from "../data/normalisera";
import Periodval from "../figur/Periodval";
import { statusIndikatorer } from "../start/statusIndikatorer";
import Indikator from "./Indikator";
import { giltigPeriod, periodhint, periodvalFor } from "./perioder";
import { radUtveckling } from "./radUtveckling";
import { kapitletsPeriod, nyckeltalDelar, senastePeriod } from "./rapportText";
import { somIndikatorn } from "./usePeriod";

const DATA = fileURLToPath(new URL("../../public/data/", import.meta.url));
const las = (fil: string): unknown => JSON.parse(readFileSync(`${DATA}${fil}.json`, "utf8"));
const kapitel = (fil: string) => normalisera(las(fil) as RaSektion, fil.split("-")[0] as VyId);

const ar = kapitel("ar-skr-tillganglighet");
const manad = kapitel("manad-skr-tillganglighet");
const matt = (kap: typeof ar, id: string) => kap.kpier.find((kpi) => kpi.id === id) as KpiModell;
const telefon = matt(ar, "kolada-n79179");

describe("vilka perioder som går att välja", () => {
  it("den längsta först, och bara måttets egna", () => {
    expect(periodvalFor(telefon, "ar").map((val) => val.etikett)).toEqual(["År", "Månad"]);
    const utan = ar.kpier.find((kpi) => !kpi.upplosningar)!;
    expect(periodvalFor(utan, "ar")).toHaveLength(1);
  });

  it("en okänd eller saknad period ger måttets egen", () => {
    expect(giltigPeriod(telefon, "ar", "manad")).toBe("manad");
    expect(giltigPeriod(telefon, "ar", "vecka")).toBe("ar");
    expect(giltigPeriod(telefon, "ar", undefined)).toBe("ar");
  });

  it("de interna kapitlens mått har ingen väljare i figuren", () => {
    for (const kpi of kapitel("manad-akutflode").kpier) expect(periodvalFor(kpi, "manad")).toHaveLength(1);
  });
});

describe("raden bredvid valet", () => {
  const val = [
    { vy: "ar" as const, etikett: "År", till: "2025-01-01" },
    { vy: "kvartal" as const, etikett: "Kvartal", till: "2026-07-01" },
    { vy: "manad" as const, etikett: "Månad", till: "2026-10-01" },
  ];

  it("säger hur långt perioden räcker och var det finns nyare värden", () => {
    expect(periodhint(val, "ar")).toBe("Till och med 2025. Per månad finns värden till och med oktober 2026.");
    expect(periodhint(val, "manad")).toBe("Till och med oktober 2026.");
  });

  it("följer källan som visas, när den sträcker sig längre än förvalet", () => {
    const kortare = [{ ...val[0], till: "2024-01-01" }, val[2]];
    expect(periodhint(kortare, "ar")).toMatch(/^Till och med 2024\./);
    expect(periodhint(kortare, "ar", "2025-01-01")).toMatch(/^Till och med 2025\./);
  });

  it("jämför på periodens slut, så att året 2025 och december 2025 är lika färska", () => {
    const lika = [val[0], { ...val[2], till: "2025-12-01" }];
    expect(periodhint(lika, "ar")).toBe("Till och med 2025.");
    expect(periodhint(lika, "manad")).toBe("Till och med december 2025.");
  });
});

describe("måttet i en annan period", () => {
  it("behåller indikatorns id, namn och faktaunderlag men har periodens värden", () => {
    const post = telefon.upplosningar!.find((annan) => annan.vy === "manad")!;
    const visad = somIndikatorn(matt(manad, post.id), telefon);
    expect(visad).toMatchObject({ id: telefon.id, namn: telefon.namn, fakta: telefon.fakta });
    expect(senastePeriod(visad)).toBe(post.till);
    expect(visad.analystext).not.toBe(telefon.analystext);
  });

  it("källorna i perioden får också indikatorns namn", () => {
    const besok = matt(ar, "kolada-n79221");
    const visad = somIndikatorn(matt(manad, besok.upplosningar![0].id), besok);
    for (const val of visad.varianter!.val) if (val.kpi) expect(val.kpi.namn).toBe(besok.namn);
  });
});

describe("mått som bara finns per månad i ett årskapitel", () => {
  const eget = ar.kpier.find((kpi) => kpi.vy === "manad")!;

  it("skriver sin egen period och ändrar inte kapitlets", () => {
    expect(vyFor(eget, "ar")).toBe("manad");
    const period = nyckeltalDelar(eget, "ar").delar.at(-1);
    expect(period).toMatch(/20\d\d$/);
    expect(period).not.toMatch(/^20\d\d$/);
    expect(kapitletsPeriod(ar)).toBe("2025-01-01");
  });
});

describe("jämförelsen i Läget i korthet för mått med egen period", () => {
  it("är samma månad året före, som i analysen, medan årsmåtten jämförs med föregående värde", () => {
    const langt = radUtveckling(matt(ar, "sos-lang-vantan-besok"), ar);
    expect(langt.senaste?.period).toBe("2026-10-01");
    expect(langt.foreg?.period).toBe("2025-10-01");
    expect(langt.foregPlats?.period).toBe("2025-10-01");
    expect(langt.battre).toBe(false);
    expect(radUtveckling(telefon, ar).foreg?.period).toBe("2022-01-01");
  });

  it("månadsbyten står inte bland årets huvudpunkter", () => {
    const egna = new Set(ar.kpier.filter((kpi) => kpi.vy).map((kpi) => kpi.id));
    const byten = ar.huvudpunkter.filter((punkt) => punkt.text.includes("föregående"));
    expect(byten.some((punkt) => egna.has(punkt.kpi_id ?? ""))).toBe(false);
  });
});

describe("läget räknar rapportens egna indikatorer", () => {
  it("listan bakom siffrorna är utan tillägg och lika lång som manifestets räkning", () => {
    const sektioner = (las("index") as RaManifest).ar!.sektioner.filter((post) => post.id !== "akutflode");
    expect(sektioner).toHaveLength(8);
    for (const post of sektioner) {
      const lista = statusIndikatorer(kapitel(`ar-${post.id}`), "ar");
      expect(lista.some((rad) => rad.kpi?.tillagg), post.id).toBe(false);
      expect(lista.length, post.id).toBe(post.status.gron + post.status.gul + post.status.rod);
    }
  });
});

describe("väljaren i sidan", () => {
  const rita = (props: Partial<Parameters<typeof Periodval>[0]> = {}) => renderToStaticMarkup(
    <Periodval val={periodvalFor(telefon, "ar")} aktiv="ar" onByt={() => {}} hint="Till och med 2025." {...props} />,
  );

  it("är en namngiven knappgrupp med en tryckt knapp", () => {
    const html = rita();
    expect(html).toContain(">Period<");
    expect(html.split('aria-pressed="true"')).toHaveLength(2);
    expect(html).toContain("Till och med 2025.");
  });

  it("säger till när värdena hämtas och när det inte gick", () => {
    expect(rita({ hamtar: true })).toContain("Hämtar värdena …");
    expect(rita({ fel: true })).toContain("Värdena kunde inte hämtas.");
  });

  it("visas inte med en enda period", () => {
    expect(rita({ val: periodvalFor(telefon, "ar").slice(0, 1) })).toBe("");
  });

  it("står i indikatorns figur, före källan", () => {
    const html = renderToStaticMarkup(<Indikator kpi={telefon} kapitel={ar} nummer="1.1" vy="ar" latFigur={false} />);
    expect(html).toContain("data-periodval");
    expect(html.indexOf("data-periodval")).toBeLessThan(html.indexOf("data-kallval"));
  });
});
