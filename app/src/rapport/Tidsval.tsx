// rapport/Tidsval.tsx: väljaren för hela rapportens tidsläge (2026-12-17), året
// eller senaste månaden. Samma kontroll på startsidan, i sammanfattningen och
// överst i de öppna kapitlen. Valet följer med mellan sidorna (nav/useRoute.ts)
// och vad det gör med kapitlet står i rapport/tidslage.ts.

import { useId, type ReactNode } from "react";
import type { Tidslage } from "../nav/route";
import Segmentval from "../ui/Segmentval";
import s from "./Tidsval.module.css";

export interface TidsvalProps {
  /** Läget läsaren har valt. */
  aktiv: Tidslage;
  onByt(tid: Tidslage): void;
  /** Vad läget visar just nu, på raden intill. */
  hint: string;
  /** Värdena för det valda läget hämtas; sidan visar ännu det förra. */
  hamtar?: boolean;
  fel?: boolean;
}

const VAL: readonly { id: Tidslage; etikett: string }[] = [
  { id: "ar", etikett: "År" },
  { id: "senaste", etikett: "Senaste månad" },
];

export default function Tidsval({ aktiv, onByt, hint, hamtar = false, fel = false }: TidsvalProps): ReactNode {
  const etikettId = useId();
  const text = fel ? "Månadsvärdena kunde inte hämtas. Sidan visar året." : hamtar ? "Hämtar senaste månad …" : hint;
  return (
    <div className={s.rad} data-tidsval="">
      <span id={etikettId} className={s.etikett}>Visa</span>
      <Segmentval val={VAL} aktiv={aktiv} etikettId={etikettId}
        onByt={(id) => onByt(id === "senaste" ? "senaste" : "ar")} />
      <span className={s.hint} role="status">{text}</span>
    </div>
  );
}
