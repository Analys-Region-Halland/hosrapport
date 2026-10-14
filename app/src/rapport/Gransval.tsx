// rapport/Gransval.tsx: val av gräns för en indikator med varianter (kapitlet
// Tillgänglighet: 30, 60 eller 90 dagar). Står mellan rubrikraden och analysen,
// eftersom valet styr både analystexten, figuren och statusen; därför är det
// inte en flik i figuren. Samma segmentkontroll som figurens vyval (stilguiden
// 6.1), med knappar och aria-pressed: valet byter innehåll i blocket under.
// Till höger en kort förklaring av den valda gränsen ("Vårdgarantin",
// "Skuggmått 2028").

import { useId, type ReactNode } from "react";
import type { KpiVarianter } from "../data/modell";
import s from "./Gransval.module.css";

export interface GransvalProps {
  varianter: KpiVarianter;
  aktiv: string;
  onByt(id: string): void;
}

export default function Gransval({ varianter, aktiv, onByt }: GransvalProps): ReactNode {
  const etikettId = useId();
  if (varianter.val.length < 2) return null;
  const vald = varianter.val.find((val) => val.id === aktiv);
  return (
    <div className={s.rad} data-gransval="">
      <span id={etikettId} className={s.etikett}>{varianter.etikett}</span>
      <div role="group" aria-labelledby={etikettId} className={s.grupp}>
        {varianter.val.map((val) => (
          <button key={val.id} type="button" className={s.knapp} aria-pressed={val.id === aktiv}
            onClick={() => { if (val.id !== aktiv) onByt(val.id); }} data-grans={val.id}>
            {val.etikett}
          </button>
        ))}
      </div>
      {vald?.beskrivning && <span className={s.beskrivning} aria-live="polite">{vald.beskrivning}</span>}
    </div>
  );
}
