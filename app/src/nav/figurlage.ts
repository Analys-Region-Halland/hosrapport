// nav/figurlage.ts: figurernas läge i adressen (docs/arkitektur.md 4.6, WP10).
// Ägare: WP10.
//
// En figur kan visa en annan period (p), en annan visning (v) eller en annan
// fokusenhet (e) än sitt förval. Läget hör till blocket (indikatorn) och står i
// adressen bredvid läspositionen i.
// Exempel: #/kapitel/akutflode?vy=manad&i=vantetid&v=enheter&e=halmstad
// och #/kapitel/skr-tillganglighet?vy=ar&i=kolada-n79179&p=manad
//
//   - Registret: varje figur anmäler sitt läge under sitt block (anmalFigurlage)
//     och tar bort det när den försvinner. "Kopiera länk" (lankTillBlock) och
//     läspositionen (nav/useRoute.ts) tar med läget för blocket de skriver.
//   - FigurAdressKontext: ramen (rapport/Ram.tsx) ger figurerna routerns
//     tillstånd, så att de kan läsa sitt läge när sidan öppnas och följa bakåt
//     och framåt. Utanför ramen (stilguiden, tester utan DOM) finns ingen adress.

import { createContext, useContext } from "react";
import type { VisningId } from "../charts/spec";
import type { VyId } from "../data/modell";
import type { Route } from "./route";
import type { RouteTillstand } from "./useRoute";

/**
 * En figurs läge i adressen. Förval utelämnas: ingen p för måttets längsta
 * period, ingen v för första visningen, ingen e för regionen.
 */
export interface Figurlage {
  p?: VyId;
  v?: VisningId;
  e?: string;
}

/** Läget utan tomma fält, så att det går att sprida in i en adress. Läser bara p, v och e. */
export function rentLage(lage: Figurlage): Figurlage {
  const ut: Figurlage = {};
  if (lage.p) ut.p = lage.p;
  if (lage.v) ut.v = lage.v;
  if (lage.e) ut.e = lage.e;
  return ut;
}

const register = new Map<string, Figurlage>();

/** Anmäler blockets figurläge. null tar bort det (figuren försvann). */
export function anmalFigurlage(blockId: string, lage: Figurlage | null): void {
  if (lage) register.set(blockId, rentLage(lage));
  else register.delete(blockId);
}

/** Blockets anmälda figurläge, undefined om ingen figur har anmält sig. */
export function figurlage(blockId: string | undefined): Figurlage | undefined {
  return blockId ? register.get(blockId) : undefined;
}

/**
 * Adressen till blocket läsaren står vid, med figurens läge (för "Kopiera
 * länk"). Har figuren inte anmält sig och blocket är adressens eget gäller
 * adressens p, v och e. Andra sidor än kapitel lämnas som de är.
 */
export function lankTillBlock(route: Route, blockId: string): Route {
  if (route.sida !== "kapitel") return route;
  const till: Route = { sida: "kapitel", id: route.id, vy: route.vy };
  if (route.tid) till.tid = route.tid;
  if (blockId) {
    till.i = blockId;
    Object.assign(till, rentLage(figurlage(blockId) ?? (blockId === route.i ? route : {})));
  }
  if (route.red) till.red = true;
  return till;
}

/** Routerns tillstånd för figurerna i rapporten; null utanför ramen. */
export const FigurAdressKontext = createContext<RouteTillstand | null>(null);

/** Adressen figuren står i, eller null när den inte står i rapportens ram. */
export function useFigurAdress(): RouteTillstand | null {
  return useContext(FigurAdressKontext);
}
