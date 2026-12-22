// chatt/RapportChatt.tsx: startsidans chatt, "Fråga om rapporten". Läsaren
// frågar var något finns, och svaret länkar dit. Underlaget är hela rapporten
// som innehållsförteckning (chatt/rapportkontext.ts). Försök (december 2026).
//
// Kapitlen hämtas först när panelen öppnas. Startsidan hämtar dem redan i
// bakgrunden för statusrutan (start/statusIndikatorer.ts), och data/laddning.ts
// cachar dem, så det går oftast direkt. Ett kapitel som inte går att hämta
// beskrivs med det startsidan visar om det.

import { useEffect, useState, type ReactNode } from "react";
import { laddaKapitel } from "../data/laddning";
import type { KapitelModell } from "../data/modell";
import type { StartModell } from "../start/startModell";
import Chatt, { type ChattPanelProps } from "./Chatt";
import { rapportTillKontext } from "./rapportkontext";

const FORSLAG = [
  "Var hittar jag väntetider till operation?",
  "Vilka kapitel har flest avvikelser?",
  "Var finns uppgifter om akutmottagningen?",
];

export interface RapportChattProps extends ChattPanelProps {
  modell: StartModell;
}

export default function RapportChatt({ modell, ...panel }: RapportChattProps): ReactNode {
  const kontext = useRapportKontext(modell, panel.oppen);
  return (
    <Chatt
      {...panel}
      kontext={kontext}
      omfang="rapport"
      rubrik="Fråga om rapporten"
      intro={
        <>
          Fråga var något finns i rapporten eller hur läget ser ut inom ett område, så länkar svaret dit.
          Svaren skrivs av AI (Claude Haiku) utifrån rapportens kapitel, indikatorer och begrepp och kan bli
          fel, så kontrollera det viktiga i rapporten. Skriv inte in personuppgifter.
        </>
      }
      forslag={FORSLAG}
      platshallare="Vad letar du efter?"
    />
  );
}

/** Rapporten som text, när panelen har öppnats. null medan kapitlen hämtas. */
function useRapportKontext(modell: StartModell, aktiv: boolean): string | null {
  const [kontext, setKontext] = useState<string | null>(null);
  useEffect(() => {
    if (!aktiv) return;
    let avbruten = false;
    const poster = modell.teman.flatMap((tema) => tema.kapitel);
    void Promise.allSettled(poster.map((post) => laddaKapitel(post.vy, post.id))).then((resultat) => {
      if (avbruten) return;
      const laddade = new Map<string, KapitelModell>();
      resultat.forEach((utfall, index) => {
        if (utfall.status === "fulfilled") laddade.set(poster[index].id, utfall.value);
      });
      setKontext(rapportTillKontext(modell, laddade));
    });
    return () => {
      avbruten = true;
    };
  }, [modell, aktiv]);
  return kontext;
}
