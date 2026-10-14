// figur/JamforRad.tsx: jämförraden under plotytan, "+ Jämför med …" och chips för fästa serier (stilguiden 6.1).
// Ägare: WP4.
//
// - Knappen öppnar WP5:s ui/Popover med kryssrutor i alfabetisk ordning och
//   senaste värde till höger (rad 34 px). Listan står öppen medan man kryssar.
//   Popovern sköter Escape (lagerstapeln, fokus tillbaka till knappen), klick
//   utanför, Tab ut ur listan och portalen (klipps inte av content-visibility).
// - Första kryssrutan får fokus när listan öppnas.
// - Högst fyra fästa; den femte ersätter den äldsta (figur/fasta.ts).
// - Chips i fästordning: färgstreck i markeringsfärgen, namn och ×. "Rensa"
//   när fler än en är vald. Fokus flyttas till nästa chip (eller knappen) när
//   ett chip tas bort.
// - Visas bara när spec har jämförbara serier. Listan byggs ur spec.jamforbara
//   (redan alfabetisk från WP1, sorteras ändå); tillståndet (fasta) ägs av Figur
//   och delas med diagrammet.
// - Knappens nivå kommer ur spec.jamforNiva: "+ Jämför med region", "+ Jämför
//   med sjukhus", "+ Jämför med avdelning" (tillägg i WP10, i stället för att gissa).

import { useEffect, useId, useRef, useState } from "react";
import type { ChartSpec } from "../charts/spec";
import { varde } from "../design/format";
import { tema } from "../design/tema";
import Knapp from "../ui/Knapp";
import Popover from "../ui/Popover";
import { jamforNamn, markeringsIndex, vaxlaFast } from "./fasta";
import s from "./JamforRad.module.css";

export interface JamforRadProps {
  spec: ChartSpec;
  fasta: string[];
  onFasta(ids: string[]): void;
}

export default function JamforRad({ spec, fasta, onFasta }: JamforRadProps) {
  const nivanamn = spec.jamforNiva?.etikett ?? "region";
  const [oppen, setOppen] = useState(false);
  const [knapp, setKnapp] = useState<HTMLButtonElement | null>(null);
  const lista = useRef<HTMLDivElement>(null);
  const chips = useRef<HTMLDivElement>(null);
  const fokusEfter = useRef<number | null>(null);
  const listaId = useId();

  // Första kryssrutan får fokus när listan öppnas. Popovern fokuserar sin yta i
  // en effekt; nästa bildruta kommer efter alla effekter, även StrictModes omkörning.
  useEffect(() => {
    if (!oppen) return;
    const r = requestAnimationFrame(() =>
      lista.current?.querySelector<HTMLInputElement>("input")?.focus({ preventScroll: true }));
    return () => cancelAnimationFrame(r);
  }, [oppen]);

  // Efter att ett chip tagits bort: fokus till chipet på samma plats, föregående eller knappen.
  useEffect(() => {
    const i = fokusEfter.current;
    if (i === null) return;
    fokusEfter.current = null;
    const kvar = [...(chips.current?.querySelectorAll<HTMLButtonElement>("[data-chip]") ?? [])];
    (kvar[Math.min(i, kvar.length - 1)] ?? knapp)?.focus();
  }, [fasta, knapp]);

  const jamforbara = spec.jamforbara ?? [];
  if (jamforbara.length === 0) return null;

  const alfabetisk = [...jamforbara].sort((a, b) => a.namn.localeCompare(b.namn, "sv"));
  const tips = spec.typ === "linje" || spec.typ === "rangordning"
    ? "Högst fyra åt gången. Du kan också klicka på en linje i grafen."
    : "Högst fyra åt gången.";

  const taBort = (id: string, i: number) => {
    fokusEfter.current = i;
    onFasta(fasta.filter((f) => f !== id));
  };

  const rensaAlla = () => { fokusEfter.current = 0; onFasta([]); };

  return (
    <div className={s.rad} data-jamfor="">
      <Knapp
        ref={setKnapp}
        typ="meny"
        aria-haspopup="dialog"
        aria-expanded={oppen}
        aria-controls={oppen ? listaId : undefined}
        onClick={() => setOppen((o) => !o)}
        data-jamfor-knapp=""
      >
        <span className={s.knappInnehall}>
          <IkonLager />
          Jämför med {nivanamn}
          {fasta.length > 0 && <span className={s.antal} aria-label={`, ${fasta.length} valda`}>{fasta.length}</span>}
          <IkonPil oppen={oppen} />
        </span>
      </Knapp>
      <Popover oppen={oppen} onStang={() => setOppen(false)} ankare={knapp} etikett={`Jämför med ${nivanamn}`} id={listaId}>
        <div ref={lista} className={s.lista} data-jamfor-lista="">
          <div className={s.listhuvud}>
            <p className={s.tips}>{tips}</p>
            {fasta.length > 0 && (
              <button type="button" className={s.rensaLank} onClick={rensaAlla} data-rensa-lista="">Rensa alla</button>
            )}
          </div>
          <div className={s.rader}>
            {alfabetisk.map((j) => {
              const vald = fasta.includes(j.enhetId);
              const farg = vald ? markeringsIndex(spec, fasta, j.enhetId) : null;
              return (
                <label key={j.enhetId} className={s.val} style={{ minBlockSize: tema.komponent.jamforLista.radhojd }} data-vald={vald || undefined}>
                  <input
                    type="checkbox"
                    value={j.enhetId}
                    checked={vald}
                    onChange={() => onFasta(vaxlaFast(fasta, j.enhetId))}
                  />
                  {farg !== null && <span className={s.prick} aria-hidden="true" style={{ background: `var(--farg-diagram-markering-${farg})` }} />}
                  <span className={s.namn}>{j.namn}</span>
                  <span className={s.varde}>{varde(j.senaste, spec.y.format)}</span>
                </label>
              );
            })}
          </div>
        </div>
      </Popover>
      {fasta.length > 0 && (
        <div ref={chips} className={s.chips} data-chips="">
          {fasta.map((id, i) => {
            const namn = jamforNamn(spec, id);
            const farg = markeringsIndex(spec, fasta, id);
            return (
              <button
                key={id}
                type="button"
                className={s.chip}
                aria-label={`Ta bort ${namn} ur grafen`}
                title={`Ta bort ${namn}`}
                onClick={() => taBort(id, i)}
                data-chip={id}
                style={{ ["--chipfarg" as string]: `var(--farg-diagram-markering-${farg})` }}
              >
                <span className={s.prick} aria-hidden="true" />
                <span className={s.chipNamn}>{namn}</span>
                <span className={s.kryss} aria-hidden="true">
                  <svg viewBox="0 0 12 12"><path d="M3 3l6 6M9 3l-6 6" /></svg>
                </span>
              </button>
            );
          })}
          <button type="button" className={s.rensa} onClick={rensaAlla} data-rensa="">
            <svg className={s.ikon} viewBox="0 0 16 16" aria-hidden="true">
              <path d="M3 4.5h10M6.5 4.5V3h3v1.5M4.5 4.5l.6 8.5h5.8l.6-8.5" />
            </svg>
            Rensa alla
          </button>
        </div>
      )}
    </div>
  );
}

/** Ikon för jämförelsen: två lager linjer. */
function IkonLager() {
  return (
    <svg className={s.ikon} viewBox="0 0 16 16" aria-hidden="true">
      <path d="M2 11.5l3.5-3 3 2 5.5-5" />
      <path d="M2 7l3.5-2.5 3 1.5 5.5-3.5" className={s.ikonSvag} />
    </svg>
  );
}

/** Pil som visar att listan fälls ut. */
function IkonPil({ oppen }: { oppen: boolean }) {
  return (
    <svg className={`${s.pil} ${oppen ? s.pilOppen : ""}`} viewBox="0 0 12 12" aria-hidden="true">
      <path d="M3 4.5l3 3 3-3" />
    </svg>
  );
}
