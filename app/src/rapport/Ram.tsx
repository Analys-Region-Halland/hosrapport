// rapport/Ram.tsx: nya rapportens ram (stilguiden 4.5): verktygsrad med
// positionsrad och Exportera, innehållsförteckning som spalt (≥ 1200 px) eller
// ark (under), och sidans innehåll. Rapportens standardvy (App.tsx).
// Ägare: WP6.
//
// Ramen äger läspositionen: den rullar till i när innehållet är `klar`, kör
// scroll-spionen på kapitelsidor och visar aktivt block i positionsraden och
// innehållsförteckningen. Ingen nedtoning av andra block. Startsidan har ingen
// verktygsrad (den har egen brandlist, stilguiden 4.1) och ritar själv sina
// landmärken: brandlisten som <header>, <main> och sidfoten som <footer>
// (egnaLandmarken). Medan den inte kan visas lägger ramen <main> runt det
// som visas i stället.
//
// Tillägg i WP10: ramen ger figurerna routerns tillstånd (FigurAdressKontext),
// och "Kopiera länk till här" tar med figurens läge (v, e) för blocket.

import { useCallback, useEffect, useId, useMemo, useRef, useState, type MouseEvent, type ReactNode } from "react";
import { KapitelChatt } from "../chatt/Chatt";
import { CHATT_URL } from "../chatt/klient";
import type { KapitelModell } from "../data/modell";
import Knapp from "../ui/Knapp";
import { FigurAdressKontext, lankTillBlock } from "../nav/figurlage";
import { format, STANDARDVY, type Route } from "../nav/route";
import { useAktivtBlock, aktivtBlock, useLasposition } from "../nav/scroll";
import { aktuellRoute, navigera, useRouteTillstand } from "../nav/useRoute";
import Innehall from "./Innehall";
import Positionsrad from "./Positionsrad";
import { useBrytpunkt } from "./ramBrytpunkt";
import { laddaAllaKapitel, laddaManifest } from "./ramData";
import { byggDisposition, positionsdelar } from "./ramDisposition";
import type { MenyVal } from "../ui/Meny";
import Verktygsrad from "./Verktygsrad";
import s from "./Ram.module.css";

export interface RamProps {
  /** Kapitlet på kapitelsidor: ger innehållsförteckning och positionsrad. */
  kapitel?: KapitelModell | null;
  /** Innehållet för adressen är laddat och renderat; först då rullar ramen till läspositionen. */
  klar?: boolean;
  /** Sidans namn i positionsraden när sidan inte är ett kapitel. */
  sidnamn?: string;
  /** Startsidan: innehållet har egen header, main och footer. */
  egnaLandmarken?: boolean;
  children?: ReactNode;
}

const RAPPORTTITEL = "Hälso- och sjukvården i Halland";

export default function Ram({ kapitel = null, klar = true, sidnamn = "", egnaLandmarken = false, children }: RamProps): ReactNode {
  const t = useRouteTillstand();
  const { route } = t;
  const bp = useBrytpunkt();
  const aktivt = useAktivtBlock();
  const [arkOppet, setArkOppet] = useState(false);
  const arKapitel = route.sida === "kapitel" && kapitel !== null && kapitel.id === route.id;
  const disp = useMemo(() => (arKapitel && kapitel ? byggDisposition(kapitel) : null), [arKapitel, kapitel]);
  const { val, status } = useExportMeny(route, arKapitel ? kapitel : null);
  // Chatten (försök, december 2026): på kapitelsidor och bara när en chattserver finns.
  // Startsidan har sin egen, om hela rapporten (start/StartSida.tsx).
  const [chattOppen, setChattOppen] = useState(false);
  const [chattKnapp, setChattKnapp] = useState<HTMLButtonElement | null>(null);
  const chattId = useId();
  const visaChatt = CHATT_URL !== null && arKapitel;

  useLasposition(t, klar, arKapitel);

  const hoppa = (e: MouseEvent<HTMLAnchorElement>) => {
    // Inte via adressen: #innehall är ingen rapportadress
    e.preventDefault();
    document.getElementById("innehall")?.focus();
  };

  if (route.sida === "start") {
    return (
      <div className={s.ram} data-ram="" data-sida="start">
        {egnaLandmarken ? children : <main id="innehall" className={s.start} tabIndex={-1}>{children}</main>}
      </div>
    );
  }

  const spalt = disp !== null && bp === "desktop";
  const kapitelVy = route.sida === "kapitel" ? route.vy : STANDARDVY;
  const red = route.sida === "kapitel" && route.red === true;
  const ark = disp !== null && bp !== "desktop";
  const delar = disp ? positionsdelar(disp, aktivt) : [{ id: route.sida, text: sidnamn }];
  const mobil = bp === "mobil";
  const chattknapp = visaChatt ? (
    <Knapp
      typ="meny"
      ikon={mobil}
      ref={setChattKnapp}
      aria-expanded={chattOppen}
      aria-controls={chattOppen ? chattId : undefined}
      aria-label={mobil ? "Fråga om kapitlet" : undefined}
      onClick={() => setChattOppen((oppen) => !oppen)}
      data-chattknapp=""
    >
      <span aria-hidden="true">✦</span>
      {!mobil && "Fråga"}
    </Knapp>
  ) : undefined;

  return (
    <div className={s.ram} data-ram="" data-sida={route.sida} data-spalt={spalt || undefined}>
      <a href="#innehall" className={s.hoppa} onClick={hoppa}>Hoppa till innehållet</a>
      <Verktygsrad meny={val} verktyg={chattknapp} ikonmeny={mobil} status={status} spalt={spalt}>
        <Positionsrad
          delar={delar}
          kort={bp === "mobil"}
          onOppnaInnehall={ark ? () => setArkOppet(true) : undefined}
          innehallOppet={ark && arkOppet}
        />
      </Verktygsrad>
      <div className={s.sida}>
        {spalt && kapitel && <Innehall kapitel={kapitel} aktivt={aktivt} variant="spalt" vy={kapitelVy} red={red} />}
        <main id="innehall" className={s.innehall} tabIndex={-1}>
          {/* Figurerna läser och skriver sitt läge (v, e) i adressen (WP10) */}
          <FigurAdressKontext.Provider value={t}>{children}</FigurAdressKontext.Provider>
        </main>
      </div>
      {ark && kapitel && (
        <Innehall kapitel={kapitel} aktivt={aktivt} variant="ark" oppen={arkOppet} onStang={() => setArkOppet(false)} vy={kapitelVy} red={red} />
      )}
      {visaChatt && kapitel && (
        <KapitelChatt
          key={`${kapitel.id}:${kapitelVy}:${kapitel.senaste ? "senaste" : ""}`}
          kapitel={kapitel}
          vy={kapitelVy}
          oppen={chattOppen}
          onStang={() => setChattOppen(false)}
          ankare={chattKnapp}
          id={chattId}
        />
      )}
    </div>
  );
}

// ════════════════════════════════════════════════════════════
//  Exportera: PowerPoint, Skriv ut, Kopiera länk till här, Redigeringsläge
// ════════════════════════════════════════════════════════════

function useExportMeny(route: Route, kapitel: KapitelModell | null): { val: MenyVal[]; status: string } {
  const [status, setStatus] = useState("");
  const timer = useRef(0);
  const visa = useCallback((text: string) => {
    setStatus(text);
    clearTimeout(timer.current);
    timer.current = window.setTimeout(() => setStatus(""), 5000);
  }, []);
  useEffect(() => () => clearTimeout(timer.current), []);

  // PowerPoint (WP12a): exporten laddas först vid klick. Publiceringsdatumet
  // är manifestets för vyn, som på kapitlets metarad.
  const pptx = async (lista: () => Promise<KapitelModell[]>, titel: string, omfang: "kapitel" | "rapport") => {
    try {
      const vy = "vy" in route ? route.vy : STANDARDVY;
      visa("Skapar PowerPoint-filen.");
      const [kap, manifest, { exporteraPptx }] = await Promise.all([lista(), laddaManifest(), import("../export/pptx")]);
      const publicerad = manifest[vy]?.datum;
      await exporteraPptx(kap, { titel, vy, omfang, ...(publicerad ? { publicerad } : {}) });
      visa("PowerPoint-filen är klar.");
    } catch (e) {
      console.error(e);
      visa("Kunde inte skapa PowerPoint-filen.");
    }
  };

  const kopiera = () => {
    // Länk till blocket läsaren är i just nu, inte till den fördröjda adressen,
    // med figurens visning och fokusenhet (v, e) när blocket har en figur (WP10)
    const till = lankTillBlock(aktuellRoute(), aktivtBlock());
    const url = location.href.split("#")[0] + format(till);
    navigator.clipboard.writeText(url).then(
      () => visa("Länken är kopierad."),
      () => visa("Kunde inte kopiera länken."),
    );
  };

  const val: MenyVal[] = [];
  if (route.sida === "kapitel" && kapitel) {
    val.push({ id: "pptx-kapitel", etikett: "PowerPoint (kapitlet)", onVal: () => void pptx(async () => [kapitel], kapitel.namn, "kapitel") });
  }
  if (route.sida === "kapitel" || route.sida === "sammanfattning") {
    const vy = route.vy;
    val.push({ id: "pptx-rapport", etikett: "PowerPoint (hela rapporten)", onVal: () => void pptx(() => laddaAllaKapitel(vy, route.tid), RAPPORTTITEL, "rapport") });
  }
  val.push({ id: "skriv-ut", etikett: "Skriv ut", onVal: () => print() });
  val.push({ id: "kopiera-lank", etikett: "Kopiera länk till här", onVal: kopiera });
  if (route.sida === "kapitel") {
    val.push({
      id: "redigera",
      etikett: "Redigeringsläge",
      kryssad: route.red === true,
      onVal: () => navigera({ ...route, red: !route.red }, { ersatt: true, rulla: false }),
    });
  }
  return { val, status };
}
