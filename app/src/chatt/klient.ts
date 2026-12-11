// chatt/klient.ts: skickar en fråga till chattservern och läser svaret medan
// det skrivs (radavgränsad JSON, chatt/protokoll.ts). Försök (december 2026).

import type { ChattFraga, ChattHandelse } from "./protokoll";

/**
 * Chattserverns adress. I dev-servern /api/chatt (server/chattVite.ts). I
 * bygget bara om VITE_CHATT_URL är satt; annars visas ingen chatt, så att
 * GitHub Pages-utlägget inte får en knapp som inte fungerar.
 */
export const CHATT_URL: string | null =
  (import.meta.env.VITE_CHATT_URL as string | undefined) || (import.meta.env.DEV ? "/api/chatt" : null);

/** Fel som visas för läsaren som det är. */
export class ChattFel extends Error {}

/** En rad i svaret. Null för tomma rader. */
export function tolkaRad(rad: string): ChattHandelse | null {
  if (!rad.trim()) return null;
  try {
    return JSON.parse(rad) as ChattHandelse;
  } catch {
    throw new ChattFel("Chattservern svarade inte som väntat.");
  }
}

/**
 * Ställer frågan. `onText` får svaret bit för bit. Löses när svaret är klart;
 * kastar ChattFel med ett meddelande till läsaren när något går fel.
 */
export async function stallFraga(
  fraga: ChattFraga,
  onText: (text: string) => void,
  signal: AbortSignal,
): Promise<{ avkortat: boolean }> {
  if (!CHATT_URL) throw new ChattFel("Chatten är inte påslagen.");
  let svar: Response;
  try {
    svar = await fetch(CHATT_URL, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(fraga),
      signal,
    });
  } catch (fel) {
    if (signal.aborted) throw fel;
    throw new ChattFel("Chattservern gick inte att nå.");
  }
  if (!svar.body) throw new ChattFel("Chattservern svarade inte.");

  const lasare = svar.body.pipeThrough(new TextDecoderStream()).getReader();
  let buffert = "";
  for (;;) {
    const { done, value } = await lasare.read();
    if (value) buffert += value;
    let radslut = buffert.indexOf("\n");
    while (radslut >= 0) {
      const handelse = tolkaRad(buffert.slice(0, radslut));
      buffert = buffert.slice(radslut + 1);
      radslut = buffert.indexOf("\n");
      if (!handelse) continue;
      if (handelse.typ === "text") onText(handelse.text);
      else if (handelse.typ === "klar") return { avkortat: handelse.avkortat };
      else throw new ChattFel(handelse.meddelande);
    }
    if (done) break;
  }
  throw new ChattFel(svar.ok ? "Svaret bröts innan det var klart." : `Chattservern svarade med fel ${svar.status}.`);
}
