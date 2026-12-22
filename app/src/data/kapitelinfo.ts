// data/kapitelinfo.ts: redaktionell information om rapportens kapitel och teman,
// gemensam för startsidan (WP11), rapportsidans masthead och metarad (WP9) och
// sammanfattningen. Flyttad från gamla src/taxonomy.ts (fryst) så att ny kod inte
// importerar från den gamla appen. Manifestets namn och siffror vinner; detta är
// texter och metadata som inte finns i datan.
//
// Ägare: orkestreraren. WP9 och WP11 läser, ändrar texter bara via slutrapporten.

/** Var datan kommer ifrån. Styr märket på områdeskortet. */
export type Datatyp = "oppen" | "intern";

export interface OmradeDef {
  id: string;
  namn: string;
  /** Kort redaktionell beskrivning (max 2 meningar). */
  beskrivning: string;
  /** Öppen (nationella register) eller intern (regionens egna system). */
  datatyp: Datatyp;
  /** Källorna bakom området, som de ska stå på kortet. */
  kalla: string;
  /** Hur ofta området uppdateras, t.ex. "Årsvis". */
  takt: string;
  /** Vad siffrorna jämförs mot, t.ex. "21 regioner". */
  jamforelse: string;
  /** Vilken publikation området är ett kapitel i, om något. Skrivs ut på
   *  kortet så att det syns vilka rapporter som hör ihop. */
  serie?: string;
  /** Diskret varningsrad på kortet — används när datan inte är skarp än. */
  notis?: string;
}

export interface KategoriDef {
  id: string;
  namn: string;
  /** Kort fråga/devis-kicker ovanför kategorinamnet. */
  kicker: string;
  beskrivning: string;
  omraden: OmradeDef[];
}

/** Publikationen de sex öppna rapporterna är kapitel i. */
const SKR_SERIE = "Hälso- och sjukvårdsrapporten (SKR)";

export const TEMAN: KategoriDef[] = [
  {
    id: "patienten",
    namn: "Patienten och tillgängligheten",
    kicker: "Vägen in i vården",
    beskrivning:
      "Hur vården uppfattas av dem som använder den, och hur lätt den är att komma till. Det första mötet med vården, sett både utifrån och inifrån.",
    omraden: [
      {
        id: "skr-syn-pa-varden",
        namn: "Patienters och befolkningens syn på vården",
        beskrivning:
          "Förtroende, upplevd tillgång och patienternas egna omdömen om sina vårdkontakter. Två skilda enkäter bär kapitlet: en till hela befolkningen, en till dem som varit i vården.",
        datatyp: "oppen",
        kalla: "Hälso- och sjukvårdsbarometern, Nationell patientenkät, 1177:s e-tjänster",
        takt: "Årsvis",
        jamforelse: "21 regioner och riket",
        serie: `Kapitel 1 av 6 · ${SKR_SERIE}`,
      },
      {
        id: "skr-tillganglighet",
        namn: "Tillgänglighet och väntetider",
        beskrivning:
          "Vårdgarantins tre dagar i primärvården och nittio dagar i den specialiserade vården, plus psykiatri, cancervård, akutmottagning och ambulans. De flesta måtten finns både per år och per månad.",
        datatyp: "oppen",
        kalla: "Nationella väntetidsdatabasen, Patientregistret, Regionala cancercentrum, kvalitetsregister",
        takt: "Årsvis (de flesta måtten också per månad)",
        jamforelse: "21 regioner och riket",
        serie: `Kapitel 2 av 6 · ${SKR_SERIE}`,
      },
    ],
  },
  {
    id: "kvalitet",
    namn: "Vårdens kvalitet och säkerhet",
    kicker: "Hur vården utförs",
    beskrivning:
      "Det som ska hända och det som inte ska hända. Riktlinjeföljsamhet på ena sidan, skador och riskfyllda förutsättningar på den andra.",
    omraden: [
      {
        id: "skr-saker-vard",
        namn: "Säker vård",
        beskrivning:
          "Skador och vårdskador, trycksår, hygienrutiner och belastningen på vårdplatserna, och säkerheten vid operation, intensivvård och förlossning. Både de skador som mäts och de förutsättningar som gör dem sannolika.",
        datatyp: "oppen",
        kalla: "Kvalitetsregister, Läkemedelsregistret, SKR:s mätningar, Markörbaserad journalgranskning",
        takt: "Årsvis (många mått också per kvartal eller månad)",
        jamforelse: "21 regioner och riket",
        serie: `Kapitel 3 av 6 · ${SKR_SERIE}`,
        notis: "Sex av kapitlets nationella mätningar avvecklades efter 2023.",
      },
      {
        id: "skr-kunskapsbaserad",
        namn: "Kunskapsbaserad vård och måluppfyllelse",
        beskrivning:
          "Gör vården det som riktlinjerna säger, från stroke, hjärtinfarkt, diabetes och cancer till demenssjukdom och livets slutskede. Främst processmått, som visar om rätt åtgärd blev av, i tid och för rätt personer.",
        datatyp: "oppen",
        kalla: "Nationella kvalitetsregister",
        takt: "Årsvis (vissa mått också per kvartal eller månad)",
        jamforelse: "21 regioner och riket",
        serie: `Kapitel 4 av 6 · ${SKR_SERIE}`,
      },
    ],
  },
  {
    id: "halsa",
    namn: "Hälsa och resultat",
    kicker: "Vad vården leder till",
    beskrivning:
      "Hur hallänningarna mår, vilka sjukdomar de får och hur det går för dem efter vården.",
    omraden: [
      {
        id: "skr-sjukdomsforekomst",
        namn: "Sjukdomsförekomst och resultat",
        beskrivning:
          "Hur vanliga de stora sjukdomarna är, hur många som överlever och hur det går efter vården. Kapitlet omfattar också graviditet och de diagnoser som ställs på vårdcentralerna.",
        datatyp: "oppen",
        kalla: "Socialstyrelsens register, kvalitetsregister, Primärvårdskvalitet",
        takt: "Årsvis (vissa mått också per månad)",
        jamforelse: "21 regioner och riket",
        serie: `Kapitel 5 av 6 · ${SKR_SERIE}`,
      },
      {
        id: "befolkningens-halsa",
        namn: "Befolkningens hälsa och levnadsvanor",
        beskrivning:
          "Hur hallänningarna mår, vaccinerar sig och sköter sina tänder, och hur befolkningens ålder förändras. Det påverkar hur mycket vård som behövs de kommande åren.",
        datatyp: "oppen",
        kalla: "Folkhälsomyndigheten, Försäkringskassan, Socialstyrelsen, SCB",
        takt: "Årsvis (sjukfallen per månad)",
        jamforelse: "21 regioner och riket",
      },
    ],
  },
  {
    id: "resurser",
    namn: "Resurser och ekonomi",
    kicker: "Vad vården kostar och vad den har att arbeta med",
    beskrivning:
      "Vad vården kostar, vem som utför den och vilka resurser den har att arbeta med.",
    omraden: [
      {
        id: "skr-kostnader",
        namn: "Kostnader och produktivitet",
        beskrivning:
          "Vad vården kostar när hänsyn tas till befolkningens behov, hur mycket den producerar och hur stark regionens ekonomi är. Kapitlet visar också hur mycket vård som köps av andra och hur många vårdplatser som används av färdigbehandlade patienter.",
        datatyp: "oppen",
        kalla: "Regionernas räkenskaper, KPP/DRG, Patientregistret, SKR:s verksamhetsstatistik",
        takt: "Årsvis (några mått också per månad)",
        jamforelse: "21 regioner och riket",
        serie: `Kapitel 6 av 6 · ${SKR_SERIE}`,
      },
      {
        id: "personal-och-vardplatser",
        namn: "Personal, vårdplatser och besök",
        beskrivning:
          "Hur många som arbetar i vården, hur många vårdplatser som finns och hur ofta hallänningarna besöker vården. Privata vårdgivares personal ingår inte i uppgifterna om anställda.",
        datatyp: "oppen",
        kalla: "SKR:s personal- och verksamhetsstatistik, Socialstyrelsen, kvalitetsregister",
        takt: "Årsvis",
        jamforelse: "21 regioner och riket",
      },
    ],
  },
  {
    id: "internt",
    namn: "Intern uppföljning",
    kicker: "Regionens egna system",
    beskrivning:
      "Regionens egna system, med en annan takt och en annan metod: mål och statistiska signalgränser i stället för placering bland regionerna.",
    omraden: [
      {
        id: "tillganglighet",
        namn: "Tillgänglighet och vårdgaranti",
        beskrivning:
          "Väntetider och vårdgaranti månad för månad: primärvården, kön och den genomförda vården i specialiserad vård, BUP och akuten. Varje gräns, 30, 60 eller 90 dagar, är ett val i samma indikator.",
        datatyp: "intern",
        kalla: "Regionens datalager, modellen Tillgänglighet",
        takt: "Månadsvis",
        jamforelse: "Regionens mål och föregående år",
        notis: "Exempeldata tills månadsuttaget är på plats.",
      },
      {
        id: "akutflode",
        namn: "Akutflöde",
        beskrivning:
          "Beläggning, akutbesök, väntetider och ambulansuppdrag, brutet ner per sjukhus. Följs på dygnsnivå med statistiska signalgränser i stället för placering bland regionerna.",
        datatyp: "intern",
        kalla: "Regionens vårddatalager",
        takt: "Dagligen",
        jamforelse: "Halmstad, Varberg, Kungsbacka",
        notis: "Exempeldata tills den interna kopplingen är på plats.",
      },
    ],
  },
];

/** Kategori för ett områdes-id, eller undefined om oklassat. */
export function temaForKapitel(kapitelId: string): KategoriDef | undefined {
  return TEMAN.find((k) => k.omraden.some((o) => o.id === kapitelId));
}

/** Områdesdefinition för ett id, eller undefined. */
export function kapitelInfo(kapitelId: string): OmradeDef | undefined {
  for (const k of TEMAN) {
    const o = k.omraden.find((o) => o.id === kapitelId);
    if (o) return o;
  }
  return undefined;
}
