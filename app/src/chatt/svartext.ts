// chatt/svartext.ts: chattsvaret som stycken, listor och länkar. Ren funktion,
// så att tolkningen går att testa. Försök (december 2026).
//
// Svaren är ren text. Undantaget är länkar inom rapporten, skrivna
// [text](#/adress), som startsidans chatt använder för att visa var något
// finns. En länk blir klickbar bara om adressen finns i underlaget (giltig);
// annars visas bara länktexten, så att en påhittad adress aldrig blir en länk.

export type Bit = { typ: "text"; text: string } | { typ: "lank"; text: string; adress: string };

export type SvarBlock = { typ: "stycke"; bitar: Bit[] } | { typ: "lista"; punkter: Bit[][] };

const LANK = /\[([^\]\n]+)\]\((#\/[^)\s]*)\)/g;
const PUNKT = /^\s*[-•]\s/;

/** En rad som text och länkar. Fetstil (**x**) blir vanlig text. */
export function delaRad(rad: string, giltig: (adress: string) => boolean): Bit[] {
  const ren = rad.replace(/\*\*(.+?)\*\*/g, "$1");
  const bitar: Bit[] = [];
  let forra = 0;
  for (const traff of ren.matchAll(LANK)) {
    const [hela, text, adress] = traff;
    const start = traff.index ?? 0;
    if (start > forra) bitar.push({ typ: "text", text: ren.slice(forra, start) });
    bitar.push(giltig(adress) ? { typ: "lank", text, adress } : { typ: "text", text });
    forra = start + hela.length;
  }
  if (forra < ren.length) bitar.push({ typ: "text", text: ren.slice(forra) });
  // Intilliggande textbitar slås ihop
  return bitar.reduce<Bit[]>((lista, bit) => {
    const sista = lista[lista.length - 1];
    if (bit.typ === "text" && sista?.typ === "text") lista[lista.length - 1] = { typ: "text", text: sista.text + bit.text };
    else lista.push(bit);
    return lista;
  }, []);
}

/** Svaret som block: tom rad skiljer stycken, rader som alla börjar med bindestreck blir en lista. */
export function delaSvar(text: string, giltig: (adress: string) => boolean): SvarBlock[] {
  return text.split(/\n{2,}/).flatMap((stycke): SvarBlock[] => {
    const rader = stycke.split("\n").filter((rad) => rad.trim());
    if (rader.length === 0) return [];
    if (rader.every((rad) => PUNKT.test(rad))) {
      return [{ typ: "lista", punkter: rader.map((rad) => delaRad(rad.replace(PUNKT, ""), giltig)) }];
    }
    return [{ typ: "stycke", bitar: delaRad(stycke, giltig) }];
  });
}
