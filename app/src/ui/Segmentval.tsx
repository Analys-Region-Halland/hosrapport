// ui/Segmentval.tsx: ett val bland några få alternativ som en sammanhållen
// knappgrupp (stilguiden 6.1). Används av gränsvalet ovanför analysen
// (rapport/Gransval) och källväljaren i figuren (figur/Kallval). Knappar med
// aria-pressed: valet byter innehåll i samma block, det är ingen navigering.

import type { ReactNode } from "react";
import s from "./Segmentval.module.css";

export interface SegmentvalProps {
  val: readonly { id: string; etikett: string }[];
  aktiv: string;
  onByt(id: string): void;
  /** Id för gruppens synliga etikett. */
  etikettId: string;
}

export default function Segmentval({ val, aktiv, onByt, etikettId }: SegmentvalProps): ReactNode {
  return (
    <div role="group" aria-labelledby={etikettId} className={s.grupp}>
      {val.map((x) => (
        <button key={x.id} type="button" className={s.knapp} aria-pressed={x.id === aktiv}
          onClick={() => { if (x.id !== aktiv) onByt(x.id); }} data-val={x.id}>
          {x.etikett}
        </button>
      ))}
    </div>
  );
}
