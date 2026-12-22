// figur/Kallval.tsx: källväljaren i figuren (2026-12-17). Visas när flera
// källor ger olika tal för samma indikator. Läsaren väljer källa, och värdet,
// läget, analysen och figuren följer valet. Knappen "Så skiljer sig källorna"
// öppnar förklaringen och en tabell där källorna står bredvid varandra.

import { useId, useState, type ReactNode } from "react";
import Segmentval from "../ui/Segmentval";
import g from "./Figurval.module.css";
import s from "./Kallval.module.css";

export interface KallvalRad {
  id: string;
  etikett: string;
  beskrivning?: string;
  gemensam?: { fokus: string; riket: string };
  senaste: { varde: string; period: string };
}

export interface KallvalProps {
  rader: KallvalRad[];
  /** Senaste perioden som alla källor har. */
  period?: string;
  aktiv: string;
  onByt(id: string): void;
  /** Varför källorna ger olika tal. */
  om?: string;
  /** Regionens namn i tabellen. */
  fokusnamn: string;
  /** Källan som Läget i korthet och sammanfattningen visar, "SKR-rapporten". Utelämnas när förvalet inte har flera källor. */
  forval?: string;
}

export default function Kallval({ rader, period, aktiv, onByt, om, fokusnamn, forval }: KallvalProps): ReactNode {
  const etikettId = useId();
  const panelId = useId();
  const [oppen, setOppen] = useState(false);
  if (rader.length < 2) return null;
  const vald = rader.find((rad) => rad.id === aktiv);
  return (
    <div className={s.kallval} data-kallval="">
      <div className={g.rad}>
        <span id={etikettId} className={g.etikett}>Källa</span>
        <Segmentval val={rader} aktiv={aktiv} onByt={onByt} etikettId={etikettId} />
        {vald?.beskrivning && <span className={s.beskrivning} aria-live="polite">{vald.beskrivning}</span>}
        <button type="button" className={s.info} aria-expanded={oppen} aria-controls={panelId} onClick={() => setOppen((v) => !v)}>
          Så skiljer sig källorna
        </button>
      </div>
      <div id={panelId} className={s.panel} hidden={!oppen}>
        {om && <p className={s.om}>{om}</p>}
        <div className={s.tabellyta}>
          <table className={s.tabell}>
            <caption className="visuellt-dold">Värdet i varje källa</caption>
            <thead>
              <tr>
                <th scope="col">Källa</th>
                {period && <th scope="col" className={s.tal}>{fokusnamn} {period}</th>}
                {period && <th scope="col" className={s.tal}>Riket {period}</th>}
                <th scope="col" className={s.tal}>{fokusnamn} senast</th>
              </tr>
            </thead>
            <tbody>
              {rader.map((rad) => (
                <tr key={rad.id} data-vald={rad.id === aktiv ? "" : undefined}>
                  <th scope="row">{rad.etikett}</th>
                  {period && <td className={s.tal}>{rad.gemensam?.fokus}</td>}
                  {period && <td className={s.tal}>{rad.gemensam?.riket}</td>}
                  <td className={s.tal}>{rad.senaste.varde} <span className={s.period}>({rad.senaste.period})</span></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <p className={s.om}>
          Läget, analysen och figuren följer den källa du väljer.
          {forval && ` Läget i korthet och sammanfattningen visar ${forval}.`}
        </p>
      </div>
    </div>
  );
}
