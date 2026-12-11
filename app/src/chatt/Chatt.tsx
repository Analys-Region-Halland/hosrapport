// chatt/Chatt.tsx: panelen "Fråga om kapitlet". Läsaren ställer frågor om
// kapitlet och Claude Haiku svarar ur kapitlets data (chatt/kontext.ts) via
// chattservern (server/chatt.ts). Försök (december 2026).
//
// Beteende
// - Icke-modal dialog i en portal: läsaren kan rulla i rapporten medan panelen
//   är öppen. Kort nere till höger från 640 px, ark från nederkanten under.
// - Escape (via lagerstapeln) och Stäng stänger; fokus går tillbaka till
//   knappen i verktygsraden. Samtalet ligger kvar tills kapitel eller vy byts
//   (Ram ger komponenten en nyckel per kapitel och vy) eller läsaren börjar om.
// - Svaret visas medan det skrivs. Loggen är aria-busy under tiden, så att
//   skärmläsaren läser svaret först när det är klart.

import { useCallback, useEffect, useId, useLayoutEffect, useMemo, useRef, useState, type KeyboardEvent, type ReactNode } from "react";
import { createPortal } from "react-dom";
import type { KapitelModell, VyId } from "../data/modell";
import Knapp from "../ui/Knapp";
import { useLager } from "../ui/lager";
import { ChattFel, stallFraga } from "./klient";
import { kapitelTillKontext } from "./kontext";
import { GRANS, type ChattMeddelande } from "./protokoll";
import s from "./Chatt.module.css";

export interface ChattProps {
  kapitel: KapitelModell;
  vy: VyId;
  oppen: boolean;
  onStang(): void;
  /** Knappen som öppnar panelen. Får fokus när panelen stängs. */
  ankare: HTMLElement | null;
  /** id på panelen, för aria-controls på knappen. */
  id: string;
}

const FORSLAG = [
  "Vad är det viktigaste i kapitlet?",
  "Vilka indikatorer har avvikelse, och vad kan det bero på?",
  "Vad har förändrats sedan föregående period?",
];

export default function Chatt({ kapitel, vy, oppen, onStang, ankare, id }: ChattProps): ReactNode {
  const [meddelanden, setMeddelanden] = useState<ChattMeddelande[]>([]);
  const [utkast, setUtkast] = useState("");
  const [skriver, setSkriver] = useState(false);
  const [fel, setFel] = useState("");
  const [avkortat, setAvkortat] = useState(false);
  const avbrytRef = useRef<AbortController | null>(null);
  const faltRef = useRef<HTMLTextAreaElement>(null);
  const loggRef = useRef<HTMLDivElement>(null);
  const rubrikId = useId();
  const faltId = useId();
  const kontext = useMemo(() => kapitelTillKontext(kapitel, vy), [kapitel, vy]);

  // Stabil stängfunktion för lagerstapeln (ui/lager.ts)
  const onStangRef = useRef(onStang);
  useLayoutEffect(() => {
    onStangRef.current = onStang;
  });
  const stang = useCallback(() => {
    onStangRef.current();
    ankare?.focus({ preventScroll: true });
  }, [ankare]);
  useLager(oppen, stang);

  useEffect(() => {
    if (oppen) faltRef.current?.focus({ preventScroll: true });
  }, [oppen]);
  useEffect(() => () => avbrytRef.current?.abort(), []);
  useEffect(() => {
    const logg = loggRef.current;
    if (logg) logg.scrollTop = logg.scrollHeight;
  }, [meddelanden, fel]);

  const fullt = meddelanden.length + 2 > GRANS.meddelanden;

  const skicka = async (text: string) => {
    const fraga = text.trim().slice(0, GRANS.fraga);
    if (!fraga || skriver || fullt) return;
    const fore = meddelanden;
    const historik: ChattMeddelande[] = [...fore, { roll: "user", text: fraga }];
    setMeddelanden([...historik, { roll: "assistant", text: "" }]);
    setUtkast("");
    setFel("");
    setAvkortat(false);
    setSkriver(true);
    const avbryt = new AbortController();
    avbrytRef.current = avbryt;
    let mottaget = "";
    try {
      const resultat = await stallFraga({ kontext, meddelanden: historik }, (delta) => {
        mottaget += delta;
        const nu = mottaget;
        setMeddelanden((lista) => [...lista.slice(0, -1), { roll: "assistant", text: nu }]);
      }, avbryt.signal);
      setAvkortat(resultat.avkortat);
    } catch (orsak) {
      if (!avbryt.signal.aborted) setFel(orsak instanceof ChattFel ? orsak.message : "Något gick fel. Försök igen.");
      // Utan svar tas frågan bort ur samtalet och läggs tillbaka i fältet
      if (!mottaget.trim()) {
        setMeddelanden(fore);
        setUtkast(fraga);
      }
    } finally {
      setSkriver(false);
      avbrytRef.current = null;
    }
  };

  const avbryt = () => avbrytRef.current?.abort();
  const borjaOm = () => {
    avbryt();
    setMeddelanden([]);
    setFel("");
    setAvkortat(false);
    faltRef.current?.focus();
  };

  const vidTangent = (handelse: KeyboardEvent<HTMLTextAreaElement>) => {
    // Enter skickar, Skift+Enter ger ny rad
    if (handelse.key === "Enter" && !handelse.shiftKey && !handelse.nativeEvent.isComposing) {
      handelse.preventDefault();
      void skicka(utkast);
    }
  };

  if (!oppen || typeof document === "undefined") return null;

  return createPortal(
    <section id={id} role="dialog" aria-modal="false" aria-labelledby={rubrikId} className={s.panel} data-chatt="">
      <div className={s.huvud}>
        <h2 id={rubrikId} className={s.rubrik}>
          <span className={s.ikon} aria-hidden="true">✦</span>Fråga om kapitlet
        </h2>
        {meddelanden.length > 0 && <Knapp onClick={borjaOm}>Börja om</Knapp>}
        <button type="button" className={s.stang} onClick={stang}>Stäng</button>
      </div>

      <div ref={loggRef} className={s.logg} role="log" aria-live="polite" aria-busy={skriver}>
        {meddelanden.length === 0 ? (
          <div className={s.tom}>
            <p className={s.intro}>
              Ställ en fråga om kapitlet {kapitel.namn}. Svaren skrivs av AI (Claude Haiku) utifrån kapitlets
              siffror och texter och kan bli fel, så kontrollera det viktiga i rapporten.
              {kapitel.syntetisk && " Kapitlet bygger på påhittade exempeldata."} Skriv inte in personuppgifter.
            </p>
            <ul className={s.forslag} aria-label="Förslag på frågor">
              {FORSLAG.map((forslag) => (
                <li key={forslag}>
                  <button type="button" className={s.forslagKnapp} onClick={() => void skicka(forslag)}>{forslag}</button>
                </li>
              ))}
            </ul>
          </div>
        ) : (
          meddelanden.map((meddelande, index) =>
            meddelande.roll === "user" ? (
              <p key={index} className={s.fraga}>
                <span className="visuellt-dold">Du: </span>{meddelande.text}
              </p>
            ) : (
              <div key={index} className={s.svar}>
                <p className={s.kicker}><span aria-hidden="true">✦ </span>AI-svar</p>
                {meddelande.text ? <Svartext text={meddelande.text} /> : <p className={s.vantar}>Skriver …</p>}
              </div>
            ),
          )
        )}
        {avkortat && <p className={s.not}>Svaret blev för långt och kortades. Ställ gärna en smalare fråga.</p>}
        {fullt && !skriver && <p className={s.not}>Samtalet är fullt. Börja om för att ställa fler frågor.</p>}
        {fel && <p className={s.fel} role="alert">{fel}</p>}
      </div>

      {!fullt && (
        <div className={s.fragerad}>
          <label className="visuellt-dold" htmlFor={faltId}>Din fråga</label>
          <textarea
            id={faltId}
            ref={faltRef}
            className={s.falt}
            rows={2}
            value={utkast}
            maxLength={GRANS.fraga}
            placeholder="Skriv en fråga om kapitlet"
            onChange={(handelse) => setUtkast(handelse.target.value)}
            onKeyDown={vidTangent}
          />
          <div className={s.atgard}>
            {skriver ? (
              <Knapp typ="meny" onClick={avbryt}>Avbryt</Knapp>
            ) : (
              utkast.trim() && <Knapp typ="meny" onClick={() => void skicka(utkast)}>Skicka</Knapp>
            )}
          </div>
        </div>
      )}
    </section>,
    document.body,
  );
}

/** Svaret som stycken; rader som börjar med bindestreck blir en lista. */
function Svartext({ text }: { text: string }): ReactNode {
  const ren = text.replace(/\*\*(.+?)\*\*/g, "$1");
  return ren.split(/\n{2,}/).map((stycke, index) => {
    const rader = stycke.split("\n").filter((rad) => rad.trim());
    if (rader.length > 0 && rader.every((rad) => /^\s*[-•]\s/.test(rad))) {
      return (
        <ul key={index} className={s.lista}>
          {rader.map((rad, radIndex) => <li key={radIndex}>{rad.replace(/^\s*[-•]\s/, "")}</li>)}
        </ul>
      );
    }
    return <p key={index} className={s.stycke}>{stycke}</p>;
  });
}
