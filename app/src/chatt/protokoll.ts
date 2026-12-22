// chatt/protokoll.ts: det webbläsaren och chattservern (app/server/chatt.ts)
// skickar till varandra. Försök (december 2026).
//
// Webbläsaren skickar en fråga som JSON (ChattFraga). Servern svarar med
// radavgränsad JSON: en ChattHandelse per rad, så att svaret kan visas medan
// det skrivs. Sista raden är alltid "klar" eller "fel".

export interface ChattMeddelande {
  roll: "user" | "assistant";
  text: string;
}

/**
 * Vad läsaren frågar om: ett kapitel (chatt/kontext.ts) eller hela rapporten
 * från startsidan (chatt/rapportkontext.ts). Styr Claudes instruktion.
 */
export type ChattOmfang = "kapitel" | "rapport";

export interface ChattFraga {
  /** Kapitlets eller rapportens data som text. */
  kontext: string;
  omfang: ChattOmfang;
  /** Samtalet hittills. Första och sista meddelandet är läsarens. */
  meddelanden: ChattMeddelande[];
}

export type ChattHandelse =
  | { typ: "text"; text: string }
  | { typ: "klar"; avkortat: boolean }
  | { typ: "fel"; meddelande: string };

/** Gränser som servern håller och webbläsaren följer. */
export const GRANS = {
  /** Tecken i kapitlets kontext. */
  kontext: 400_000,
  /** Meddelanden i ett samtal (frågor och svar). */
  meddelanden: 24,
  /** Tecken i en fråga från läsaren. */
  fraga: 2_000,
  /** Tecken i ett tidigare svar som skickas tillbaka. */
  svar: 20_000,
} as const;
