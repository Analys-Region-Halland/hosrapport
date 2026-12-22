// rapport/tidslage.ts: hela rapportens tidsläge, året eller senaste månaden
// (2026-12-17). Rena funktioner.
//
// Läsaren byter på startsidan, i sammanfattningen eller överst i kapitlet
// (rapport/Tidsval.tsx), och valet följer med i adressen (tid=senaste).
//
// I läget Senaste månad är kapitlet samma kapitel med samma mått i samma
// ordning, men varje mått visar sin senaste månad, eller sitt senaste kvartal
// när det inte finns per månad. Mått som bara finns per år står kvar med året,
// så inget kapitel töms. Allt som läser kapitelmodellen följer med: Läget i
// korthet, statusräkningen, Det viktigaste, figurerna, chatten och exporten.
// Figurens egen periodväljare (figur/Periodval) ligger ovanpå, för ett mått.

import { periodLopande } from "../charts/text";
import { vyFor, type Huvudpunkt, type KapitelModell, type KpiModell, type Upplosning, type VyId } from "../data/modell";
import { huvudpunkter, nastaPeriod, subjekt } from "../data/normalisera";
import { VYER, type Tidslage } from "../nav/route";
import { radUtveckling } from "./radUtveckling";
import { senastePeriod } from "./rapportText";
import { somIndikatorn } from "./usePeriod";

/** Dagen efter periodens slut, så att perioder av olika längd går att jämföra. */
const slut = (iso: string | undefined, vy: VyId) => (iso ? nastaPeriod(iso, vy) : "");

/**
 * Perioden måttet visar i läget Senaste månad: den som sträcker sig längst, vid
 * lika den kortare. undefined när året är det enda eller det färskaste.
 */
export function senastePost(kpi: KpiModell, vy: VyId): Upplosning | undefined {
  const egen = slut(senastePeriod(kpi), vyFor(kpi, vy));
  return (kpi.upplosningar ?? [])
    .filter((post) => slut(post.till, post.vy) >= egen)
    .sort((ena, andra) => slut(andra.till, andra.vy).localeCompare(slut(ena.till, ena.vy))
      || VYER.indexOf(ena.vy) - VYER.indexOf(andra.vy))[0];
}

/** Måttet i den senaste perioden, med årets värde som valbar period i figuren. */
function iSenaste(kpi: KpiModell, matt: KpiModell, post: Upplosning, vy: VyId): KpiModell {
  const ut: KpiModell = somIndikatorn(matt, kpi);
  ut.vy = post.vy;
  ut.upplosningar = [
    { vy: vyFor(kpi, vy), id: kpi.id, till: senastePeriod(kpi) ?? "" },
    ...(kpi.upplosningar ?? []).filter((annan) => annan !== post),
  ];
  // Vilka mått läget räknar är samma i båda lägena
  if (kpi.tillagg) ut.tillagg = true;
  else delete ut.tillagg;
  return ut;
}

/** En eller två platser upp eller ned är vardag bland tjugo regioner och lyfts inte. */
const MINSTA_RORELSE = 3;

/**
 * Månadernas rörelser till Det viktigaste, störst först: platsen nu mot samma
 * månad året före, eftersom väntetider och beläggning följer årstiden. Bara
 * rapportens egna indikatorer, som statusrutorna räknar. Bland de tillagda
 * finns små grupper och register där platsen hoppar utan att vården har
 * ändrats, och av samma skäl är kvartalen inte med.
 */
export function manadsrorelser(kap: KapitelModell): Huvudpunkt[] {
  const nbsp = String.fromCharCode(0x00a0);
  const poster = kap.kpier.filter((kpi) => kpi.vy === "manad" && !kpi.tillagg).flatMap((kpi) => {
    const { plats: nu, foregPlats: fore } = radUtveckling(kpi, kap);
    const aretFore = nu && `${Number(nu.period.slice(0, 4)) - 1}${nu.period.slice(4)}`;
    return nu && fore && fore.period === aretFore && Math.abs(nu.plats - fore.plats) >= MINSTA_RORELSE ? [{ kpi, nu, fore }] : [];
  });
  return poster
    .sort((ena, andra) => Math.abs(andra.nu.plats - andra.fore.plats) - Math.abs(ena.nu.plats - ena.fore.plats))
    .map(({ kpi, nu, fore }) => ({
      text: `${subjekt(kpi.namn)} har gått från plats${nbsp}${fore.plats} till plats${nbsp}${nu.plats} sedan ${periodLopande(fore.period, "manad")}.`,
      kpi_id: kpi.id,
      ton: nu.plats < fore.plats ? "positiv" : "negativ",
    }));
}

/** Så många punkter ska månaderna och textbanken ge för att reglerna inte ska behövas. */
const MINST_PUNKTER = 3;

/**
 * Det viktigaste i läget Senaste månad: högst tre av månadernas rörelser, sedan
 * textbankens punkter om mått som fortfarande visar året. De skrivna punkterna
 * om mått som har bytt till en månad är borta, eftersom de beskriver årets
 * värde. Räcker det inte fyller reglerna på.
 */
function senastePunkter(kap: KapitelModell, medMatt: KapitelModell, vy: VyId): Huvudpunkt[] {
  const rorelser = manadsrorelser(medMatt).slice(0, 3);
  const upptagna = new Set(rorelser.map((punkt) => punkt.kpi_id));
  const kvarPaAret = new Set(medMatt.kpier.filter((kpi, i) => kpi === kap.kpier[i]).map((kpi) => kpi.id));
  const skrivna = kap.huvudpunkter.filter(({ skriven, kpi_id }) => skriven && kpi_id && kvarPaAret.has(kpi_id) && !upptagna.has(kpi_id));
  const valda = [...rorelser, ...skrivna].slice(0, 6);
  return valda.length >= MINST_PUNKTER ? valda : huvudpunkter(medMatt.kpier, vy, valda);
}

/** Den senaste perioden bland måtten med egen period, i klartext: "oktober 2026". */
function senasteAv(kpier: readonly KpiModell[], vy: VyId): KapitelModell["period"] {
  const poster = kpier.filter((kpi) => kpi.vy).map((kpi) => ({ iso: senastePeriod(kpi) ?? "", vy: vyFor(kpi, vy) }));
  const sist = poster.sort((ena, andra) => slut(andra.iso, andra.vy).localeCompare(slut(ena.iso, ena.vy)))[0];
  return sist?.iso ? { iso: sist.iso, text: periodLopande(sist.iso, sist.vy) } : undefined;
}

/**
 * Kapitlet i läget Senaste månad. `filer` är samma kapitel per månad och
 * kvartal. Ett mått vars fil saknas står kvar med året.
 */
export function senasteKapitel(kap: KapitelModell, vy: VyId, filer: ReadonlyMap<VyId, KapitelModell>): KapitelModell {
  const enheter = new Map(kap.enheter.map((enhet) => [enhet.id, enhet]));
  const kpier = kap.kpier.map((kpi) => {
    const post = senastePost(kpi, vy);
    const fil = post && filer.get(post.vy);
    const matt = fil?.kpier.find((annat) => annat.id === post?.id);
    if (!post || !fil || !matt) return kpi;
    for (const enhet of fil.enheter) if (!enheter.has(enhet.id)) enheter.set(enhet.id, enhet);
    return iSenaste(kpi, matt, post, vy);
  });
  const period = senasteAv(kpier, vy);
  const medMatt: KapitelModell = { ...kap, kpier, enheter: [...enheter.values()] };
  return {
    ...medMatt,
    huvudpunkter: senastePunkter(kap, medMatt, vy),
    senaste: { antal: kpier.filter((kpi) => kpi.vy).length },
    ...(period ? { period } : {}),
  };
}

/** Den senaste perioden i kapitlen som visar senaste månad, för uppdateringsrutan. undefined i årsläget. */
export const senasteIKapitlen = (kapitel: readonly KapitelModell[]): KapitelModell["period"] =>
  kapitel.filter((kap) => kap.senaste && kap.period).map((kap) => kap.period)
    .sort((ena, andra) => (andra?.iso ?? "").localeCompare(ena?.iso ?? ""))[0];

/** Vyerna som kapitlets mått hämtas ur i läget Senaste månad. */
export const senasteVyer = (kap: KapitelModell, vy: VyId): VyId[] =>
  [...new Set(kap.kpier.map((kpi) => senastePost(kpi, vy)?.vy).filter((annan): annan is VyId => annan !== undefined))];

/** Raden bredvid väljaren på startsidan och i sammanfattningen, där valet gäller alla kapitel. */
export const TIDSHINT: Record<Tidslage, string> = {
  ar: "Byt för att se färskare värden i hela rapporten.",
  senaste: "Mått som finns per månad eller kvartal visar den senaste perioden, övriga visar året. Valet gäller hela rapporten.",
};

/** Raden bredvid väljaren överst i kapitlet. */
export function tidshint(kap: KapitelModell, vy: VyId): string {
  const alla = kap.kpier.length;
  const langst = (text: string | undefined) => (text ? `, som längst till och med ${text}` : "");
  if (kap.senaste) {
    return `${kap.senaste.antal} av ${alla} mått visas per månad eller kvartal${langst(kap.period?.text)}. Övriga finns bara per år.`;
  }
  const poster = kap.kpier.map((kpi) => senastePost(kpi, vy) ?? (kpi.vy ? { vy: kpi.vy, till: senastePeriod(kpi) ?? "" } : undefined))
    .filter((post): post is Upplosning => post !== undefined)
    .sort((ena, andra) => slut(andra.till, andra.vy).localeCompare(slut(ena.till, ena.vy)));
  if (!poster.length) return "";
  return `${poster.length} av ${alla} mått finns per månad eller kvartal${langst(periodLopande(poster[0].till, poster[0].vy))}.`;
}
