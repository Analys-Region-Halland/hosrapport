// server/chattVite.ts: kopplar chattens hanterare (server/chatt.ts) till Vites
// dev-server på /api/chatt. Gäller bara `npm run dev`; bygget för GitHub Pages
// påverkas inte. Försök (december 2026).
//
// Nyckeln: ANTHROPIC_API_KEY i app/.env.local (gitignorerad) eller i miljön.
// Utan nyckel provar SDK:n inloggningen från `ant auth login`.

import Anthropic from "@anthropic-ai/sdk";
import type { IncomingMessage, ServerResponse } from "node:http";
import type { Plugin } from "vite";
import { skapaChattHanterare } from "./chatt";

export const CHATT_SOKVAG = "/api/chatt";

type Hanterare = (forfragan: Request) => Promise<Response>;

export function chattPlugin(apiNyckel: string | undefined): Plugin {
  const hantera = skapaChattHanterare(() => (apiNyckel ? new Anthropic({ apiKey: apiNyckel }) : new Anthropic()));
  return {
    name: "hos-chatt",
    apply: "serve",
    configureServer(server) {
      server.middlewares.use(CHATT_SOKVAG, (inkommande, utgaende) => {
        void vidarebefordra(inkommande, utgaende, hantera);
      });
    },
  };
}

/** Node-förfrågan in i fetch-hanteraren, och svaret ut i takt med att det strömmar. */
async function vidarebefordra(inkommande: IncomingMessage, utgaende: ServerResponse, hantera: Hanterare): Promise<void> {
  const avbryt = new AbortController();
  utgaende.on("close", () => {
    if (!utgaende.writableFinished) avbryt.abort();
  });
  try {
    const delar: Buffer[] = [];
    for await (const del of inkommande) delar.push(del as Buffer);
    const svar = await hantera(
      new Request(`http://localhost${CHATT_SOKVAG}`, {
        method: inkommande.method,
        headers: { "content-type": "application/json" },
        body: inkommande.method === "POST" ? Buffer.concat(delar).toString("utf8") : undefined,
        signal: avbryt.signal,
      }),
    );
    utgaende.statusCode = svar.status;
    svar.headers.forEach((varde, namn) => utgaende.setHeader(namn, varde));
    utgaende.flushHeaders();
    if (svar.body) {
      const lasare = svar.body.getReader();
      for (;;) {
        const { done, value } = await lasare.read();
        if (done) break;
        utgaende.write(value);
      }
    }
  } catch (fel) {
    console.error("[chatt]", fel);
    if (!utgaende.headersSent) utgaende.statusCode = 500;
  } finally {
    utgaende.end();
  }
}
