// figur/Periodval.tsx: periodväljaren i figuren (2026-12-17). Visas när måttet
// finns i mer än en period. Valet byter värdet, läget, analysen och figuren för
// det här måttet, precis som källväljaren (figur/Kallval) på raden under.
// Raden intill säger hur långt perioden sträcker sig och om det finns nyare
// värden i en annan, så att läsaren ser när det lönar sig att byta.

import { useId, type ReactNode } from "react";
import Segmentval from "../ui/Segmentval";
import s from "./Figurval.module.css";

export interface PeriodvalProps {
  val: readonly { vy: string; etikett: string }[];
  aktiv: string;
  onByt(vy: string): void;
  /** "Till och med 2025. Per månad finns värden till och med oktober 2026." */
  hint: string;
  hamtar?: boolean;
  fel?: boolean;
}

export default function Periodval({ val, aktiv, onByt, hint, hamtar = false, fel = false }: PeriodvalProps): ReactNode {
  const etikettId = useId();
  if (val.length < 2) return null;
  const text = fel ? "Värdena kunde inte hämtas. Försök igen." : hamtar ? "Hämtar värdena …" : hint;
  return (
    <div className={s.rad} data-periodval="">
      <span id={etikettId} className={s.etikett}>Period</span>
      <Segmentval val={val.map((x) => ({ id: x.vy, etikett: x.etikett }))} aktiv={aktiv} onByt={onByt} etikettId={etikettId} />
      <span className={s.hint} role="status">{text}</span>
    </div>
  );
}
