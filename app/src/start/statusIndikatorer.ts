// start/statusIndikatorer.ts: vilka indikatorer som ligger bakom statusrutans
// siffror (startsidan och sammanfattningen). Tillägg 2026-10-08.
//
// Startsidan har bara manifestets räkning. Listorna som visas när man pekar på
// en kategori kräver kapitlen, så de hämtas i bakgrunden när sidan har ritats
// (data/laddning.ts cachar dem, så kapitlet öppnas sedan direkt). Tills de
// finns visar rutan siffrorna och skriver "Hämtar indikatorerna …" i listan.

import { useEffect, useState } from "react";
import type { KapitelModell, KpiModell, Status, VyId } from "../data/modell";
import type { Tidslage } from "../nav/route";
import { oversiktRader } from "../rapport/oversikt";
import { laddaITidslage } from "../rapport/ramData";
import { TOM_RAKNING, type StatusRakning } from "./startModell";

export interface StatusIndikator {
  kpiId: string;
  /** Indikatorns nummer i kapitlet, "2.3". */
  nummer: string;
  namn: string;
  status: Status;
  kapitelId: string;
  kapitelNamn: string;
  vy: VyId;
  /** Avsnittet i kapitlet, när kapitlet har avsnitt. */
  avsnitt?: string;
  /** Indikatorn och kapitlet, för hovringskortet (RadKort). */
  kpi?: KpiModell;
  kap: KapitelModell;
}

/**
 * Kapitlets indikatorer med status, i kapitlets ordning. De tillagda öppna
 * måtten är inte med, precis som i manifestets räkning: listan bakom en siffra
 * ska ha lika många rader som siffran säger.
 */
export function statusIndikatorer(kap: KapitelModell, vy: VyId): StatusIndikator[] {
  const kpier = new Map(kap.kpier.map((kpi) => [kpi.id, kpi]));
  return oversiktRader(kap)
    .filter((r): r is typeof r & { status: Status } => r.status !== null && !kpier.get(r.kpiId)?.tillagg)
    .map((r) => ({
      kpiId: r.kpiId, nummer: r.nummer, namn: r.namn, status: r.status, kapitelId: kap.id, kapitelNamn: kap.namn, vy,
      avsnitt: r.grupp?.namn, kpi: kpier.get(r.kpiId), kap,
    }));
}

/** Statusräkningen ur listan. I läget Senaste månad finns ingen räkning i manifestet. */
export function raknaLista(lista: readonly StatusIndikator[]): StatusRakning {
  const antal = { ...TOM_RAKNING };
  for (const rad of lista) antal[rad.status]++;
  return antal;
}

export interface Kapitellista { lista: StatusIndikator[]; kap: KapitelModell }
export interface Kapitellistor {
  /** Per kapitel-id. Tom karta tills kapitlen finns. */
  per: ReadonlyMap<string, Kapitellista>;
  /** Minst ett kapitel gick inte att hämta. */
  fel: boolean;
}

const INGA: Kapitellistor = { per: new Map(), fel: false };

/** Listorna per kapitel i rapportens tidsläge, hämtade i bakgrunden. */
export function useStatusIndikatorer(kapitel: readonly { id: string; vy: VyId }[] | null, tid: Tidslage = "ar"): Kapitellistor {
  const nyckel = `${tid};${kapitel?.map((k) => `${k.vy}-${k.id}`).join(",") ?? ""}`;
  const [svar, setSvar] = useState<{ nyckel: string; listor: Kapitellistor }>({ nyckel, listor: INGA });
  useEffect(() => {
    if (!kapitel?.length) return;
    let avbruten = false;
    const lagg = (andra: (nu: Kapitellistor) => Kapitellistor) => {
      if (!avbruten) setSvar((nu) => ({ nyckel, listor: andra(nu.nyckel === nyckel ? nu.listor : INGA) }));
    };
    // Året hämtas efter att sidan ritats, så att det inte konkurrerar med första
    // bilden. Senaste månad har läsaren bett om, och siffrorna väntar på den.
    const start = setTimeout(() => {
      for (const k of kapitel) {
        laddaITidslage(k.vy, k.id, tid).then(
          (kap) => lagg((nu) => ({ ...nu, per: new Map(nu.per).set(k.id, { lista: statusIndikatorer(kap, k.vy), kap }) })),
          // Utan listan visar rutan bara siffrorna
          () => lagg((nu) => ({ ...nu, fel: true })),
        );
      }
    }, tid === "senaste" ? 0 : 300);
    return () => { avbruten = true; clearTimeout(start); };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [nyckel]);
  return svar.nyckel === nyckel ? svar.listor : INGA;
}
