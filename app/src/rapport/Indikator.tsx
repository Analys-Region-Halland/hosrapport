// rapport/Indikator.tsx: en indikator (stilguiden 4.4). Ägare: WP9.
//
// Ordning, och inget annat:
//   1 rubrikrad     nummer (farg.fokus) + namn (h3, typ.roll.indikator) +
//                   statusmarkör efter namnet; ingen markör för beskrivande mått
//   2 analys        Prosa med begrepp i ramen AI-analys (Textram, länk till Om statistiken)
//   3 figur         figur/Figur med h4, visningar, nivåer (brödsmula, nedborrning),
//                   period- och källval och dagflik, monteras när den närmar sig skärmen
//   4 fördjupning   stängd <details> (rapport/IndikatorFordjupning)
//   5 kommentar     bara när en finns, eller i redigeringsläget (rapport/Kommentar)
// Nyckeltalsraden (värde · plats · period) togs bort 2026-10-08: värde och
// plats står i analysens första mening, i figuren och i Läget i korthet.
// Figurens titel är indikatornamnet, så att figuren står på egna ben vid export.
//
// Begreppen länkas första gången i indikatorn: analysen och fördjupningen
// delar samma `redan`.
//
// Prestanda: blocket har content-visibility: auto, och figuren monteras först
// när den är inom en skärmhöjd från fönstret (IntersectionObserver). Platsen
// hålls med en uppskattad höjd så att sidan inte hoppar. Före utskrift
// monteras alla figurer.

import { useEffect, useId, useMemo, useRef, useState, type ReactNode } from "react";
import Prosa from "../begrepp/Prosa";
import { kpiTillSpec, visningar } from "../charts/kpiTillSpec";
import type { SpecKontext, VisningId } from "../charts/spec";
import { vyFor, type KapitelModell, type KpiModell, type VyId } from "../data/modell";
import { tema } from "../design/tema";
import Figur from "../figur/Figur";
import Kallval from "../figur/Kallval";
import Periodval from "../figur/Periodval";
import { anmalFigurlage, figurlage, useFigurAdress, type Figurlage } from "../nav/figurlage";
import { arVy, KAPITELBLOCK } from "../nav/route";
import { sattAktivtBlock } from "../nav/scroll";
import { skrivFigurlage, type RouteTillstand } from "../nav/useRoute";
import StatusMarkor from "../ui/StatusMarkor";
import IndikatorFordjupning from "./IndikatorFordjupning";
import Gransval from "./Gransval";
import Kommentar from "./Kommentar";
import Uppsattning from "./Uppsattning";
import Textram from "./Textram";
import { figurReserv, indikatorUppskattning } from "./hojder";
import { kalljamforelse } from "./kallrader";
import { brodsmula, bytFokus, giltigtLage, lageTillAdress, onskatLage, type NivaLage } from "./nedborrning";
import { periodhint, periodvalFor } from "./perioder";
import { senastePeriod } from "./rapportText";
import { usePeriod } from "./usePeriod";
import t from "./delat.module.css";
import s from "./Indikator.module.css";

export interface IndikatorProps {
  kpi: KpiModell;
  kapitel: KapitelModell;
  /** "2.3", ur byggDisposition. */
  nummer: string;
  vy: VyId;
  /** Redigeringsläget (route.red): kommentarer kan läggas till och ändras. */
  redigera?: boolean;
  /** Montera figuren först nära skärmen. Förval: sant (falskt i stilguiden och tester). */
  latFigur?: boolean;
}

export const PROVENIENS = "AI-analys, genererad ur rapportens data.";

/** Perioden i adressen när den pekar på indikatorn, annars ingen (förvalet). */
const adressensPeriod = (adress: RouteTillstand | null, kpiId: string): VyId | undefined =>
  (adress?.route.sida === "kapitel" && adress.route.i === kpiId ? adress.route.p : undefined);

export default function Indikator({ kpi: indikator, kapitel, nummer, vy, redigera = false, latFigur = true }: IndikatorProps): ReactNode {
  const rubrikId = useId();
  const [redan] = useState(() => new Set<string>());
  // Perioden (år, kvartal eller månad): läsaren väljer i figuren, och värdet,
  // statusen, analysen, figuren och fördjupningen följer med. Bakåt, framåt och
  // vanliga länkar till indikatorn följer adressens period.
  const adress = useFigurAdress();
  const period = usePeriod(indikator, kapitel, vy, adressensPeriod(adress, indikator.id));
  const [adressNr, setAdressNr] = useState(adress?.nr);
  if (adress && adress.nr !== adressNr) {
    setAdressNr(adress.nr);
    const mal = adress.route;
    if (adress.kalla === "historik" && mal.sida === "kapitel" && mal.i === indikator.id) period.byt(mal.p);
  }
  const perioder = useMemo(() => periodvalFor(indikator, vy), [indikator, vy]);
  // Förvalet är måttets period i kapitlet: året, eller den senaste i läget Senaste månad
  const forvaldPeriod = vyFor(indikator, vy);
  const adressPeriod = period.vald === forvaldPeriod ? undefined : period.vald;
  const bytPeriod = (ny: string) => {
    if (!arVy(ny)) return;
    period.byt(ny);
    if (!adress) return;
    const lage = { ...figurlage(indikator.id) };
    if (ny === forvaldPeriod) delete lage.p; else lage.p = ny;
    skrivFigurlage(kapitel.id, indikator.id, lage);
  };

  // Varianter (gränsen 30, 60 eller 90 dagar, eller källan): den valda styr status, analys,
  // figur och fördjupning. Blocket behåller indikatorns id, så att adress,
  // läsposition och kommentarer gäller indikatorn oavsett gräns. Källan läsaren
  // har valt gäller i alla perioder som har den, annars periodens förval.
  const { varianter } = period.kpi;
  const [onskadGrans, setGransId] = useState<string>();
  const gransId = varianter?.val.some((val) => val.id === onskadGrans) ? onskadGrans as string : varianter?.standard ?? "";
  const kpi = useMemo(() => {
    const val = varianter?.val.find((x) => x.id === gransId);
    return val?.kpi ? { ...val.kpi, id: indikator.id } : period.kpi;
  }, [period.kpi, varianter, indikator.id, gransId]);
  // Olika källor till samma indikator: väljaren står i figuren (figur/Kallval)
  const kallor = useMemo(() => {
    if (period.kpi.varianter?.typ !== "kalla") return undefined;
    const jamforelse = kalljamforelse(period.kpi, period.vy);
    // Med periodväljaren står det redan på raden ovanför hur långt källan sträcker sig
    return perioder.length < 2 ? jamforelse : {
      ...jamforelse,
      rader: jamforelse.rader.map((rad) => (rad.beskrivning?.startsWith("Till och med") ? { ...rad, beskrivning: undefined } : rad)),
    };
  }, [period.kpi, period.vy, perioder]);
  const forvaldKalla = indikator.varianter?.typ === "kalla"
    ? indikator.varianter.val.find((val) => val.id === indikator.varianter?.standard)?.etikett : undefined;
  const fokusenhet = kapitel.enheter.find((e) => e.id === indikator.fokus);
  const fokusnamn = fokusenhet?.kortnamn ?? fokusenhet?.namn ?? "";
  const analys = kpi.analystext.trim();
  const om = { sida: "kapitel" as const, id: kapitel.id, vy, i: KAPITELBLOCK.om, ...(redigera ? { red: true } : {}) };
  // Uppskattad höjd för content-visibility innan blocket ritats första gången
  const [hojd] = useState(() => indikatorUppskattning(typeof innerWidth === "number" ? innerWidth : tema.matt.figur));

  return (
    <section
      className={s.indikator}
      style={{ containIntrinsicSize: `auto ${hojd}px` }}
      data-block={kpi.id}
      data-indikator=""
      aria-labelledby={rubrikId}
    >
      <div className={s.rubrikrad}>
        <h3 id={rubrikId} className={s.rubrik}>
          <span className={t.nr}>{nummer}</span>
          {kpi.namn}
        </h3>
        {kpi.status && (
          <span className={s.status}>
            <span className="visuellt-dold">Status: </span>
            <StatusMarkor status={kpi.status} />
          </span>
        )}
      </div>

      {varianter && !kallor && (
        <Gransval varianter={varianter} aktiv={gransId} onByt={setGransId} />
      )}

      {analys && (
        <div className={s.analys}>
          <Textram ikon="ai" etikett="AI-analys" lank={{ till: om, text: "Så skapas texten" }} data={{ "data-proveniens": "" }}>
            <Prosa text={analys} redan={redan} className={t.brod} />
          </Textram>
        </div>
      )}

      <div className={s.figur}>
        <LatMontering lat={latFigur}>
          <IndikatorFigur
            kpi={kpi}
            kapitel={period.kapitel}
            vy={period.vy}
            adressPeriod={adressPeriod}
            periodval={perioder.length > 1 && (
              <Periodval val={perioder} aktiv={period.vald} onByt={bytPeriod} hint={periodhint(perioder, period.vy, senastePeriod(kpi))} hamtar={period.hamtar} fel={period.fel} />
            )}
            kallval={kallor && (
              <Kallval {...kallor} aktiv={gransId} onByt={setGransId} fokusnamn={fokusnamn} om={varianter?.om} forval={forvaldKalla} />
            )}
          />
        </LatMontering>
      </div>

      {kpi.uppsattning && (
        <div className={s.uppsattning}>
          <Uppsattning data={kpi.uppsattning} />
        </div>
      )}

      <div className={s.fordjupning}>
        <IndikatorFordjupning kpi={kpi} kapitel={kapitel} vy={period.vy} redan={redan} />
      </div>

      <div className={s.kommentar}>
        <Kommentar vy={vy} targetId={kpi.id} redigera={redigera} />
      </div>
    </section>
  );
}

// ════════════════════════════════════════════════════════════
//  Figuren: visning, fästa serier och dagfliken
// ════════════════════════════════════════════════════════════

// Nivåer (WP10, stilguiden 6.7): figurens läge är fokusenheten och visningen
// (rapport/nedborrning.ts). Nivåflikarna kommer ur WP1:s visningar för fokus
// ("Region Halland", "Per sjukhus"; med fokus på ett sjukhus "Halmstad", "Per
// avdelning"). Klick på en panels namn eller en rad i enheternas rangordning
// borrar ned, brödsmulan går upp. Läget står i adressen som v och e: det läses
// när figuren monteras och när läsaren går bakåt eller framåt till indikatorn,
// och skrivs med replaceState när läsaren byter flik eller nivå. Registret i
// nav/figurlage.ts ger "Kopiera länk" och läspositionen samma läge. Läget som
// läsaren vill ha (`onskat`) sparas som det är och prövas mot måttet som visas,
// så att visning, nivå och fästa regioner följer med när perioden byts och
// figuren väntar på månadens fil.

export interface IndikatorFigurProps {
  kpi: KpiModell;
  kapitel: KapitelModell;
  vy: VyId;
  /** Läget utan adress (stilguiden): fokus och visning att börja i. Förval: regionen, första visningen. */
  start?: NivaLage;
  /** Perioden som ska stå i adressen; undefined i förvalet. */
  adressPeriod?: VyId;
  /** Periodväljaren, när måttet finns i flera perioder. */
  periodval?: ReactNode;
  /** Källväljaren, när indikatorn finns i flera källor. */
  kallval?: ReactNode;
}

/** Figurens läge med perioden, som Indikator äger. */
const medPeriod = (lage: Figurlage, period: VyId | undefined): Figurlage => (period ? { ...lage, "p": period } : lage);

/** Indikatorns figur med visningar, nivåer och dagflik. Exporteras för stilguiden (WP10). */
export function IndikatorFigur({ kpi, kapitel, vy, start, adressPeriod, periodval, kallval }: IndikatorFigurProps) {
  const adress = useFigurAdress();
  const [onskat, setOnskat] = useState<NivaLage>(() =>
    (adress || !start ? onskatLage(adress?.route ?? null, kpi, kapitel) : start));
  // Bakåt, framåt och vanliga länkar till indikatorn: följ adressens läge
  const [adressNr, setAdressNr] = useState(adress?.nr);
  if (adress && adress.nr !== adressNr) {
    setAdressNr(adress.nr);
    const r = adress.route;
    if (adress.kalla === "historik" && r.sida === "kapitel" && r.i === kpi.id) setOnskat(onskatLage(r, kpi, kapitel));
  }
  const lage = useMemo(() => giltigtLage(kpi, kapitel, vy, onskat), [kpi, kapitel, vy, onskat]);

  const [fasta, setFasta] = useState<string[]>([]);
  const [dagar, setDagar] = useState(false);
  // Värdeaxeln från noll (interna kapitel): läsarens val, gäller alla flikar och gränser
  const [nollSkala, setNollSkala] = useState(false);
  const harDagar = (kpi.serier[lage.fokus]?.dagar?.length ?? 0) > 0;
  const pa = harDagar && dagar;

  // Flikarna hör till nivån, inte till dagfliken: samma flikar med och utan dagar
  const vis = useMemo(() => visningar(kpi, kapitel, { vy, fokus: lage.fokus }), [kpi, kapitel, vy, lage.fokus]);
  const brodsmulan = useMemo(() => brodsmula(kpi, kapitel, lage.fokus), [kpi, kapitel, lage.fokus]);
  // Specen byggs om bara när nivå, visning, dag eller fästa serier ändras; hovring
  // ändrar ingenting här, så de statiska lagren i diagrammet står still.
  const fokus = lage.fokus === kpi.fokus ? undefined : lage.fokus;
  const ctx: SpecKontext = useMemo(() => ({ vy, fokus, fasta, dagar: pa, ...(nollSkala ? { nollSkala } : {}) }), [vy, fokus, fasta, pa, nollSkala]);
  const spec = useMemo(() => kpiTillSpec(kpi, kapitel, ctx, lage.visning), [kpi, kapitel, ctx, lage.visning]);

  // Läget i registret (för "Kopiera länk" och läspositionen), bara i rapportens ram
  const iRam = adress !== null;
  const adressLage = useMemo(() => medPeriod(lageTillAdress(kpi, kapitel, vy, lage), adressPeriod), [kpi, kapitel, vy, lage, adressPeriod]);
  useEffect(() => {
    if (!iRam) return;
    anmalFigurlage(kpi.id, adressLage);
    return () => anmalFigurlage(kpi.id, null);
  }, [iRam, kpi.id, adressLage]);

  /** Nytt läge från läsaren: tillstånd, register och adress (replaceState, ingen rullning). */
  const byt = (ny: NivaLage) => {
    setOnskat(ny);
    if (iRam) skrivFigurlage(kapitel.id, kpi.id, medPeriod(lageTillAdress(kpi, kapitel, vy, ny), adressPeriod));
  };
  const bytVisning = (v: VisningId) => byt({ fokus: lage.fokus, visning: v });
  const bytNiva = (enhetId: string) => {
    byt(bytFokus(kpi, kapitel, vy, lage, enhetId));
    setFasta([]);
    // Läsaren arbetar i den här figuren: den är blocket läsaren står vid
    if (iRam) sattAktivtBlock(kpi.id);
  };
  // "Per dag" är en egen flik: den visar dagsserien över tid, inte den visning som var vald
  const dagFlik = harDagar
    ? { pa, onByt: (p: boolean) => { setDagar(p); if (p) bytVisning("tid"); } }
    : undefined;

  return (
    <Figur
      spec={spec}
      rubrikniva={4}
      indikatornamn={kapitel.namn}
      visningar={vis}
      visning={lage.visning}
      onVisning={bytVisning}
      brodsmula={brodsmulan}
      onFokus={bytNiva}
      fasta={fasta}
      onFasta={setFasta}
      dagFlik={dagFlik}
      periodval={periodval}
      kallval={kallval}
      {...(kapitel.malIStalletForReferens ? { skala: { noll: nollSkala, onByt: setNollSkala } } : {})}
    />
  );
}

// ════════════════════════════════════════════════════════════
//  Lat montering
// ════════════════════════════════════════════════════════════

function LatMontering({ lat, children }: { lat: boolean; children: ReactNode }) {
  const ref = useRef<HTMLDivElement>(null);
  const [synlig, setSynlig] = useState(() => !lat || typeof IntersectionObserver === "undefined");
  const [reserv] = useState(() => figurReserv(typeof innerWidth === "number" ? innerWidth : tema.matt.figur));

  useEffect(() => {
    if (synlig) return;
    const el = ref.current;
    if (!el) return;
    const visa = () => setSynlig(true);
    const obs = new IntersectionObserver((poster) => {
      if (poster.some((p) => p.isIntersecting)) visa();
    }, { rootMargin: "100% 0px" });
    obs.observe(el);
    addEventListener("beforeprint", visa);
    return () => {
      obs.disconnect();
      removeEventListener("beforeprint", visa);
    };
  }, [synlig]);

  if (synlig) return <>{children}</>;
  return <div ref={ref} className={s.vantar} style={{ minBlockSize: reserv }} data-figur-vantar="" aria-hidden="true" />;
}
