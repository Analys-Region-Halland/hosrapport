# fakta.R — Faktablock för kapitlet Tillgänglighet (fördjupningen under figuren).
#
# Samma fält som R/teman/kolada/indikatorfakta.R: matt, riktning, avgransning,
# teori och faktorer. Faktarutan beskriver INDIKATORN, aldrig utfallet; utfallet
# står i analystexten. Varianterna (30, 60, 90 dagar) delar faktablock.
# Inga em dash. Källor bara där de faktiskt bär påståendet.

K_AVVIKELSE <- list(
  namn = "Riktlinjer för avvikelseregistrering, SKR",
  url  = "https://extra.skr.se/download/18.732d4d10178e9a5063710bdc/1619009024044/Riktlinjer%20avvikelser%20version%201.5%202020-09-04%20(2).pdf")
K_VTDB <- list(
  namn = "Väntetidsdatabasen, Socialstyrelsen",
  url  = "https://www.socialstyrelsen.se/statistik-och-data/register/vantetidsdatabasen/")
K_SOU <- list(
  namn = "Behovsstyrd vård, SOU 2026:38",
  url  = "https://www.regeringen.se/rattsliga-dokument/statens-offentliga-utredningar/2026/06/sou-202638/")
K_BUP <- list(
  namn = "Ökad tillgänglighet till barn- och ungdomspsykiatrin 2026, överenskommelse",
  url  = "https://www.regeringen.se/contentassets/e1d34d75aa5447f090009c807622f3bb/okad-tillganglighet-till-barn--och-ungdomspsykiatrin-2026.pdf")
K_PV3 <- list(
  namn = "Medicinsk bedömning inom tre dagar, Socialstyrelsens indikatorbibliotek",
  url  = "https://www.socialstyrelsen.se/statistik-och-data/indikatorer/indikatorbibliotek/medicinsk-bedomning-inom-tre-dagar/")
K_AKUT <- list(
  namn = "Akuten, väntetider, Socialstyrelsen",
  url  = "https://www.socialstyrelsen.se/statistik-och-data/statistik/alla-statistikamnen/lagesbild-och-statistik-tillganglighet-vantetider-och-vardgaranti-i-halso-och-sjukvard/akuten-vantetider/")
K_SKR_FAKTA <- list(
  namn = "Fakta om väntetider i vården, SKR 2022",
  url  = "https://primarvardskvalitet.skr.se/download/18.46685e5d184b3f3136916804/1669719944571/Fakta_om_vantetider_i_varden.pdf")

fk <- function(rubrik, text, kalla = NULL) {
  f <- list(rubrik = rubrik, text = text)
  if (!is.null(kalla)) f$kalla <- kalla
  f
}

# ── Gemensamma faktorer ──────────────────────────────────────────────────────

F_INFLODE <- fk("Inflöde av remisser",
  "Fler remisser eller beslut om vård än verksamheten hinner ta emot gör kön längre och äldre. Inflödet styrs av befolkningens behov, av remitterande enheter och av vad den egna verksamheten tar emot.")
F_KAPACITET <- fk("Bemanning och kapacitet",
  "Läkare, sjuksköterskor, operationssalar och vårdplatser sätter taket för hur många som kan tas emot. Vakanser och sjukfrånvaro syns i kön först efter några veckor.")
F_SOMMAR <- fk("Sommar och helger",
  "Produktionen faller kraftigt i juli medan remisserna fortsätter. Kön åldras över sommaren och andelen inom gränsen sjunker oftast i augusti och september.")
F_PRIO <- fk("Medicinsk prioritering",
  "Patienter med störst behov ska tas först, även om andra då väntar längre. En verksamhet som prioriterar rätt kan därför ha patienter med lägre prioritet över gränsen.")
F_PVV <- fk("Patientvald väntan",
  "Patienter som tackar nej till en erbjuden tid inom gränsen räknas in till och med gränsen men inte därefter. Olika praxis för att registrera patientvald väntan påverkar andelen.", K_AVVIKELSE)
F_MOV <- fk("Medicinskt orsakad väntan",
  "När patientens tillstånd inte tillåter vården ännu registreras medicinskt orsakad väntan, och patienten räknas inte. Registreringen kräver en medicinsk bedömning och varierar mellan enheter.", K_AVVIKELSE)
F_COSMIC <- fk("Journalsystemet Cosmic",
  "Cosmic infördes i mars 2025. Nya arbetssätt för registrering av beslut, väntelistor och avvikelser påverkar måtten de första månaderna, och tidigare data är inte jämförbara.")
F_REGISTRERING <- fk("Registrering av beslutsdatum",
  "Väntetiden räknas från beslut om vård. Registreras beslutet först när tiden bokas blir väntetiden kortare än den egentligen var.")
F_AVBETNING <- fk("Avbetning av långväntande",
  "När en verksamhet tar hand om dem som väntat längst sjunker andelen genomförda inom gränsen, samtidigt som kön blir yngre. Kön och den genomförda vården måste därför läsas tillsammans.")
F_SOU <- fk("Skärpt vårdgaranti",
  "SOU 2026:38 föreslår 30 dagar till medicinsk bedömning och 60 dagar till varje följande steg, där undersökningar ingår. Förslaget kan gälla från juli 2028.", K_SOU)

# ── Mallar för specialiserad vård ────────────────────────────────────────────

fakta_vantande <- function(led, ledform) list(
  matt = sprintf("Andelen av dem som väntar på %s i den specialiserade vården och som har väntat högst 90 dagar, räknat den sista dagen i månaden. Gränsen kan bytas till 30 eller 60 dagar.", led),
  riktning = "Högre är bättre. Lagens gräns är 90 dagar och målet att ingen ska vänta längre. Regionens exempelmål är 80 procent.",
  avgransning = sprintf("Måttet visar kön, inte den väntan patienterna till slut får. De som väntar med medicinskt orsakad väntan räknas inte, och patientvald väntan räknas bara till och med 90 dagar. Måttet säger inget om hur länge de längst väntande har väntat; där behövs antalet över gränsen och väntetidsprofilen.%s", ledform),
  teori = "Kön är summan av allt som har kommit in och inte har tagits om hand. Den reagerar tidigt: en växande andel som väntat länge varnar innan det syns i den genomförda vården. Andelen beror både på hur stor kön är i förhållande till vad verksamheten producerar och på i vilken ordning patienterna tas.",
  faktorer = list(F_INFLODE, F_KAPACITET, F_SOMMAR, F_PRIO, F_PVV, F_COSMIC)
)

fakta_genomforda <- function(led) list(
  matt = sprintf("Andelen av månadens genomförda %s där patienten hade väntat högst 90 dagar från beslut om vård. Gränsen kan bytas till 30 eller 60 dagar.", led),
  riktning = "Högre är bättre. Lagens gräns är 90 dagar. Regionens exempelmål är 80 procent.",
  avgransning = "Måttet visar den väntan som patienterna faktiskt fick, men bara för dem som fick vård. De som fortfarande väntar syns i kön. Medicinskt orsakad väntan räknas inte, och patientvald väntan räknas bara till och med 90 dagar.",
  teori = "Den genomförda vården speglar beslut som fattades veckor eller månader tidigare. Andelen kan därför sjunka just när läget förbättras, eftersom verksamheten då tar hand om dem som väntat länge.",
  faktorer = list(F_AVBETNING, F_KAPACITET, F_SOMMAR, F_PRIO, F_REGISTRERING)
)

fakta_aterbesok <- function(perspektiv, vard) list(
  matt = if (perspektiv == "vantande")
    sprintf("Andelen av dem som väntar på ett återbesök i %s och vars medicinska måldatum inte har passerat, räknat den sista dagen i månaden.", vard)
  else
    sprintf("Andelen av månadens genomförda återbesök i %s som skedde senast på det medicinska måldatumet.", vard),
  riktning = "Högre är bättre. Återbesök har ingen lagstadgad gräns; i stället sätter vården ett medicinskt måldatum för varje patient. Regionens exempelmål är 80 procent.",
  avgransning = "Bara återbesök med ett registrerat medicinskt måldatum räknas. Återbesök utan måldatum syns inte, och måttet säger inget om hur långt efter måldatumet de försenade återbesöken sker.",
  teori = "Återbesöken konkurrerar med nybesöken om samma tider. När vårdgarantin trycker på för nya patienter kan återbesöken skjutas upp, vilket är en risk för patienter som behöver uppföljning i tid.",
  faktorer = list(
    fk("Undanträngning", "Fokus på vårdgarantins nybesök kan tränga undan planerade återbesök, eftersom de inte omfattas av garantin."),
    fk("Registrering av måldatum", "Måttet förutsätter att måldatum registreras för varje återbesök. Saknas det faller patienten ur måttet.", K_VTDB),
    F_KAPACITET, F_SOMMAR)
)

# ── Faktablocken ─────────────────────────────────────────────────────────────

tg_fakta <- list(
  "tg-pv-bedomning" = list(
    matt = "Andelen av primärvårdens vårdgarantibesök där patienten fick en medicinsk bedömning av legitimerad personal inom tre dagar från kontakten.",
    riktning = "Högre är bättre. Vårdgarantin säger tre dagar. Regionens exempelmål är 90 procent, Närsjukvården Hallands eget mål.",
    avgransning = "Bara besök som registreras som vårdgarantibesök räknas, och garantin gäller bara när bedömningen inte kan göras vid första kontakten. Patientvald väntan räknas inte efter tredje dagen.",
    teori = "Sedan 2019 får alla legitimerade yrkesgrupper göra bedömningen. Andelen beror därför både på hur många tider som finns och på hur ärendena fördelas mellan läkare, sjuksköterskor, fysioterapeuter och psykologer.",
    faktorer = list(
      fk("Ärendemix per yrke", "Sjuksköterskor och fysioterapeuter tar ofta ärenden som kan bedömas snabbt, läkare och psykologer de mer komplexa. Totalen kan stiga för att fördelningen ändras, utan att tillgängligheten blivit bättre; läs andelen per yrke tillsammans med volymen."),
      fk("Registrering av vårdgarantibesök", "Markeringen görs manuellt och kan användas olika mellan vårdcentraler.", K_PV3),
      fk("Ärendet går vidare", "Yrkeskategorin avser den patienten träffade. Ett ärende som går från sjuksköterska till läkare syns bara hos läkaren."),
      fk("Helger", "Kontakter på fredagar har sämre förutsättningar eftersom dagarna räknas i kalenderdagar."),
      fk("Infektionssäsong och semester", "Januari och juli ger fler kontakter per bemannad tid."))
  ),
  "tg-pv-forsta-linjen" = list(
    matt = "Andelen av vårdgarantibesöken i första linjen för barn och unga med psykisk ohälsa där bedömningen skedde inom tre dagar.",
    riktning = "Högre är bättre. Samma tre dagar som i övrig primärvård. Regionens exempelmål är 90 procent.",
    avgransning = "Bara besök i verksamheter som är registrerade som första linjen räknas. Volymen är liten, så andelen svänger mer från månad till månad än övriga mått.",
    teori = "Första linjen ska fånga barn och unga tidigt så att färre behöver specialistpsykiatri. Kort väntan här avlastar barn- och ungdomspsykiatrin.",
    faktorer = list(
      fk("Små tal", "Med några hundra besök i månaden flyttar ett fåtal sena bedömningar andelen flera procentenheter."),
      fk("Skolans terminer", "Remisser och kontakter följer skolåret, med toppar under terminerna."),
      F_KAPACITET)
  ),
  "tg-pv-aterbesok" = fakta_aterbesok("genomforda", "primärvården"),
  "tg-vant-forsta" = fakta_vantande("en första kontakt", ""),
  "tg-vant-undersokning" = fakta_vantande("en undersökning",
    " Undersökningar ingår ännu inte i lagens vårdgaranti; de räknas med i förslaget till skärpt garanti."),
  "tg-vant-operation" = fakta_vantande("en operation eller åtgärd", ""),
  "tg-vant-aterbesok" = fakta_aterbesok("vantande", "den specialiserade vården"),
  "tg-genf-forsta" = fakta_genomforda("första kontakter"),
  "tg-genf-undersokning" = fakta_genomforda("undersökningar"),
  "tg-genf-operation" = fakta_genomforda("operationer och åtgärder"),
  "tg-genf-aterbesok" = fakta_aterbesok("genomforda", "den specialiserade vården"),
  "tg-bup-vant" = list(
    matt = "Andelen av barnen och ungdomarna som väntar på en första bedömning eller på fördjupad utredning eller behandling i barn- och ungdomspsykiatrin och som har väntat högst 30 dagar, räknat den sista dagen i månaden.",
    riktning = "Högre är bättre. Den förstärkta vårdgarantin för BUP är 30 dagar. Grundnivån för statens prestationsbaserade medel 2026 är 80 procent, som också är regionens exempelmål.",
    avgransning = "Särskilt orsakad väntan, till exempel en tillfälligt belastad social situation eller behandling som ska samordnas med skolstart, räknas inte. Den finns bara i BUP.",
    teori = "Efterfrågan på barn- och ungdomspsykiatri har ökat i många år. Kön speglar både inflödet och hur stor del av mottagningarnas tid som går till nya barn i stället för pågående behandlingar.",
    faktorer = list(
      fk("Prestationsbaserade medel", "Staten fördelar medel 2026 efter första besök, utredning och behandling inom 30 dagar och efter hur väl kön betas av.", K_BUP),
      fk("Särskilt orsakad väntan", "Hur den registreras påverkar vilka barn som räknas.", K_AVVIKELSE),
      fk("Remisser från första linjen och skolan", "En väl fungerande första linje minskar inflödet, en svag ökar det."),
      F_KAPACITET, F_SOU)
  ),
  "tg-bup-genf" = list(
    matt = "Andelen av de barn som under månaden påbörjade en första bedömning eller en fördjupad utredning eller behandling i barn- och ungdomspsykiatrin och som hade väntat högst 30 dagar.",
    riktning = "Högre är bättre. Grundnivån för statens prestationsbaserade medel 2026 är 80 procent, som också är regionens exempelmål.",
    avgransning = "Visar väntan för dem som fick vård. Barn som fortfarande väntar syns i kön.",
    teori = "Som i den specialiserade vården i övrigt kan andelen sjunka när mottagningarna tar hand om barn som väntat länge.",
    faktorer = list(F_AVBETNING, fk("Prestationsbaserade medel", "Måttet ingår i statens prestationsbaserade medel för BUP 2026.", K_BUP), F_KAPACITET)
  ),
  "tg-bup-balans" = list(
    matt = "Antalet barn som fick sin första kontakt i barn- och ungdomspsykiatrin under månaden i procent av antalet barn som tillkom i kön.",
    riktning = "Över 100 procent betyder att kön krymper, under 100 att den växer. Regionens exempelmål är 100 procent.",
    avgransning = "Måttet säger inget om väntetiden, bara om balansen mellan in och ut. Det hämtas ur datalagrets dagliga tabell och kan ändras i efterhand.",
    teori = "En kö kan bara bli kortare om fler tas om hand än som kommer till. Ett par månader under 100 procent märks snart som längre väntan.",
    faktorer = list(fk("Statens produktivitetsmått", "Prestationsmedlen 2026 belönar genomförda första besök i förhållande till hur den totala kön förändras.", K_BUP),
                    F_SOMMAR, F_INFLODE)
  ),
  "tg-akut-vistelse" = list(
    matt = "Andelen av besöken på regionens akutmottagningar som avslutades inom fyra timmar från ankomst, oavsett om patienten gick hem eller skrevs in.",
    riktning = "Högre är bättre. Det nationella målet är att ingen ska stanna mer än fyra timmar. Regionens exempelmål är 75 procent.",
    avgransning = "Gäller akutmottagningar med minst två samlokaliserade somatiska specialiteter. Måttet säger inget om hur sjuka patienterna var.",
    teori = "Lång vistelsetid hänger oftare ihop med flödet efter akuten än med akuten själv: saknas vårdplatser blir de som ska skrivas in kvar. Vistelser över fem timmar före inskrivning är förenade med högre dödlighet.",
    faktorer = list(
      fk("Vårdplatser", "Brist på vårdplatser gör att inskrivna patienter blir kvar på akuten.", K_AKUT),
      fk("Sommarens besökare", "Hallandskusten ger fler besök under sommaren, samtidigt som bemanningen är lägre."),
      fk("Äldre och multisjuka", "Äldre patienter har längre vistelsetid och kräver fler undersökningar."),
      F_KAPACITET)
  ),
  "tg-akut-bedomning" = list(
    matt = "Andelen av besöken på regionens akutmottagningar där patienten bedömdes av hälso- och sjukvårdspersonal inom en timme från ankomst.",
    riktning = "Högre är bättre. Det nationella målet är bedömning inom en timme. Regionens exempelmål är 80 procent.",
    avgransning = "Bedömningen kan göras av sjuksköterska eller läkare. Socialstyrelsen redovisar i stället tiden till läkare, så nivåerna går inte att jämföra rakt av.",
    teori = "Tidig bedömning gör att tidskritiska tillstånd hittas och prioriteras. Den styrs av hur många som kommer samtidigt och av bemanningen i triagen.",
    faktorer = list(fk("Besökstoppar", "Eftermiddagar och kvällar har flest ankomster per bemannad tid."), F_KAPACITET,
                    fk("Registrering av tidpunkten", "Tidpunkten för bedömning registreras manuellt och kan registreras sent.", K_VTDB))
  ),
  "tg-kon-storlek" = list(
    matt = "Antalet patienter som väntar i den specialiserade vården den sista dagen i månaden. Kön till första kontakt, undersökning och operation eller åtgärd räknas samman.",
    riktning = "Beskrivande mått utan målriktning. En längre kö är inte i sig sämre om behovet har ökat, men den kräver mer kapacitet för att väntetiderna ska hållas.",
    avgransning = "Samma patient kan stå i flera faser. Medicinskt och särskilt orsakad väntan räknas inte.",
    teori = "Kön delad med det som produceras per månad ger en grov förväntad väntetid. SKR beskriver kön som drygt två månaders genomförda besök. Väntetidsprofilen visar hur stor del av kön som redan har passerat gränserna.",
    faktorer = list(F_INFLODE, F_KAPACITET, F_SOMMAR,
                    fk("Medelväntetid vilseleder", "Fördelningen är sned: ett fåtal mycket långa väntetider drar upp medelvärdet. Profilen och andelen inom gränsen säger mer.", K_SKR_FAKTA))
  ),
  "tg-kon-balans" = list(
    matt = "Antalet genomförda första kontakter och undersökningar och operationer under månaden i procent av antalet nya beslut om sådan vård.",
    riktning = "Över 100 procent betyder att kön krymper, under 100 att den växer. Regionens exempelmål är 100 procent.",
    avgransning = "Beslut som avslutas utan att vården blir av (strukna remisser, patienten tackar nej) räknas inte som genomförda. Nya beslut finns bara i datalagrets dagliga tabell och kan ändras i efterhand.",
    teori = "Kön förändras med nya beslut minus genomförda minus avslutade utan genomförande. Det som inte går ihop i den ekvationen är ett mått på datakvaliteten.",
    faktorer = list(F_SOMMAR, F_INFLODE, F_KAPACITET,
                    fk("Avslutade utan genomförande", "Rensning av väntelistor sänker kön utan att någon fått vård. Följ antalet avslutade bredvid balansen."))
  ),
  "tg-kon-bokade" = list(
    matt = "Andelen av de väntande i den specialiserade vården som har en bokad tid, räknat den sista dagen i månaden. Kön till första kontakt, undersökning och operation eller åtgärd räknas samman.",
    riktning = "Beskrivande mått utan målriktning. En hög andel bokade visar planeringsförmåga men kan också betyda att tider bokas långt fram.",
    avgransning = "Säger inget om när den bokade tiden ligger. Måttet finns bara i den dagliga tabellen och kan ändras i efterhand.",
    teori = "Patienter med bokad tid vet när de får vård, vilket minskar osäkerheten och onödiga kontakter. Andelen visar hur långt fram verksamheten planerar.",
    faktorer = list(fk("Planeringshorisont", "Hur långt fram scheman och operationsprogram läggs styr hur många som kan få en tid."), F_KAPACITET)
  )
)

#' Faktablocket för en indikator, eller NULL.
tg_fakta_for <- function(id) tg_fakta[[id]]
