// Tester för hela rapportens tidsläge, året eller senaste månaden (2026-12-17):
// adressen, vilken period varje mått får, statusräkningen och väljaren.

import { existsSync, readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { periodLopande } from "../charts/text";
import { kapitelTillKontext } from "../chatt/kontext";
import { kapitelInfo } from "../data/kapitelinfo";
import type { RaManifest, RaSektion } from "../data/kontrakt";
import { vyFor, type KapitelModell, type VyId } from "../data/modell";
import { nastaPeriod, normalisera } from "../data/normalisera";
import { planeraDeck } from "../export/innehall";
import { format, medTidslage, parse, sammaSida, type Route } from "../nav/route";
import { skapaRouter, type Plats } from "../nav/useRoute";
import { raknaLista, statusIndikatorer } from "../start/statusIndikatorer";
import Indikator from "./Indikator";
import KapitelSida from "./KapitelSida";
import { oversiktRader } from "./oversikt";
import { periodvalFor } from "./perioder";
import { radUtveckling } from "./radUtveckling";
import { analysrubrik, senastePeriod } from "./rapportText";
import { manadsrorelser, senasteIKapitlen, senasteKapitel, senastePost, senasteVyer, tidshint } from "./tidslage";
import Tidsval from "./Tidsval";

const DATA = fileURLToPath(new URL("../../public/data/", import.meta.url));
const las = (fil: string): unknown => JSON.parse(readFileSync(`${DATA}${fil}.json`, "utf8"));
const kapitel = (vy: VyId, id: string) => normalisera(las(`${vy}-${id}`) as RaSektion, vy);

const index = las("index") as RaManifest;
const OPPNA = index.ar!.sektioner.map((post) => post.id).filter((id) => kapitelInfo(id)?.datatyp === "oppen");

function senaste(id: string): { ar: KapitelModell; nu: KapitelModell } {
  const ar = kapitel("ar", id);
  const filer = new Map(senasteVyer(ar, "ar").map((vy) => [vy, kapitel(vy, id)] as const));
  return { ar, nu: senasteKapitel(ar, "ar", filer) };
}
const PAR = OPPNA.map(senaste);
const { ar, nu } = PAR[OPPNA.indexOf("skr-tillganglighet")];
const matt = (kap: KapitelModell, id: string) => kap.kpier.find((kpi) => kpi.id === id)!;

describe("tidsläget i adressen", () => {
  it.each([
    "#/?tid=senaste",
    "#/sammanfattning?vy=ar&tid=senaste",
    "#/kapitel/skr-tillganglighet?vy=ar&tid=senaste&i=kolada-n79221&p=ar",
  ])("%s är kanonisk", (hash) => {
    expect(format(parse(hash))).toBe(hash);
  });

  it("året är förvalet och skrivs inte ut, och okända värden faller bort", () => {
    expect(format(parse("#/?tid=ar"))).toBe("#/");
    expect(format(parse("#/sammanfattning?vy=ar&tid=imorgon"))).toBe("#/sammanfattning?vy=ar");
  });

  it("ärvs av sidor som har ett tidsläge, men inte av de andra", () => {
    expect(format(medTidslage({ sida: "sammanfattning", vy: "ar" }, "senaste"))).toBe("#/sammanfattning?vy=ar&tid=senaste");
    expect(format(medTidslage({ sida: "om" }, "senaste"))).toBe("#/om");
    expect(medTidslage({ sida: "start", tid: "ar" }, "senaste")).toEqual({ sida: "start", tid: "ar" });
  });

  it("är en egen sida för rullningen", () => {
    const till: Route = { sida: "kapitel", id: "skr-kostnader", vy: "ar" };
    expect(sammaSida(till, { ...till, tid: "senaste" })).toBe(false);
    expect(sammaSida(till, { ...till, tid: "ar" })).toBe(true);
  });
});

describe("routern tar med tidsläget", () => {
  function provrouter(start: string) {
    const historik = [start];
    let vid = () => {};
    const plats: Plats = {
      hash: () => historik[historik.length - 1],
      push: (hash) => { historik.push(hash); },
      ersatt: (hash) => { historik[historik.length - 1] = hash; },
      lyssna: (lyssnare) => { vid = lyssnare; },
    };
    const router = skapaRouter(plats);
    router.prenumerera(() => {});
    return { router, plats, bakat: () => { historik.pop(); vid(); } };
  }

  it("från startsidan, via begreppen, till ett kapitel", () => {
    const { router, plats } = provrouter("#/");
    router.navigera({ sida: "start", tid: "senaste" });
    expect(plats.hash()).toBe("#/?tid=senaste");
    router.navigera({ sida: "begrepp" });
    expect(plats.hash()).toBe("#/begrepp");
    expect(router.tidslage()).toBe("senaste");
    router.navigera({ sida: "kapitel", id: "skr-kostnader", vy: "ar" });
    expect(plats.hash()).toBe("#/kapitel/skr-kostnader?vy=ar&tid=senaste");
  });

  it("tillbaka till året tar bort det, och bakåt ångrar bytet", () => {
    const { router, plats, bakat } = provrouter("#/?tid=senaste");
    router.navigera({ sida: "start", tid: "ar" });
    expect(plats.hash()).toBe("#/");
    expect(router.tidslage()).toBe("ar");
    bakat();
    expect(router.tidslage()).toBe("senaste");
  });
});

describe("kapitlet i läget Senaste månad", () => {
  it("har samma mått i samma ordning, med samma id, namn och tillägg", () => {
    for (const par of PAR) {
      expect(par.nu.kpier.map((kpi) => [kpi.id, kpi.namn, kpi.tillagg])).toEqual(par.ar.kpier.map((kpi) => [kpi.id, kpi.namn, kpi.tillagg]));
      expect(par.nu.avsnitt).toEqual(par.ar.avsnitt);
    }
  });

  it("visar aldrig ett äldre värde än året, och alla mått har ett värde", () => {
    for (const par of PAR) {
      par.nu.kpier.forEach((kpi, nr) => {
        const fore = par.ar.kpier[nr];
        const slut = (visad: typeof kpi) => nastaPeriod(senastePeriod(visad)!, vyFor(visad, "ar"));
        expect(slut(kpi) >= slut(fore), kpi.id).toBe(true);
        expect(kpi.serier[kpi.fokus].senaste, kpi.id).not.toBeNull();
      });
    }
  });

  it("väljer månaden före kvartalet, och kvartalet när det inte finns någon månad", () => {
    expect(senastePost(matt(ar, "kolada-n79221"), "ar")?.vy).toBe("manad");
    const kvartal = PAR.flatMap((par) => par.nu.kpier).filter((kpi) => kpi.vy === "kvartal");
    expect(kvartal.length).toBeGreaterThan(0);
  });

  it("lämnar mått som bara finns per år", () => {
    const bara = ar.kpier.find((kpi) => !kpi.vy && !kpi.upplosningar)!;
    expect(matt(nu, bara.id)).toBe(bara);
  });

  it("jämför med samma period året före, och året går att välja i figuren", () => {
    const telefon = matt(nu, "kolada-n79179");
    expect(radUtveckling(telefon, nu).senaste?.period).toBe("2026-10-01");
    expect(radUtveckling(telefon, nu).foreg?.period).toBe("2025-10-01");
    expect(periodvalFor(telefon, "ar").map((val) => val.etikett)).toEqual(["År", "Månad"]);
  });

  it("varje valbar period finns i sin fil", () => {
    PAR.forEach((par, nr) => {
      for (const kpi of par.nu.kpier) {
        for (const post of kpi.upplosningar ?? []) {
          const fil = post.vy === "ar" ? par.ar : kapitelCache(post.vy, OPPNA[nr]);
          expect(fil.kpier.some((annat) => annat.id === post.id), `${kpi.id} ${post.vy}`).toBe(true);
        }
      }
    });
  });

  it("räknar samma indikatorer i läget som året", () => {
    for (const par of PAR) {
      const summa = (kap: KapitelModell) => {
        const antal = raknaLista(statusIndikatorer(kap, "ar"));
        return antal.gron + antal.gul + antal.rod;
      };
      expect(summa(par.nu)).toBe(summa(par.ar));
    }
    expect(raknaLista(statusIndikatorer(nu, "ar"))).not.toEqual(raknaLista(statusIndikatorer(ar, "ar")));
  });

  it("säger vilken period det gäller, i rubriken, i raderna, i chatten och i exporten", () => {
    expect(nu.period?.text).toBe("oktober 2026");
    expect(analysrubrik(nu, "ar")).toBe("Senaste värden till och med oktober 2026");
    expect(analysrubrik(ar, "ar")).toBe("Årsanalys 2025");
    expect(oversiktRader(nu).every((rad) => rad.avvikandePeriod !== null)).toBe(true);
    expect(kapitelTillKontext(nu, "ar")).toContain("läsaren har valt Senaste månad");
    const deck = planeraDeck(PAR.map((par) => par.nu), { vy: "ar", titel: "Rapporten", omfang: "rapport" });
    // Hela rapporten skriver den senaste perioden i något av kapitlen
    const sist = senasteIKapitlen(PAR.map((par) => par.nu))!;
    expect(sist.iso >= nu.period!.iso).toBe(true);
    expect(JSON.stringify(deck[0])).toContain(`Senaste värden till och med ${sist.text}`);
    expect(senasteIKapitlen(PAR.map((par) => par.ar))).toBeUndefined();
  });

  it("börjar Det viktigaste med månadernas största rörelser sedan samma månad året före", () => {
    const forst = nu.huvudpunkter[0];
    const visad = matt(nu, forst.kpi_id!);
    const utv = radUtveckling(visad, nu);
    expect(visad.vy).toBe("manad");
    expect(visad.tillagg).toBeUndefined();
    for (const punkt of PAR.flatMap((par) => manadsrorelser(par.nu))) {
      const [fran, till] = [...punkt.text.matchAll(/plats\D(\d+)/g)].map((traff) => Number(traff[1]));
      expect(Math.abs(fran - till), punkt.text).toBeGreaterThanOrEqual(3);
    }
    expect(forst.text.replaceAll(String.fromCharCode(0x00a0), " "))
      .toContain(`från plats ${utv.foregPlats?.plats} till plats ${utv.plats?.plats} sedan ${periodLopande(utv.foregPlats!.period, "manad")}.`);
    expect(Number(utv.plats!.period.slice(0, 4)) - Number(utv.foregPlats!.period.slice(0, 4))).toBe(1);
    // Ingen indikator nämns två gånger, och årets punkter är som förut
    for (const par of PAR) expect(new Set(par.nu.huvudpunkter.map((punkt) => punkt.kpi_id)).size).toBe(par.nu.huvudpunkter.length);
    expect(ar.huvudpunkter.some((punkt) => /sedan \S+ 20\d\d/.test(punkt.text))).toBe(false);
  });

  it("behåller skrivna punkter bara för mått som fortfarande visar året", () => {
    const skrivna = PAR.flatMap((par) => par.nu.huvudpunkter.filter((punkt) => punkt.skriven).map((punkt) => ({ par, punkt })));
    expect(skrivna.length).toBeGreaterThan(0);
    for (const { par, punkt } of skrivna) expect(matt(par.nu, punkt.kpi_id!), punkt.text).toBe(matt(par.ar, punkt.kpi_id!));
  });

  it("ett äldre värde markeras mot andra mått med samma periodlängd, inte mot månaderna", () => {
    const rader = new Map(oversiktRader(nu).map((rad) => [rad.kpiId, rad]));
    for (const kpi of nu.kpier) {
      if (senastePeriod(kpi) === "2025-01-01" && !kpi.vy) expect(rader.get(kpi.id)?.aldre, kpi.id).toBe(false);
      if (senastePeriod(kpi) === "2026-10-01") expect(rader.get(kpi.id)?.aldre, kpi.id).toBe(false);
    }
  });
});

describe("väljaren", () => {
  it("är en namngiven knappgrupp med en tryckt knapp", () => {
    const html = renderToStaticMarkup(<Tidsval aktiv="senaste" onByt={() => {}} hint={tidshint(nu, "ar")} />);
    expect(html.split('aria-pressed="true"')).toHaveLength(2);
    expect(html).toContain("48 av 60 mått visas per månad eller kvartal, som längst till och med oktober 2026.");
  });

  it("säger i årsläget hur många mått som har färskare perioder", () => {
    expect(tidshint(ar, "ar")).toBe("48 av 60 mått finns per månad eller kvartal, som längst till och med oktober 2026.");
  });

  it("säger till när värdena hämtas och när det inte gick", () => {
    const rita = (props: { hamtar?: boolean; fel?: boolean }) =>
      renderToStaticMarkup(<Tidsval aktiv="senaste" onByt={() => {}} hint="" {...props} />);
    expect(rita({ hamtar: true })).toContain("Hämtar senaste månad …");
    expect(rita({ fel: true })).toContain("kunde inte hämtas");
  });

  it("står i kapitlets masthead, före Det viktigaste", () => {
    const html = renderToStaticMarkup(
      <KapitelSida kapitel={nu} vy="ar" latFigur={false} tidsval={<Tidsval aktiv="senaste" onByt={() => {}} hint="" />} />,
    );
    expect(html.indexOf("data-tidsval")).toBeGreaterThan(html.indexOf("data-masthead"));
    expect(html.indexOf("data-tidsval")).toBeLessThan(html.indexOf("det-viktigaste"));
  });

  it("figuren står på månaden och erbjuder året", () => {
    const html = renderToStaticMarkup(<Indikator kpi={matt(nu, "kolada-n79179")} kapitel={nu} nummer="1.1" vy="ar" latFigur={false} />);
    expect(html).toMatch(/aria-pressed="true"[^>]*>Månad</);
    expect(html).toContain("Till och med oktober 2026.");
  });
});

const cache = new Map<string, KapitelModell>();
function kapitelCache(vy: VyId, id: string): KapitelModell {
  const nyckel = `${vy}-${id}`;
  if (!existsSync(`${DATA}${nyckel}.json`)) throw new Error(`${nyckel} saknas`);
  const finns = cache.get(nyckel) ?? kapitel(vy, id);
  cache.set(nyckel, finns);
  return finns;
}
