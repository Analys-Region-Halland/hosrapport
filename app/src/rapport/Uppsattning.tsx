// rapport/Uppsattning.tsx: rutan "Datalagret och redovisningen" i en indikator
// (kapitlet Tillgänglighet, uppsättningsfasen). Står efter figuren och före
// fördjupningen. Samma textram som AI-analysen, med ikonen för datalagret och
// markeringen "Under uppsättning".
//
// Innehåll i fast ordning, som en tvåspaltig lista (etiketten till vänster på
// desktop, ovanför på mobil):
//   I datalagret        vad modellen Tillgänglighet har för detta led
//   Redovisning         hur indikatorn redovisas (gränser, nivåer, dimensioner)
//   Varför              motiveringen till skärningen
//   Mål                 nationellt mål, riksnivå och regionens exempelmål, med källa
//   Att besluta         numrerad lista, målnivån först
//   Mått                D_Mått_ID och namn, hopfällt, med tabellen (fryst eller daglig)

import type { ReactNode } from "react";
import type { Uppsattning as UppsattningData } from "../data/modell";
import Textram from "./Textram";
import s from "./Uppsattning.module.css";

export default function Uppsattning({ data }: { data: UppsattningData }): ReactNode {
  return (
    <Textram ikon="data" etikett="Datalagret och redovisningen" markering="Under uppsättning" data={{ "data-uppsattning": "" }}>
      <dl className={s.lista}>
        <dt>I datalagret</dt>
        <dd>{data.finns}</dd>
        <dt>Redovisning</dt>
        <dd>{data.valt}</dd>
        <dt>Varför</dt>
        <dd>{data.varfor}</dd>
        {data.mal.length > 0 && (
          <>
            <dt>Mål</dt>
            <dd>{data.mal.map((rad) => <p key={rad}>{rad}</p>)}</dd>
          </>
        )}
        {data.beslut.length > 0 && (
          <>
            <dt>Att besluta</dt>
            <dd><ol className={s.beslut}>{data.beslut.map((rad) => <li key={rad}>{rad}</li>)}</ol></dd>
          </>
        )}
        {data.matt.length > 0 && (
          <>
            <dt>Mått</dt>
            <dd>
              <details className={s.matt}>
                <summary>{data.matt.length} mått ur {data.tabell.charAt(0).toLocaleLowerCase("sv") + data.tabell.slice(1)}</summary>
                <ul>
                  {data.matt.map((m) => <li key={m.id}><span className={s.id}>{m.id}</span>{m.namn}</li>)}
                </ul>
              </details>
            </dd>
          </>
        )}
      </dl>
    </Textram>
  );
}
