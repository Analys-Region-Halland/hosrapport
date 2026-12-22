// start/StartSida.tsx: startsidan (stilguiden 4.1). En lugn innehållsförteckning:
// brandlist, masthead, Läget just nu, kapitelförteckning per tema och sidfot.
// Ägare: WP11.
//
// Årets siffror kommer ur manifestet (data/laddning.ts, en liten fil) och
// kapitelinfo (data/kapitelinfo.ts). Summering och gruppering finns i
// startModell.ts. Brandlisten och mastheadet ritas direkt, resten när
// manifestet är laddat.
//
// Väljaren År eller Senaste månad (2026-12-17, rapport/Tidsval.tsx) står i Läget
// just nu och gäller hela rapporten. Senaste månad räknas ur kapitlen, eftersom
// manifestet bara har året. Tills alla är hämtade står årets siffror kvar,
// nedtonade, så att Läget just nu aldrig blandar de två.
//
// Landmärken (tillägg i WP12b): brandlisten är sidans <header> och sidfoten
// dess <footer>, båda utanför <main>. Ramen (rapport/Ram.tsx) lägger inget eget
// runt startsidan, så <main id="innehall"> finns här.
//
// Chatten (försök, december 2026): "Fråga om rapporten" i brandlisten öppnar
// chatt/RapportChatt.tsx, där läsaren kan fråga var något finns. Visas bara när
// en chattserver finns (dev-servern eller VITE_CHATT_URL).

import { useId, useMemo, useState, type ReactNode } from "react";
import { CHATT_URL } from "../chatt/klient";
import RapportChatt from "../chatt/RapportChatt";
import { datum } from "../design/format";
import Lank from "../nav/Lank";
import { STANDARDVY, type Tidslage } from "../nav/route";
import { navigera, useTidslage } from "../nav/useRoute";
import { uppdateringsFalt, useManifestVy } from "../rapport/publicering";
import { senasteIKapitlen, TIDSHINT } from "../rapport/tidslage";
import Tidsval from "../rapport/Tidsval";
import Uppdatering from "../ui/Uppdatering";
import Kapitelrad from "./Kapitelrad";
import Statusruta from "./Statusruta";
import { antalMedStatus, summeraStatus, type StartModell } from "./startModell";
import { raknaLista, useStatusIndikatorer, type Kapitellistor } from "./statusIndikatorer";
import { useStartModell } from "./useStartModell";
import s from "./StartSida.module.css";

const LOGO = `${import.meta.env.BASE_URL}logo_vit.svg`;

const INGRESS =
  "En samlad analys av hälso- och sjukvården i Halland, byggd av fristående kapitel. " +
  "Varje kapitel kan läsas för sig och redovisar sina källor indikator för indikator. " +
  "Innehållet växer när fler källor kopplas in, både öppna jämförelser och regionens egna data.";

export default function StartSida(): ReactNode {
  const { modell, fel } = useStartModell();
  const arPost = useManifestVy("ar");
  const tid = useTidslage();
  const kapitel = useMemo(() => modell?.teman.flatMap((tema) => tema.kapitel) ?? null, [modell]);
  const listor = useStatusIndikatorer(kapitel, tid);
  const senast = senasteIKapitlen([...listor.per.values()].map((post) => post.kap));
  // Chatten om hela rapporten (försök, december 2026): bara när en chattserver finns
  const [chattOppen, setChattOppen] = useState(false);
  const [chattKnapp, setChattKnapp] = useState<HTMLButtonElement | null>(null);
  const chattId = useId();
  const visaChatt = CHATT_URL !== null && modell !== null;

  return (
    <div className={s.startsida} data-startsida="">
      <header className={s.brandlist} data-start-brandlist="">
        <div className={s.brandinnehall}>
          <img src={LOGO} alt="Region Halland" className={s.logo} />
          <span className={s.produkt}>HoS-rapport</span>
          {visaChatt && (
            <button
              type="button"
              ref={setChattKnapp}
              className={s.chattknapp}
              aria-label="Fråga om rapporten"
              aria-expanded={chattOppen}
              aria-controls={chattOppen ? chattId : undefined}
              onClick={() => setChattOppen((oppen) => !oppen)}
              data-chattknapp=""
            >
              <span aria-hidden="true">✦</span>Fråga<span className={s.chattknappLang}> om rapporten</span>
            </button>
          )}
        </div>
      </header>
      {visaChatt && (
        <RapportChatt modell={modell} oppen={chattOppen} onStang={() => setChattOppen(false)} ankare={chattKnapp} id={chattId} />
      )}

      <main id="innehall" tabIndex={-1} className={`${s.bredd} ${s.huvud}`}>
        <div>
          <p className={s.kicker}>Region Halland · Analys</p>
          <h1 className={s.titel}>Hälso- och sjukvården i Halland</h1>
          <p className={s.ingress}>{INGRESS}</p>
          <div className={s.uppdatering}>
            <Uppdatering storlek="stor" falt={uppdateringsFalt(arPost, true, undefined, senast)} />
          </div>
        </div>

        {fel ? (
          <p role="alert" className={s.laddar}>Kunde inte ladda rapportens kapitel: {fel}</p>
        ) : !modell ? (
          <p role="status" className={s.laddar}>Laddar …</p>
        ) : (
          <Innehall modell={modell} tid={tid} listor={listor} />
        )}
      </main>

      <Sidfot />
    </div>
  );
}

function Innehall({ modell, tid, listor }: { modell: StartModell; tid: Tidslage; listor: Kapitellistor }) {
  const id = useId();
  const kapitel = modell.teman.flatMap((tema) => tema.kapitel);
  const alla = kapitel.every((post) => listor.per.has(post.id));
  // Senaste månad räknas ur listorna, och först när alla kapitel är hämtade
  const senaste = tid === "senaste" && alla;
  const hamtar = tid === "senaste" && !alla && !listor.fel;
  const raknad = new Map(kapitel.map((post) => [post.id, senaste ? raknaLista(listor.per.get(post.id)?.lista ?? []) : post.status]));
  // Listan bakom siffrorna hör till tidsläget som siffrorna visar
  const listaFor = (kapitelId: string) => (tid === "ar" || alla ? listor.per.get(kapitelId)?.lista : undefined);
  // Läget just nu får sin lista först när alla kapitel är hämtade (annars vore den ofullständig)
  const allaListor = alla ? kapitel.flatMap((post) => listaFor(post.id) ?? []) : undefined;
  const medStatus = kapitel.filter((post) => antalMedStatus(raknad.get(post.id) ?? post.status) > 0).length;
  return (
    <div aria-busy={hamtar} data-start-tid={senaste ? "senaste" : "ar"} className={hamtar ? s.hamtar : undefined}>
      <section className={s.lage} aria-labelledby={`${id}-lage`} data-start-lage="">
        <h2 id={`${id}-lage`} className={s.blockrubrik}>Läget just nu</h2>
        <div className={s.tidsval}>
          <Tidsval aktiv={tid} hint={TIDSHINT[tid]} hamtar={hamtar} fel={tid === "senaste" && listor.fel}
            onByt={(ny) => navigera({ sida: "start", tid: ny }, { rulla: false, fokus: false })} />
        </div>
        <div className={s.lagematare}>
          <Statusruta status={summeraStatus([...raknad.values()])} indikatorer={allaListor} storlek="lage"
            omfang={`i ${medStatus} kapitel`} />
        </div>
        {modell.tillagg > 0 && (
          <p className={s.lagetext} data-start-tillagg="">
            Läget räknar SKR-rapportens egna indikatorer och de interna kapitlens. I kapitlen finns dessutom {modell.tillagg} öppna mått, som inte räknas här.
          </p>
        )}
        <p className={s.lagelank}>
          <Lank till={{ sida: "sammanfattning", vy: STANDARDVY }} className={s.lank} data-start-sammanfattning="">
            Läs sammanfattningen
          </Lank>
        </p>
      </section>

      {modell.teman.map((tema) => (
        <section key={tema.id} className={s.tema} aria-labelledby={`${id}-${tema.id}`} data-tema={tema.id}>
          <h2 id={`${id}-${tema.id}`} className={s.temanamn}>{tema.namn}</h2>
          <p className={s.temamening}>{tema.mening}</p>
          <ol className={s.kapitellista}>
            {tema.kapitel.map((post) => (
              <Kapitelrad key={post.id} kapitel={{ ...post, status: raknad.get(post.id) ?? post.status }} indikatorer={listaFor(post.id)} />
            ))}
          </ol>
        </section>
      ))}
    </div>
  );
}

// Sidfoten (stilguiden 4.1): Om rapporten · Begrepp · Så läser du rapporten · Publicerad {datum}
function Sidfot() {
  const skiljare = <span className={s.skiljare} aria-hidden="true"> · </span>;
  return (
    <footer className={`${s.bredd} ${s.sidfot}`} data-start-sidfot="">
      <p className={s.sidfotrad}>
        <Lank till={{ sida: "om" }} className={s.lank} data-start-om="">Om rapporten</Lank>
        {skiljare}
        <Lank till={{ sida: "begrepp" }} className={s.lank} data-start-begrepp="">Begrepp</Lank>
        {skiljare}
        <Lank till={{ sida: "las" }} className={s.lank} data-start-las="">Så läser du rapporten</Lank>
        {skiljare}
        <span className={s.publicerad}>Publicerad {datum(__BUILD_DATE__)}</span>
      </p>
    </footer>
  );
}
