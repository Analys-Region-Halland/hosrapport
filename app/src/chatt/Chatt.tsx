// chatt/Chatt.tsx: chattpanelen. Läsaren ställer frågor och Claude Haiku svarar
// ur ett underlag via chattservern (server/chatt.ts). Två varianter:
// KapitelChatt, "Fråga om kapitlet" i kapitlets verktygsrad (underlag
// chatt/kontext.ts), och startsidans "Fråga om rapporten"
// (chatt/RapportChatt.tsx, underlag chatt/rapportkontext.ts). Försök (december 2026).
//
// Beteende
// - Icke-modal dialog i en portal: läsaren kan rulla i rapporten medan panelen
//   är öppen. Kort nere till höger från 640 px, ark från nederkanten under.
// - Escape (via lagerstapeln) och Stäng stänger; fokus går tillbaka till
//   knappen som öppnade panelen. Samtalet ligger kvar tills kapitel eller vy
//   byts (Ram ger komponenten en nyckel per kapitel och vy) eller läsaren börjar om.
// - Svaret visas medan det skrivs. Loggen är aria-busy under tiden, så att
//   skärmläsaren läser svaret först när det är klart.
// - Länkar i svaret ([text](#/adress)) blir länkar inom rapporten, men bara när
//   adressen står i underlaget (chatt/svartext.ts). Ett klick stänger panelen
//   och går dit.

import { useCallback, useEffect, useId, useLayoutEffect, useMemo, useRef, useState, type KeyboardEvent, type MouseEvent, type ReactNode } from "react";
import { createPortal } from "react-dom";
import type { KapitelModell, VyId } from "../data/modell";
import Lank from "../nav/Lank";
import { parse } from "../nav/route";
import Knapp from "../ui/Knapp";
import { useLager } from "../ui/lager";
import { ChattFel, stallFraga } from "./klient";
import { kapitelTillKontext } from "./kontext";
import { GRANS, type ChattMeddelande, type ChattOmfang } from "./protokoll";
import { delaSvar, type Bit } from "./svartext";
import s from "./Chatt.module.css";

/** Det alla varianter har gemensamt: öppen, stäng och knappen som öppnar. */
export interface ChattPanelProps {
  oppen: boolean;
  onStang(): void;
  /** Knappen som öppnar panelen. Får fokus när panelen stängs. */
  ankare: HTMLElement | null;
  /** id på panelen, för aria-controls på knappen. */
  id: string;
}

export interface ChattProps extends ChattPanelProps {
  /** Underlaget Claude svarar ur. null medan det hämtas. */
  kontext: string | null;
  omfang: ChattOmfang;
  rubrik: string;
  /** Texten överst i ett tomt samtal. */
  intro: ReactNode;
  forslag: readonly string[];
  platshallare: string;
}

export default function Chatt({ kontext, omfang, rubrik, intro, forslag, platshallare, oppen, onStang, ankare, id }: ChattProps): ReactNode {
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
  const giltig = useCallback((adress: string) => kontext !== null && kontext.includes(adress), [kontext]);

  // Ett vanligt klick på en länk i svaret: panelen stängs och rapporten går dit
  // (Lank navigerar). Med modifierare öppnas länken i ny flik och panelen ligger kvar.
  const vidLank = (handelse: MouseEvent<HTMLAnchorElement>) => {
    if (handelse.button === 0 && !handelse.metaKey && !handelse.ctrlKey && !handelse.shiftKey && !handelse.altKey) {
      onStangRef.current();
    }
  };

  const skicka = async (text: string) => {
    const fraga = text.trim().slice(0, GRANS.fraga);
    if (!fraga || skriver || fullt || kontext === null) return;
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
      const resultat = await stallFraga({ kontext, omfang, meddelanden: historik }, (delta) => {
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
    <section id={id} role="dialog" aria-modal="false" aria-labelledby={rubrikId} className={s.panel} data-chatt={omfang}>
      <div className={s.huvud}>
        <h2 id={rubrikId} className={s.rubrik}>
          <span className={s.ikon} aria-hidden="true">✦</span>{rubrik}
        </h2>
        {meddelanden.length > 0 && <Knapp onClick={borjaOm}>Börja om</Knapp>}
        <button type="button" className={s.stang} onClick={stang}>Stäng</button>
      </div>

      <div ref={loggRef} className={s.logg} role="log" aria-live="polite" aria-busy={skriver}>
        {meddelanden.length === 0 ? (
          <div className={s.tom}>
            <p className={s.intro}>{intro}</p>
            {kontext === null ? (
              <p className={s.vantar} role="status">Hämtar rapportens innehåll …</p>
            ) : (
              <ul className={s.forslag} aria-label="Förslag på frågor">
                {forslag.map((text) => (
                  <li key={text}>
                    <button type="button" className={s.forslagKnapp} onClick={() => void skicka(text)}>{text}</button>
                  </li>
                ))}
              </ul>
            )}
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
                {meddelande.text ? <Svartext text={meddelande.text} giltig={giltig} vidLank={vidLank} /> : <p className={s.vantar}>Skriver …</p>}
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
            placeholder={platshallare}
            onChange={(handelse) => setUtkast(handelse.target.value)}
            onKeyDown={vidTangent}
          />
          <div className={s.atgard}>
            {skriver ? (
              <Knapp typ="meny" onClick={avbryt}>Avbryt</Knapp>
            ) : (
              utkast.trim() && kontext !== null && <Knapp typ="meny" onClick={() => void skicka(utkast)}>Skicka</Knapp>
            )}
          </div>
        </div>
      )}
    </section>,
    document.body,
  );
}

interface SvartextProps {
  text: string;
  giltig(adress: string): boolean;
  vidLank(handelse: MouseEvent<HTMLAnchorElement>): void;
}

/** Svaret som stycken och listor, med länkar inom rapporten. */
function Svartext({ text, giltig, vidLank }: SvartextProps): ReactNode {
  const bitar = (lista: Bit[]) =>
    lista.map((bit, index) =>
      bit.typ === "lank" ? (
        <Lank key={index} till={parse(bit.adress)} className={s.lank} onClick={vidLank}>{bit.text}</Lank>
      ) : (
        bit.text
      ),
    );
  return delaSvar(text, giltig).map((block, index) =>
    block.typ === "lista" ? (
      <ul key={index} className={s.lista}>
        {block.punkter.map((punkt, punktIndex) => <li key={punktIndex}>{bitar(punkt)}</li>)}
      </ul>
    ) : (
      <p key={index} className={s.stycke}>{bitar(block.bitar)}</p>
    ),
  );
}

// ════════════════════════════════════════════════════════════
//  Kapitlets chatt: "Fråga om kapitlet" i verktygsraden
// ════════════════════════════════════════════════════════════

const KAPITELFORSLAG = [
  "Vad är det viktigaste i kapitlet?",
  "Vilka indikatorer har avvikelse, och vad kan det bero på?",
  "Vad har förändrats sedan föregående period?",
];

export interface KapitelChattProps extends ChattPanelProps {
  kapitel: KapitelModell;
  vy: VyId;
}

export function KapitelChatt({ kapitel, vy, ...panel }: KapitelChattProps): ReactNode {
  const kontext = useMemo(() => kapitelTillKontext(kapitel, vy), [kapitel, vy]);
  return (
    <Chatt
      {...panel}
      kontext={kontext}
      omfang="kapitel"
      rubrik="Fråga om kapitlet"
      intro={
        <>
          Ställ en fråga om kapitlet {kapitel.namn}. Svaren skrivs av AI (Claude Haiku) utifrån kapitlets
          siffror och texter och kan bli fel, så kontrollera det viktiga i rapporten.
          {kapitel.syntetisk && " Kapitlet bygger på påhittade exempeldata."} Skriv inte in personuppgifter.
        </>
      }
      forslag={KAPITELFORSLAG}
      platshallare="Skriv en fråga om kapitlet"
    />
  );
}
