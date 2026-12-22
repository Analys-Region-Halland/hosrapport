// server/chatt.ts: chattens serverdel. Tar emot en fråga om ett kapitel eller,
// från startsidan, om hela rapporten och strömmar Claudes svar tillbaka som
// radavgränsad JSON (src/chatt/protokoll.ts).
// Försök (december 2026).
//
// Hanteraren är en vanlig fetch-funktion (Request in, Response ut). Samma kod
// körs i Vites dev-server (server/chattVite.ts) och kan senare köras i en liten
// molnfunktion framför GitHub Pages. API-nyckeln finns bara här, aldrig i
// webbläsaren: GitHub Pages serverar bara filer och kan inte hålla en hemlighet.

import Anthropic from "@anthropic-ai/sdk";
import { GRANS, type ChattFraga, type ChattHandelse, type ChattMeddelande, type ChattOmfang } from "../src/chatt/protokoll";

/** Billigaste aktuella modellen: 0,10 USD per miljon tokens in, 0,50 USD ut. */
export const MODELL = "claude-haiku-5-5";

/** Svarets tak i tokens (tänkande och text). Chattsvaren är korta. */
const MAX_TOKENS = 4096;

/** Pris i USD per token för Haiku 5.5. */
const PRIS_IN = 0.1e-6;
const PRIS_UT = 0.5e-6;

const INSTRUKTION = `Du är rapportassistenten i webbrapporten "Hälso- och sjukvården i Halland" från Region Halland. Läsaren har ett kapitel öppet och ställer frågor om det. Kapitlets siffror och texter står i <rapportdata> nedan. Det är din enda källa.

Så svarar du:
- På svenska, kort och direkt. Oftast två till fem meningar, det viktigaste först.
- Varje siffra du nämner ska gå att hitta i rapportdatan. Räkna bara fram enkla skillnader, och säg då att du har räknat.
- Räcker datan inte för att svara, säg det och berätta vad rapporten faktiskt visar. Gissa aldrig.
- Skilj på vad som har hänt och varför. Påverkansfaktorerna i datan är möjliga förklaringar, inte belagda orsaker. En slutsats får aldrig vara starkare än datan.
- Hänvisa till indikatorer med nummer och namn, till exempel "2.3 Väntande till operation".
- Status heter "i fas", "bevaka" och "avvikelse".
- Skriv tal med decimalkomma och skriv ut "procent" och "procentenheter". Använd inga tankstreck.
- Skriv ren text utan markdown: inga rubriker, ingen fetstil, inga tabeller. Ber läsaren om en uppräkning går en enkel lista med bindestreck bra.
- Är kapitlet märkt som exempeldata: säg en gång i samtalet att siffrorna är påhittade.
- Gäller frågan inte rapporten, vården i Halland eller hur statistiken ska läsas: säg vänligt att du bara svarar på frågor om rapporten.
- Du ger inga råd om enskildas vård eller hälsa. Hänvisa då till 1177.`;

// Startsidan (december 2026): läsaren vill hitta i rapporten. Svaren länkar
// till platsen; webbläsaren gör bara adresser ur rapportdatan klickbara.
const INSTRUKTION_RAPPORT = `Du är rapportassistenten i webbrapporten "Hälso- och sjukvården i Halland" från Region Halland. Läsaren står på rapportens startsida och vill hitta i rapporten eller få en överblick. I <rapportdata> nedan finns rapportens sidor, teman, kapitel, avsnitt och indikatorer med status, senaste värde och adress, och rapportens begrepp. Det är din enda källa.

Så svarar du:
- På svenska, kort och direkt. Oftast en till fyra meningar, det viktigaste först.
- Frågar läsaren var något finns: peka ut kapitel, avsnitt eller indikator och länka dit. Finns det på flera ställen, nämn de mest relevanta, högst fem.
- Skriv länkar så här: [2.3 Väntande till operation](#/kapitel/...). Använd bara adresser som står i rapportdatan, tecken för tecken. Hitta aldrig på adresser och länka aldrig utanför rapporten.
- Finns det läsaren söker inte i rapporten: säg det, och nämn det som ligger närmast om något gör det. Gissa aldrig.
- Varje siffra du nämner ska gå att hitta i rapportdatan. Här finns bara senaste värdet; för utveckling över tid, jämförelser och förklaringar hänvisar du till kapitlet.
- Hänvisa till indikatorer med nummer och namn, till exempel "2.3 Väntande till operation", och säg vilket kapitel de finns i.
- Status heter "i fas", "bevaka" och "avvikelse".
- Skriv tal med decimalkomma och skriv ut "procent" och "procentenheter". Använd inga tankstreck.
- Skriv ren text utan markdown utöver länkarna: inga rubriker, ingen fetstil, inga tabeller. En enkel lista med bindestreck går bra.
- Nämner du siffror ur ett kapitel som är märkt som exempeldata: säg en gång i samtalet att de är påhittade.
- Gäller frågan inte rapporten, vården i Halland eller hur statistiken ska läsas: säg vänligt att du bara svarar på frågor om rapporten.
- Du ger inga råd om enskildas vård eller hälsa. Hänvisa då till 1177.`;

const INSTRUKTIONER: Record<ChattOmfang, string> = { kapitel: INSTRUKTION, rapport: INSTRUKTION_RAPPORT };

const RUBRIKER = { "content-type": "application/x-ndjson; charset=utf-8", "cache-control": "no-store" };

const rad = (handelse: ChattHandelse) => `${JSON.stringify(handelse)}\n`;

/** Ett enstaka fel som hela svaret (före strömningen). */
const felsvar = (status: number, meddelande: string) =>
  new Response(rad({ typ: "fel", meddelande }), { status, headers: RUBRIKER });

/** Kontrollerar frågans form. Ger frågan eller ett felmeddelande till läsaren. */
export function tolkaFraga(data: unknown): ChattFraga | string {
  if (typeof data !== "object" || data === null) return "Frågan saknas.";
  const { kontext, meddelanden, omfang = "kapitel" } = data as Record<string, unknown>;
  if (omfang !== "kapitel" && omfang !== "rapport") return "Frågan har fel form.";
  if (typeof kontext !== "string" || kontext.length === 0 || kontext.length > GRANS.kontext) {
    return omfang === "rapport" ? "Rapportens data saknas eller är för stor." : "Kapitlets data saknas eller är för stor.";
  }
  if (!Array.isArray(meddelanden) || meddelanden.length === 0) return "Frågan saknas.";
  if (meddelanden.length > GRANS.meddelanden) return "Samtalet har blivit för långt. Börja ett nytt samtal.";
  const lista: ChattMeddelande[] = [];
  for (const [index, meddelande] of meddelanden.entries()) {
    const roll = index % 2 === 0 ? "user" : "assistant";
    const { roll: angivenRoll, text } = (meddelande ?? {}) as Record<string, unknown>;
    if (angivenRoll !== roll || typeof text !== "string" || !text.trim()) return "Samtalet har fel form.";
    if (roll === "user" && text.length > GRANS.fraga) return `Frågan är för lång. Håll den under ${GRANS.fraga} tecken.`;
    if (roll === "assistant" && text.length > GRANS.svar) return "Samtalet har fel form.";
    lista.push({ roll, text });
  }
  if (lista[lista.length - 1].roll !== "user") return "Samtalet har fel form.";
  return { kontext, omfang, meddelanden: lista };
}

/** Felmeddelande till läsaren. Detaljerna loggas på servern. */
function felText(fel: unknown): string {
  if (fel instanceof Anthropic.AuthenticationError) return "Chattservern har ingen giltig API-nyckel.";
  if (fel instanceof Anthropic.PermissionDeniedError) return "API-nyckeln får inte använda modellen.";
  if (fel instanceof Anthropic.RateLimitError) return "Många frågor just nu. Försök igen om en stund.";
  if (fel instanceof Anthropic.BadRequestError) return "Frågan kunde inte skickas till Claude.";
  if (fel instanceof Anthropic.APIConnectionError) return "Chattservern når inte Claude just nu.";
  if (fel instanceof Anthropic.APIError) return `Claude svarade med ett fel (${fel.status ?? "okänt"}). Försök igen.`;
  if (fel instanceof Anthropic.CredentialsError) {
    return "Chattservern saknar API-nyckel. Lägg ANTHROPIC_API_KEY i app/.env.local och starta om dev-servern.";
  }
  return "Chattservern kunde inte svara.";
}

/** Ungefärlig kostnad i USD (cacheläsning kostar 0,1 gånger, cacheskrivning 1,25 gånger). */
function kostnad(anvandning: Anthropic.Usage): number {
  const inTokens =
    anvandning.input_tokens +
    (anvandning.cache_read_input_tokens ?? 0) * 0.1 +
    (anvandning.cache_creation_input_tokens ?? 0) * 1.25;
  return inTokens * PRIS_IN + anvandning.output_tokens * PRIS_UT;
}

/**
 * Skapar hanteraren. `klient` anropas vid första frågan, så att servern kan
 * starta utan nyckel och i stället svara med ett begripligt fel.
 */
export function skapaChattHanterare(klient: () => Anthropic): (forfragan: Request) => Promise<Response> {
  let skapad: Anthropic | null = null;

  return async (forfragan) => {
    if (forfragan.method !== "POST") return felsvar(405, "Chatten tar bara emot POST.");
    let data: unknown;
    try {
      data = await forfragan.json();
    } catch {
      return felsvar(400, "Frågan kunde inte läsas.");
    }
    const fraga = tolkaFraga(data);
    if (typeof fraga === "string") return felsvar(400, fraga);

    const avbryt = new AbortController();
    forfragan.signal.addEventListener("abort", () => avbryt.abort());
    const kodare = new TextEncoder();

    const kropp = new ReadableStream<Uint8Array>({
      async start(styr) {
        let stangd = false;
        const skicka = (handelse: ChattHandelse) => {
          if (!stangd && !avbryt.signal.aborted) styr.enqueue(kodare.encode(rad(handelse)));
        };
        try {
          skapad ??= klient();
          const strom = skapad.messages.stream(
            {
              model: MODELL,
              max_tokens: MAX_TOKENS,
              // Låg ansträngning räcker för korta svar ur given data och håller nere tid och kostnad
              output_config: { effort: "low" },
              system: [
                { type: "text", text: INSTRUKTIONER[fraga.omfang] },
                // Kapitlets eller rapportens data cachas, så att följdfrågor läser den till en tiondel av priset
                { type: "text", text: `<rapportdata>\n${fraga.kontext}\n</rapportdata>`, cache_control: { type: "ephemeral" } },
              ],
              messages: fraga.meddelanden.map((meddelande) => ({ role: meddelande.roll, content: meddelande.text })),
            },
            { signal: avbryt.signal },
          );
          strom.on("text", (delta) => skicka({ typ: "text", text: delta }));
          const svar = await strom.finalMessage();
          if (svar.stop_reason === "refusal") {
            skicka({ typ: "fel", meddelande: "Claude avböjde att svara på frågan." });
          } else {
            skicka({ typ: "klar", avkortat: svar.stop_reason === "max_tokens" });
          }
          const anv = svar.usage;
          console.log(
            `[chatt] ${MODELL}: in ${anv.input_tokens} (cache läst ${anv.cache_read_input_tokens ?? 0}, skriven ${anv.cache_creation_input_tokens ?? 0}), ut ${anv.output_tokens}, cirka ${kostnad(anv).toFixed(5)} USD`,
          );
        } catch (fel) {
          if (fel instanceof Anthropic.APIUserAbortError) return;
          console.error("[chatt]", fel);
          skicka({ typ: "fel", meddelande: felText(fel) });
        } finally {
          stangd = true;
          try {
            styr.close();
          } catch {
            // redan stängd av läsaren
          }
        }
      },
      cancel() {
        avbryt.abort();
      },
    });

    return new Response(kropp, { status: 200, headers: RUBRIKER });
  };
}
