import { readFileSync, readdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { tolkaFraga } from "../../server/chatt";
import { TEMAN } from "../data/kapitelinfo";
import type { KapitelModell, VyId } from "../data/modell";
import { normalisera } from "../data/normalisera";
import { format } from "../nav/route";
import { byggDisposition } from "../rapport/ramDisposition";
import { byggStartModell } from "../start/startModell";
import { tolkaRad } from "./klient";
import { kapitelTillKontext, utanMarkering } from "./kontext";
import { GRANS } from "./protokoll";
import { rapportTillKontext } from "./rapportkontext";
import { delaRad, delaSvar } from "./svartext";

const DATA = fileURLToPath(new URL("../../public/data/", import.meta.url));
const kapitelfiler = readdirSync(DATA).filter((fil) => fil.endsWith(".json") && fil !== "index.json").sort();
const vyAv = (fil: string) => fil.split("-")[0] as VyId;

describe("kapitlet som text", () => {
  for (const fil of kapitelfiler) {
    it(`${fil}: namn, alla indikatorer med nummer, ingen markering, ryms`, () => {
      const kap = normalisera(JSON.parse(readFileSync(DATA + fil, "utf8")), vyAv(fil));
      const text = kapitelTillKontext(kap, vyAv(fil));
      expect(text).toContain(`Kapitel: ${kap.namn}`);
      const disp = byggDisposition(kap);
      for (const ind of [...disp.avsnitt.flatMap((avsnitt) => avsnitt.indikatorer), ...disp.indikatorer]) {
        expect(text).toContain(`Indikator ${ind.nummer} ${ind.namn}`);
      }
      expect(text).not.toContain("[[");
      expect(text.length).toBeLessThan(GRANS.kontext);
      if (kap.syntetisk) expect(text).toContain("Exempeldata");
    });
  }

  it("begreppsmarkering blir ren text", () => {
    expect(utanMarkering("Andel [[vardgaranti|inom vårdgarantin]] i dag")).toBe("Andel inom vårdgarantin i dag");
  });
});

describe("rapporten som text (startsidans chatt)", () => {
  const manifest = JSON.parse(readFileSync(DATA + "index.json", "utf8"));
  const modell = byggStartModell(manifest, TEMAN);
  const poster = modell.teman.flatMap((tema) => tema.kapitel);
  const kapitel = new Map<string, KapitelModell>(
    poster.map((post) => [post.id, normalisera(JSON.parse(readFileSync(`${DATA}${post.vy}-${post.id}.json`, "utf8")), post.vy)]),
  );
  const text = rapportTillKontext(modell, kapitel);

  it("har varje kapitel och indikator med nummer och adress, ingen markering, ryms", () => {
    for (const post of poster) {
      expect(text).toContain(`Kapitel ${post.nummer} ${post.namn}. Adress: ${format({ sida: "kapitel", id: post.id, vy: post.vy })}`);
      const disp = byggDisposition(kapitel.get(post.id)!);
      for (const ind of [...disp.avsnitt.flatMap((avsnitt) => avsnitt.indikatorer), ...disp.indikatorer]) {
        expect(text).toContain(`Indikator ${ind.nummer} ${ind.namn}.`);
        expect(text).toContain(format({ sida: "kapitel", id: post.id, vy: post.vy, "i": ind.id }));
      }
    }
    expect(text).toContain("Adress: #/begrepp");
    expect(text).not.toContain("[[");
    expect(text.length).toBeLessThan(GRANS.kontext);
  });

  it("klarar sig utan laddade kapitel", () => {
    const utan = rapportTillKontext(modell, new Map());
    for (const post of poster) expect(utan).toContain(`Kapitel ${post.nummer} ${post.namn}.`);
    expect(utan).not.toMatch(/Indikator \d/);
  });
});

describe("svarets länkar", () => {
  const giltig = (adress: string) => adress === "#/kapitel/akutflode?vy=manad";

  it("gör giltiga adresser till länkar och bara texten av andra", () => {
    expect(delaRad("Se [1.2 Väntetid](#/kapitel/akutflode?vy=manad) i kapitlet.", giltig)).toEqual([
      { typ: "text", text: "Se " },
      { typ: "lank", text: "1.2 Väntetid", adress: "#/kapitel/akutflode?vy=manad" },
      { typ: "text", text: " i kapitlet." },
    ]);
    expect(delaRad("Se [påhittad](#/kapitel/finns-inte?vy=ar) och [extern](https://exempel.se).", giltig)).toEqual([
      { typ: "text", text: "Se påhittad och [extern](https://exempel.se)." },
    ]);
  });

  it("delar svaret i stycken och listor och tar bort fetstil", () => {
    const block = delaSvar("Två ställen:\n\n- [Akut](#/kapitel/akutflode?vy=manad)\n- **Annat**", giltig);
    expect(block).toEqual([
      { typ: "stycke", bitar: [{ typ: "text", text: "Två ställen:" }] },
      { typ: "lista", punkter: [[{ typ: "lank", text: "Akut", adress: "#/kapitel/akutflode?vy=manad" }], [{ typ: "text", text: "Annat" }]] },
    ]);
  });
});

describe("chattserverns kontroll av frågan", () => {
  const fraga = (meddelanden: unknown, kontext: unknown = "Kapitel: Test") => tolkaFraga({ kontext, meddelanden });

  it("godtar en fråga och ett samtal som växlar och slutar med läsaren", () => {
    expect(fraga([{ roll: "user", text: "Hej" }])).toEqual({ kontext: "Kapitel: Test", omfang: "kapitel", meddelanden: [{ roll: "user", text: "Hej" }] });
    expect(tolkaFraga({ kontext: "Rapport", omfang: "rapport", meddelanden: [{ roll: "user", text: "Var?" }] })).toMatchObject({ omfang: "rapport" });
    expect(tolkaFraga({ kontext: "Rapport", omfang: "allt", meddelanden: [{ roll: "user", text: "Var?" }] })).toBeTypeOf("string");
    const samtal = [{ roll: "user", text: "A" }, { roll: "assistant", text: "B" }, { roll: "user", text: "C" }];
    expect(typeof fraga(samtal)).toBe("object");
  });

  it("avvisar fel form, tomma och för långa frågor", () => {
    expect(tolkaFraga(null)).toBeTypeOf("string");
    expect(fraga([])).toBeTypeOf("string");
    expect(fraga([{ roll: "assistant", text: "Hej" }])).toBeTypeOf("string");
    expect(fraga([{ roll: "user", text: "A" }, { roll: "assistant", text: "B" }])).toBeTypeOf("string");
    expect(fraga([{ roll: "user", text: "   " }])).toBeTypeOf("string");
    expect(fraga([{ roll: "user", text: "x".repeat(GRANS.fraga + 1) }])).toBeTypeOf("string");
    expect(fraga([{ roll: "user", text: "Hej" }], "")).toBeTypeOf("string");
    expect(fraga([{ roll: "user", text: "Hej" }], "x".repeat(GRANS.kontext + 1))).toBeTypeOf("string");
    const forLangt = Array.from({ length: GRANS.meddelanden + 1 }, (_, index) => ({ roll: index % 2 ? "assistant" : "user", text: "A" }));
    expect(fraga(forLangt)).toBeTypeOf("string");
  });
});

describe("klientens radtolkning", () => {
  it("läser händelser och hoppar över tomma rader", () => {
    expect(tolkaRad('{"typ":"text","text":"Hej"}')).toEqual({ typ: "text", text: "Hej" });
    expect(tolkaRad("   ")).toBeNull();
    expect(() => tolkaRad("<html>")).toThrow("Chattservern svarade inte som väntat.");
  });
});
