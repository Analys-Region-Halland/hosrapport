# uppsattning.R — Rutan "Datalagret och redovisningen" per indikator.
#
# Kapitlet är i uppsättningsfasen: för varje indikator ska det synas vad
# datalagrets modell Tillgänglighet (KUB) har, hur indikatorn redovisas, varför
# skärningen valts och vad som återstår att besluta. Rutan står efter figuren.
#
# Fälten: finns (vad KUB har för detta led), valt (redovisningen), varfor
# (motiveringen), beslut (öppna frågor, valfritt). Måtten listas automatiskt ur
# katalogens kub-fält med namnen nedan.

# Namnen på de KUB-mått som kapitlet använder (D_Mått_ID → Mått)
TG_KUB_NAMN <- c(
  `446` = "Antal väntande", `456` = "Antal beslut om aktivitet", `569` = "Antal genomförda fas 1-3",
  `634` = "Andel första linjen inom 3 dagar", `647` = "Andel genomförda återbesök i primärvård inom måldatum",
  `649` = "Andel medicinska bedömningar inom 3 dagar",
  `653` = "Andel väntande till första kontakt inom 30 dagar", `654` = "Andel väntande till första kontakt inom 60 dagar",
  `655` = "Andel väntande till första kontakt inom 90 dagar",
  `656` = "Andel väntande till operation/åtgärd inom 30 dagar", `657` = "Andel väntande till operation/åtgärd inom 60 dagar",
  `658` = "Andel väntande till operation/åtgärd inom 90 dagar",
  `659` = "Andel väntande till undersökning inom 30 dagar", `660` = "Andel väntande till undersökning inom 60 dagar",
  `661` = "Andel väntande till undersökning inom 90 dagar",
  `638` = "Andel genomförda första kontakt inom 30 dagar", `639` = "Andel genomförda första kontakt inom 60 dagar",
  `640` = "Andel genomförda första kontakt inom 90 dagar",
  `641` = "Andel genomförda operation/åtgärd inom 30 dagar", `642` = "Andel genomförda operation/åtgärd inom 60 dagar",
  `643` = "Andel genomförda operation/åtgärd inom 90 dagar",
  `644` = "Andel genomförda undersökningar inom 30 dagar", `645` = "Andel genomförda undersökningar inom 60 dagar",
  `646` = "Andel genomförda undersökningar inom 90 dagar",
  `648` = "Andel genomförda återbesök inom måldatum", `663` = "Andel väntande till återbesök inom måldatum",
  `664` = "Antal första linjen", `665` = "Antal första linjen inom 3 dagar",
  `672` = "Antal genomförda första kontakt", `673` = "Antal genomförda första kontakt inom 30 dagar",
  `674` = "Antal genomförda första kontakt inom 60 dagar", `675` = "Antal genomförda första kontakt inom 90 dagar",
  `676` = "Antal genomförda första kontakt över 90 dagar",
  `677` = "Antal genomförda operation/åtgärd", `678` = "Antal genomförda operation/åtgärd inom 30 dagar",
  `679` = "Antal genomförda operation/åtgärd inom 60 dagar", `680` = "Antal genomförda operation/åtgärd inom 90 dagar",
  `681` = "Antal genomförda operation/åtgärd över 90 dagar",
  `682` = "Antal genomförda undersökningar", `683` = "Antal genomförda undersökningar inom 30 dagar",
  `684` = "Antal genomförda undersökningar inom 60 dagar", `685` = "Antal genomförda undersökningar inom 90 dagar",
  `686` = "Antal genomförda undersökningar över 90 dagar",
  `687` = "Antal genomförda återbesök", `688` = "Antal genomförda återbesök efter måldatum",
  `689` = "Antal genomförda återbesök i primärvård", `691` = "Antal genomförda återbesök i primärvård inom måldatum",
  `692` = "Antal genomförda återbesök inom måldatum",
  `693` = "Antal medicinska bedömningar", `694` = "Antal medicinska bedömningar inom 3 dagar",
  `696` = "Antal väntande fas 1-3", `697` = "Antal väntande fas 1-3 inom 30 dagar",
  `698` = "Antal väntande fas 1-3 inom 60 dagar", `699` = "Antal väntande fas 1-3 inom 90 dagar",
  `700` = "Antal väntande fas 1-3 över 90 dagar",
  `701` = "Antal väntande till första kontakt", `702` = "Antal väntande till första kontakt inom 30 dagar",
  `703` = "Antal väntande till första kontakt inom 60 dagar", `704` = "Antal väntande till första kontakt inom 90 dagar",
  `705` = "Antal väntande till första kontakt över 90 dagar",
  `706` = "Antal väntande till operation/åtgärd", `707` = "Antal väntande till operation/åtgärd inom 30 dagar",
  `708` = "Antal väntande till operation/åtgärd inom 60 dagar", `709` = "Antal väntande till operation/åtgärd inom 90 dagar",
  `710` = "Antal väntande till operation/åtgärd över 90 dagar",
  `711` = "Antal väntande till undersökning", `712` = "Antal väntande till undersökning inom 30 dagar",
  `713` = "Antal väntande till undersökning inom 60 dagar", `714` = "Antal väntande till undersökning inom 90 dagar",
  `715` = "Antal väntande till undersökning över 90 dagar",
  `716` = "Antal väntande till återbesök", `717` = "Antal väntande till återbesök efter måldatum",
  `721` = "Antal väntande till återbesök inom måldatum",
  `739` = "Antal vistelser akutmottagning", `740` = "Antal vistelser akutmottagning inom 4 timmar",
  `741` = "Andel vistelser akutmottagning inom 4 timmar",
  `742` = "Antal bedömningar akutmottagning", `743` = "Antal bedömningar akutmottagning inom 1 timme",
  `744` = "Andel bedömningar akutmottagning inom 1 timme",
  `771` = "Antal väntande BUP inom 30 dagar", `772` = "Antal väntande BUP över 30 dagar", `773` = "Antal väntande BUP",
  `774` = "Andel väntande BUP inom 30 dagar",
  `775` = "Antal genomförda BUP inom 30 dagar", `776` = "Antal genomförda BUP över 30 dagar", `777` = "Antal genomförda BUP",
  `778` = "Andel genomförda BUP inom 30 dagar",
  `1023` = "Antal bokade", `1024` = "Andel bokade",
  `1112` = "Antal nytillkomna BUP", `1113` = "BUP första kontakt - Produktivitetsmått",
  `1114` = "Antal genomförda första kontakt BUP produktivitet"
)

#' Måtten en indikator hämtar, i ordningen nämnare, täljare, över gränsen, andel.
tg_kub_matt <- function(ind) {
  k <- ind$kub
  ids <- unique(c(k$n, unlist(k$inom), k$taljare, k$over, unlist(k$andel)))
  ids <- ids[!is.na(ids)]
  lapply(ids, function(id) list(id = as.integer(id), namn = unname(TG_KUB_NAMN[as.character(id)] %||% paste("Mått", id))))
}

# ── Gemensamma texter ────────────────────────────────────────────────────────

U_VANTANDE <- function(led, extra = "") list(
  finns = paste0("Antal väntande till ", led, " den sista dagen i månaden, inom 30, 60 och 90 dagar och över 90 dagar, med färdiga andelar, i både den frysta och den dagliga tabellen. Medicinskt och särskilt orsakad väntan räknas bort, patientvald väntan efter 90 dagar. Dimensionen Dagar väntat har varje enskild dag, så fler gränser kan tas ut.", extra),
  valt = "En indikator för kön, med gränsen 30, 60 eller 90 dagar som val, väntetidsprofilen som flik och verksamheterna som nivå under regionen.",
  varfor = "De tre gränserna är snitt i samma fördelning och hör därför till samma indikator. 90 dagar är lagens gräns och styr status; 30 och 60 dagar visar läget inför den skärpta garantin som föreslås från 2028. Profilen visar både köns storlek och svansen över gränsen. Kön redovisas skilt från de genomförda, eftersom de rör sig olika.",
  beslut = "Ska profilen få intervallen 91–180 och över 180 dagar, och ska median och 90:e percentil i dagar tas ut ur Dagar väntat?"
)

U_GENOMFORDA <- function(led) list(
  finns = paste0("Antal genomförda ", led, " under månaden, inom 30, 60 och 90 dagar och över 90 dagar, med färdiga andelar, frysta och dagliga. Faktisk väntetid finns bara som medelvärde (mått 519)."),
  valt = "Andel genomförda inom gränsen, med gränsen 30, 60 eller 90 dagar som val, väntetidsprofil och verksamheterna som nivå.",
  varfor = "Visar den väntan patienterna faktiskt fick, bara för dem som fick vård. Medelväntetiden används inte, eftersom några få mycket långa väntetider drar upp den. Andelen kan sjunka när verksamheten tar hand om dem som väntat längst, och läses därför tillsammans med kön.",
  beslut = "Median och 90:e percentil för de genomförda kräver fördelningen i dagar i uttaget."
)

U_ATERBESOK <- function(perspektiv, vard) list(
  finns = paste0(if (perspektiv == "vantande") "Antal väntande till återbesök" else "Antal genomförda återbesök",
                 " i ", vard, " inom och efter medicinskt måldatum, frysta och dagliga. Dimensionen Dagar relativt måldatum visar hur många dagar före eller efter måldatumet."),
  valt = paste0("Andel ", if (perspektiv == "vantande") "vars måldatum inte har passerat" else "som skedde senast på måldatumet",
                ", per verksamhet eller kommun. Inget val av gräns."),
  varfor = "Återbesök har ingen lagstadgad gräns; skärningen är patientens eget medicinska måldatum, så gränserna 30, 60 och 90 dagar är inte relevanta. Måttet fångar risken att återbesök trängs undan när nybesöken prioriteras.",
  beslut = "Ska antalet dagar efter måldatum redovisas, så att det syns hur sena de försenade återbesöken är?"
)

U_AKUT <- function(grans, matt, sam) list(
  finns = paste0("Antal besök på akutmottagningen och antal inom ", grans, ", frysta och dagliga, och samma mått för akutmottagningar av typen samlokaliserad somatik (", sam, "). Minuterna finns som summa (", matt, "), inte som fördelning."),
  valt = paste0("Andel inom ", grans, " per akutmottagning."),
  varfor = paste0(versal1(grans), " är det nationella målet. En andel inom en gräns går att räkna ur aggregat; median i minuter kräver fördelningen och går inte att få fram ur summor."),
  beslut = "Ska samlokaliserad somatik bli ett val i indikatorn, och ska inskrivna och hemgångna patienter redovisas var för sig?"
)

# ── Per indikator ────────────────────────────────────────────────────────────

tg_uppsattning <- list(
  "tg-pv-bedomning" = list(
    finns = "Antal vårdgarantibesök med medicinsk bedömning, inom och över tre dagar, frysta och dagliga. Medicinskt orsakad väntan räknas bort och patientvald väntan efter tredje dagen. Yrkeskategori och vårdcentral finns som dimensioner.",
    valt = "Andel inom tre dagar per månad. Vårdcentralerna summerade per kommun, och yrkeskategorierna för hela regionen.",
    varfor = "Tre dagar är lagens enda gräns här, så det finns ingen gräns att välja. Kommunen har tillräckligt många besök varje månad; vårdcentral gånger yrke skulle ge många dolda celler. Yrket visas eftersom ärendemixen förklarar mycket av andelen.",
    beslut = "Ska enskilda vårdcentraler redovisas? Då behövs en nivå till under kommunen, och små vårdcentraler kan behöva slås ihop."),
  "tg-pv-forsta-linjen" = list(
    finns = "Samma mått för vårdtjänster som är märkta som första linjen för barn och unga, inom och över tre dagar, frysta och dagliga.",
    valt = "Andel inom tre dagar för hela regionen.",
    varfor = "Volymen är liten, några hundra besök i månaden. En uppdelning per enhet skulle ofta hamna under minsta antal och dölja mer än den visar.",
    beslut = "Om första linjen ska följas per område behöver uttaget visa hur många celler som skulle döljas."),
  "tg-pv-aterbesok" = U_ATERBESOK("genomforda", "primärvården"),
  "tg-vant-forsta" = U_VANTANDE("första kontakt"),
  "tg-vant-undersokning" = U_VANTANDE("undersökning", " Undersökningar ingår inte i lagens garanti i dag men i förslaget till skärpt garanti."),
  "tg-vant-operation" = U_VANTANDE("operation eller åtgärd"),
  "tg-vant-aterbesok" = U_ATERBESOK("vantande", "den specialiserade vården"),
  "tg-genf-forsta" = U_GENOMFORDA("första kontakter"),
  "tg-genf-undersokning" = U_GENOMFORDA("undersökningar"),
  "tg-genf-operation" = U_GENOMFORDA("operationer och åtgärder"),
  "tg-genf-aterbesok" = U_ATERBESOK("genomforda", "den specialiserade vården"),
  "tg-bup-vant" = list(
    finns = "För barn- och ungdomspsykiatrin har datalagret bara en gräns: antal väntande inom och över 30 dagar, med färdig andel, frysta och dagliga. Måtten omfattar första kontakt och fördjupad utredning eller behandling tillsammans. Särskilt orsakad väntan räknas bort.",
    valt = "Andel inom 30 dagar per mottagning, utan val av gräns.",
    varfor = "30 dagar är den förstärkta vårdgarantin för BUP och grundnivån i statens prestationsbaserade medel 2026. 60 och 90 dagar finns inte som färdiga mått, men kan räknas fram ur dimensionen Dagar väntat om svansen behöver synas.",
    beslut = "Ska första bedömning och fördjupad utredning eller behandling redovisas var för sig, som prestationsmedlen gör? Det kräver ett uttag per fas. Ska 60 och 90 dagar tas fram som extra gränser?"),
  "tg-bup-genf" = list(
    finns = "Antal genomförda inom och över 30 dagar, med färdig andel, frysta och dagliga. Som för kön finns bara 30-dagarsgränsen, och första kontakt och fördjupad utredning eller behandling ligger i samma mått.",
    valt = "Andel inom 30 dagar per mottagning, utan val av gräns.",
    varfor = "Samma skäl som för kön: 30 dagar är BUP:s garanti och prestationsmedlens gräns. Andelen genomförda ingår också i prestationsmedlen.",
    beslut = "Uppdelning per fas och extra gränser, som för kön."),
  "tg-bup-balans" = list(
    finns = "Nytillkomna barn i kön och genomförda första kontakter i BUP, och kvoten mellan dem som ett färdigt produktivitetsmått. Måtten finns bara i den dagliga tabellen och är filtrerade på BUP:s verksamhetsområde och rapporteringen till SKR.",
    valt = "Genomförda första kontakter i procent av nytillkomna, per mottagning.",
    varfor = "Motsvarar produktivitetsmåttet i statens prestationsmedel för BUP och visar om kön kan krympa innan det syns i väntetiderna.",
    beslut = "Bör måttet få en fryst motsvarighet, så att det inte ändras i efterhand?"),
  "tg-akut-vistelse" = U_AKUT("fyra timmar", "724", "745–747"),
  "tg-akut-bedomning" = U_AKUT("en timme", "728", "748–750"),
  "tg-kon-storlek" = list(
    finns = "Antal väntande till första kontakt, undersökning och operation eller åtgärd tillsammans, inom och över 30, 60 och 90 dagar, frysta och dagliga. Planerad vårdtid för de väntande finns också (mått 972), men bara i den dagliga tabellen.",
    valt = "Antal med väntetidsprofil och faserna som dimension. Beskrivande mått utan mål.",
    varfor = "Volymen förklarar andelarna: en växande kö kräver mer kapacitet för att väntetiderna ska hållas. Faserna visar var kön finns.",
    beslut = "Ska planerad vårdtid i timmar läggas till, så att kön kan jämföras med kapaciteten?"),
  "tg-kon-balans" = list(
    finns = "Antal beslut om aktivitet (nya i kön) och antal genomförda. Besluten finns bara i den dagliga tabellen och måste filtreras på fas 1–3 i uttaget. Antal avslutade utan genomförande finns också.",
    valt = "Genomförda i procent av nya beslut, per fas.",
    varfor = "Visar om kön växer eller krymper, och om det beror på inflödet eller på produktionen, innan det syns i väntetiderna.",
    beslut = "Lägg till avslutade utan genomförande och flödesresten som mått på datakvaliteten. En fryst motsvarighet till besluten behövs."),
  "tg-kon-bokade" = list(
    finns = "Antal och andel av de väntande som har en bokad tid, bara i den dagliga tabellen.",
    valt = "Andel bokade per fas. Beskrivande mått utan mål.",
    varfor = "Visar hur långt fram verksamheten planerar och hur många som vet när de får vård.",
    beslut = "Hur långt fram bokningarna ligger kräver bokningsdatum i uttaget.")
)

# ── Mål: nationella mål, riksnivåer och regionens exempelmål ─────────────────
# Bara uppgifter med källa. Riksnivåerna är hämtade ur Socialstyrelsens lägesbild
# (oktober 2026) och SKR; mätsättet (väntande eller genomförda, avgränsningar)
# ska kontrolleras innan de används som jämförelse.

M_LAGESBILD <- "Socialstyrelsens lägesbild om tillgänglighet, oktober 2026"

TG_MAL_INFO <- list(
  "tg-pv-bedomning" = list(
    nationellt = "Vårdgarantin (hälso- och sjukvårdslagen 9 kap.) säger att alla ska få en medicinsk bedömning inom tre dagar, alltså 100 procent. Något nationellt målvärde under 100 procent finns inte.",
    riket = paste0("Riket 91 procent inom tre dagar (", M_LAGESBILD, ")."),
    exempel = "Exempelmålet 90 procent är Närsjukvården Hallands mål i uppföljningsrapport 2 för 2025."),
  "tg-pv-forsta-linjen" = list(
    nationellt = "Samma lagkrav som för övrig primärvård: medicinsk bedömning inom tre dagar.",
    riket = "Ingen riksnivå hämtad; första linjen redovisas inte separat i den nationella statistiken.",
    exempel = "Exempelmålet 90 procent är satt lika med primärvårdens."),
  "tg-pv-aterbesok" = list(
    nationellt = "Återbesök omfattas inte av vårdgarantin och har inget nationellt mål.",
    riket = "Ingen riksnivå hämtad. Andra regioner har egna mål mellan 70 och 90 procent.",
    exempel = "Exempelmålet 85 procent ligger i den övre delen av andra regioners mål."),
  "tg-vant-forsta" = list(
    nationellt = "Vårdgarantin säger första besök inom 90 dagar, alltså 100 procent. SOU 2026:38 föreslår 30 dagar till medicinsk bedömning från juli 2028.",
    riket = paste0("Riket 73 procent inom 90 dagar till första besök (", M_LAGESBILD, "); kontrollera om uppgiften avser väntande eller genomförda."),
    exempel = "Exempelmålet 80 procent är satt utan nationell förlaga, eftersom lagens mål är att alla ska få sitt första besök inom 90 dagar."),
  "tg-vant-undersokning" = list(
    nationellt = "Undersökningar omfattas inte av vårdgarantin i dag. SOU 2026:38 föreslår att de ingår, med 60 dagar för varje steg efter bedömningen.",
    riket = "Ingen riksnivå finns, eftersom undersökningar inte ingår i den nationella väntetidsstatistiken.",
    exempel = "Exempelmålet 80 procent är satt lika med övriga faser."),
  "tg-vant-operation" = list(
    nationellt = "Vårdgarantin säger operation eller åtgärd inom 90 dagar efter beslut, alltså 100 procent. SOU 2026:38 föreslår 60 dagar från juli 2028.",
    riket = paste0("Riket 63 procent inom 90 dagar till operation eller åtgärd (", M_LAGESBILD, "); kontrollera om uppgiften avser väntande eller genomförda."),
    exempel = "Exempelmålet 80 procent är satt utan nationell förlaga, eftersom lagens mål är att alla ska opereras eller få sin åtgärd inom 90 dagar."),
  "tg-bup-vant" = list(
    nationellt = "Den förstärkta vårdgarantin för BUP är 30 dagar till första bedömning och 30 dagar till fördjupad utredning eller behandling. Den är ett mål i överenskommelsen mellan staten och SKR, inte lag; SOU 2026:38 föreslår att den skrivs in i lag. Statens prestationsbaserade medel 2026 har grundnivån 80 procent för både väntande som väntat högst 30 dagar och genomförda första besök inom 30 dagar.",
    riket = "Statens prestationsbaserade medel 2026 har grundnivån 80 procent för både väntande som väntat högst 30 dagar och genomförda första besök inom 30 dagar.",
    exempel = "Exempelmålet 80 procent är prestationsmedlens grundnivå."),
  "tg-bup-balans" = list(
    nationellt = "Inget nationellt mål för kvoten. Prestationsmedlen 2026 belönar genomförda första besök i förhållande till hur den totala kön förändras.",
    riket = "Ingen riksnivå hämtad.",
    exempel = "Exempelmålet 100 procent är balanspunkten: lika många får sin första kontakt som tillkommer."),
  "tg-akut-vistelse" = list(
    nationellt = "Det nationella målet (SKR) är högst fyra timmars vistelsetid, alltså alla patienter. Något målvärde för andelen finns inte.",
    riket = "Riket hade en medianvistelsetid på 4 timmar och 16 minuter 2025, och Halland hörde till regionerna med längst vistelsetid (Socialstyrelsen).",
    exempel = "Exempelmålet 75 procent är satt utan nationell förlaga."),
  "tg-akut-bedomning" = list(
    nationellt = "Det nationella målet (SKR) är att patienten ska vara bedömd inom en timme.",
    riket = "Riket hade en mediantid till läkarbedömning på 61 minuter 2025 (Socialstyrelsen). Måttet här avser bedömning av all hälso- och sjukvårdspersonal, så nivåerna går inte att jämföra rakt av.",
    exempel = "Exempelmålet 80 procent är satt utan nationell förlaga."),
  "tg-kon-storlek" = list(
    nationellt = "Inget nationellt mål; köns storlek beror på behovet.",
    riket = "SKR beskriver kön i riket som drygt två månaders genomförda besök.",
    exempel = "Beskrivande mått utan mål och status."),
  "tg-kon-balans" = list(
    nationellt = "Inget nationellt mål.",
    riket = "Ingen riksnivå hämtad.",
    exempel = "Exempelmålet 100 procent är balanspunkten, där kön varken växer eller krymper."),
  "tg-kon-bokade" = list(
    nationellt = "Inget nationellt mål.",
    riket = "Ingen riksnivå hämtad.",
    exempel = "Beskrivande mått utan mål och status.")
)
TG_MAL_INFO[["tg-genf-forsta"]] <- TG_MAL_INFO[["tg-vant-forsta"]]
TG_MAL_INFO[["tg-genf-undersokning"]] <- TG_MAL_INFO[["tg-vant-undersokning"]]
TG_MAL_INFO[["tg-genf-operation"]] <- TG_MAL_INFO[["tg-vant-operation"]]
TG_MAL_INFO[["tg-vant-aterbesok"]] <- TG_MAL_INFO[["tg-pv-aterbesok"]]
TG_MAL_INFO[["tg-genf-aterbesok"]] <- TG_MAL_INFO[["tg-pv-aterbesok"]]
TG_MAL_INFO[["tg-bup-genf"]] <- TG_MAL_INFO[["tg-bup-vant"]]

#' Det som behöver beslutas: målet först, sedan statusgränsen, gränsernas mål,
#' och sist indikatorns egna frågor.
tg_beslut <- function(ind, u) {
  ut <- character(0)
  mal <- ind$mal %||% NA
  if (is.na(mal)) {
    ut <- c(ut, "Ska måttet ha ett mål? I dag är det beskrivande och får ingen status.")
  } else {
    ut <- c(ut, sprintf("Målnivå för Halland. I rapporten står ett exempelmål på %s procent tills regionen beslutat.", decimal(mal, 0)),
            sprintf("Gränsen för Bevaka: i dag inom %s procentenheter under målet, därunder Avvikelse.", decimal(ind$bevaka %||% 5, 0)))
  }
  if (ind$typ == "grans" && length(ind$granser) > 1) {
    ut <- c(ut, "Ska 30 och 60 dagar få egna mål inför den skärpta vårdgarantin, eller fortsätta som skuggmått utan status?")
  }
  if (length(ind$enheter)) {
    ut <- c(ut, "Vilka enheter ska redovisas, och ska strukturellt små enheter slås ihop till Övriga i uttaget?")
  }
  if (!is.null(u$beslut) && nzchar(u$beslut)) ut <- c(ut, u$beslut)
  ut
}

#' Rutans innehåll för en indikator: datalagret, redovisningen, motiveringen,
#' målen, besluten och måtten.
tg_uppsattning_for <- function(ind) {
  u <- tg_uppsattning[[ind$id]]
  if (is.null(u)) return(NULL)
  m <- TG_MAL_INFO[[ind$id]]
  list(
    finns = u$finns, valt = u$valt, varfor = u$varfor,
    # Riksnivåerna (m$riket) visas inte: datalagret har bara regionens data, så
    # riket kan inte vara referens. De står kvar i koden som underlag.
    mal = if (is.null(m)) list() else Filter(Negate(is.null), list(m$nationellt, m$exempel)),
    beslut = as.list(tg_beslut(ind, u)),
    matt = tg_kub_matt(ind),
    tabell = if (ind$kub$kalla == "fryst") "Fryst tabell (F_VäntetidFryst)" else "Daglig tabell (F_Väntetid_Dag)"
  )
}
