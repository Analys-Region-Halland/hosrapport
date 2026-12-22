# kallor.R: källorna bakom de öppna måtten som läggs till i rapporten
#
# Samma fält som SKR_KALLOR i R/teman/kolada/kallor.R, som gäller först. Här
# står bara källor som inte redan finns där. Uppdateringstakten räknas ur datan
# (hur tätt måttet finns i Vården i siffror) och skrivs därför inte här.

OPPEN_KALLOR <- list(

  inera = list(
    namn = "1177:s e-tjänster", huvudman = "Inera", typ = "Uppgifter ur den tekniska tjänsten",
    om = paste0("Uppgifterna hämtas ur de gemensamma e-tjänsterna på 1177 och räknar faktisk användning. ",
                "De säger hur mycket tjänsterna används, inte om ärendet löste patientens behov.")),

  fohm_antibiotika = list(
    namn = "Folkhälsomyndighetens antibiotikastatistik", huvudman = "Folkhälsomyndigheten", typ = "Nationell statistik",
    om = paste0("Statistiken räknar antibiotikarecept som har hämtats ut på apotek. Antibiotika som ges på ",
                "sjukhus ingår inte, och inte heller recept som aldrig hämtades ut.")),

  graviditetsregistret = list(
    namn = "Graviditetsregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = paste0("Kvalitetsregister som följer graviditet, förlossning och eftervård. Allvarliga bristningar och ",
                "stora blödningar är ovanliga, så andelen i en enskild region kan svänga mellan mätningarna.")),

  sir = list(
    namn = "Svenska intensivvårdsregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = paste0("Kvalitetsregister för landets intensivvårdsavdelningar. Den riskjusterade dödligheten jämför antalet ",
                "avlidna med det antal som var att vänta utifrån hur svårt sjuka patienterna var. Värdet 1 betyder ",
                "att utfallet är det förväntade, och ett lägre värde att färre avled.")),

  pvq = list(
    namn = "Primärvårdskvalitet", huvudman = "Sveriges Kommuner och Regioner", typ = "Uppgifter ur vårdcentralernas journaler",
    om = paste0("Nationellt system som hämtar uppgifter automatiskt ur vårdcentralernas journalsystem. Andelarna ",
                "bygger på diagnoser och åtgärder som har registrerats. En låg förekomst kan därför betyda att ",
                "sjukdomen är ovanligare, men också att färre får diagnosen satt och dokumenterad.")),

  lvr = list(
    namn = "Luftvägsregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = paste0("Kvalitetsregister för astma och kroniskt obstruktiv lungsjukdom (KOL). Måtten gäller de patienter ",
                "som har registrerats, vilket gör att täckningsgraden påverkar resultatet.")),

  frakturregistret = list(
    namn = "Svenska Frakturregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = paste0("Kvalitetsregister för frakturer, med uppgifter om skada, behandling och patientens egen bedömning ",
                "av resultatet.")),

  ledprotesregistret = list(
    namn = "Svenska Ledprotesregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = paste0("Kvalitetsregister för höft- och knäproteser. Registret följer både omoperationer och patienternas ",
                "egna svar ett år efter operationen.")),

  brackregistret = list(
    namn = "Svenskt bråckregister", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för bråckkirurgi, som bland annat följer hur många som behöver opereras om."),

  palliativregistret = list(
    namn = "Svenska palliativregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = paste0("Kvalitetsregister för vården i livets slutskede. Uppgifterna registreras efter dödsfallet och gäller ",
                "både regionens och kommunernas vård, så resultatet är gemensamt för huvudmännen.")),

  svedem = list(
    namn = "Svenska registret för kognitiva sjukdomar (SveDem)", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = paste0("Kvalitetsregister för utredning, behandling och uppföljning vid demenssjukdom. Måtten gäller ",
                "nydiagnostiserade patienter som har registrerats i primärvård eller specialiserad vård.")),

  srq = list(
    namn = "Svensk reumatologis kvalitetsregister", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för reumatiska sjukdomar, där både vården och patienterna själva lämnar uppgifter."),

  neuroregister = list(
    namn = "Svenska neuroregister, MS-registret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för multipel skleros, med uppgifter om besök, behandling och funktion."),

  njurregistret = list(
    namn = "Svenskt njurregister", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för kronisk njursjukdom, dialys och transplantation."),

  swemr = list(
    namn = "Svenska melanomregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för malignt hudmelanom, med uppgifter om utredning, behandling och ledtider."),

  rikssvikt = list(
    namn = "SWEDEHEART/RiksSvikt", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = paste0("Kvalitetsregister för hjärtsvikt. Måttet gäller de patienter som har registrerats, och ",
                "täckningsgraden är lägre än i hjärtinfarktregistret.")),

  kataraktregistret = list(
    namn = "Nationella kataraktregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för gråstarrsoperationer."),

  sesar = list(
    namn = "Svenska sömnapnéregistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för utredning och behandling av sömnapné."),

  skrs = list(
    namn = "Svenskt kvalitetsregister för rehabilitering vid synnedsättning", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för synrehabilitering och synhabilitering."),

  makula = list(
    namn = "Svenska makularegistret", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för behandling av sjukdomar i gula fläcken, där tiden till första behandling har stor betydelse för synen."),

  snq = list(
    namn = "Svenskt neonatalt kvalitetsregister", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för vården av nyfödda barn. Värdena är treårsmedelvärden."),

  skapa = list(
    namn = "Svenskt kvalitetsregister för karies och parodontit (SKaPa)", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister som hämtar uppgifter automatiskt ur tandvårdens journalsystem. Måtten gäller undersökta personer."),

  tandhalsoregistret = list(
    namn = "Tandhälsoregistret", huvudman = "Socialstyrelsen", typ = "Hälsodataregister",
    om = "Hälsodataregister över tandvård som ersätts av det statliga tandvårdsstödet, för den vuxna befolkningen."),

  mfr = list(
    namn = "Medicinska födelseregistret", huvudman = "Socialstyrelsen", typ = "Hälsodataregister",
    om = "Hälsodataregister över graviditeter, förlossningar och nyfödda barn. Vårdgivarna är skyldiga att lämna uppgifter."),

  vtdb = list(
    namn = "Vårdtillfällesdatabasen", huvudman = "Sveriges Kommuner och Regioner", typ = "Inrapportering från regionerna",
    om = paste0("Databas över vårdtillfällen i slutenvården som regionerna rapporterar till löpande. Alla regioner ",
                "deltar inte, så jämförelsen omfattar färre än 21 regioner.")),

  scb_befolkning = list(
    namn = "Befolkningsstatistik", huvudman = "Statistiska centralbyrån (SCB)", typ = "Officiell statistik",
    om = paste0("Folkmängd, ålder, medellivslängd och framskrivningar per region. Uppgifterna beskriver befolkningen ",
                "och påverkas av levnadsvillkor och flyttningar, inte bara av vården.")),

  skr_personal = list(
    namn = "Personalstatistik för regionerna", huvudman = "Sveriges Kommuner och Regioner", typ = "Inrapportering från regionerna",
    om = paste0("Uppgifter om regionernas anställda, mätta i november varje år. Privata vårdgivares personal ingår inte. ",
                "En region som köper mer vård av andra har därför färre egna anställda per invånare.")),

  skr_hyr = list(
    namn = "Kostnader för inhyrd personal", huvudman = "Sveriges Kommuner och Regioner", typ = "Inrapportering från regionerna",
    om = paste0("Regionernas kostnad för inhyrd personal i hälso- och sjukvården, i förhållande till kostnaden för den ",
                "egna personalen.")),

  sos_riktvarden = list(
    namn = "Riktvärden för vårdplatser", huvudman = "Socialstyrelsen", typ = "Myndighetsrapport",
    om = paste0("Socialstyrelsen tar fram ett riktvärde för antalet vårdplatser per region. Måttet jämför riktvärdet ",
                "med det antal vårdplatser regionen faktiskt har.")),

  fohm_enkat = list(
    namn = "Nationella folkhälsoenkäten", huvudman = "Folkhälsomyndigheten", typ = "Enkätundersökning till befolkningen",
    om = paste0("Enkät till ett urval av befolkningen om hälsa, levnadsvanor och livsvillkor. Svaren är självrapporterade, ",
                "och värdena per region är medelvärden för fyra år för att urvalet ska räcka.")),

  fohm_vaccin = list(
    namn = "Vaccinationsstatistik", huvudman = "Folkhälsomyndigheten", typ = "Nationell statistik",
    om = paste0("Barnvaccinationerna hämtas ur det nationella vaccinationsregistret. För influensa rapporterar ",
                "regionerna själva och på olika sätt, vilket gör den jämförelsen mer osäker.")),

  forsakringskassan = list(
    namn = "Försäkringskassans statistik", huvudman = "Försäkringskassan", typ = "Officiell statistik",
    om = paste0("Uppgifter om utbetald sjukpenning och sjukersättning efter bostadsort. De speglar hälsan i befolkningen, ",
                "men också arbetsmarknaden och hur reglerna tillämpas.")),

  nkcx = list(
    namn = "Nationellt kvalitetsregister för cervixcancerprevention (NKCx)", huvudman = "Nationellt kvalitetsregister", typ = "Nationellt kvalitetsregister",
    om = "Kvalitetsregister för screeningen mot livmoderhalscancer, med uppgifter om kallelser och prover."),

  skr_verksamhet = list(
    namn = "Verksamhetsstatistik för hälso- och sjukvården", huvudman = "Sveriges Kommuner och Regioner", typ = "Inrapportering från regionerna",
    om = paste0("Regionerna rapporterar årligen besök, vårdplatser och annan verksamhet till SKR. Måtten beskriver ",
                "volym och kapacitet och säger inget om vårdens kvalitet.")),

  sosalarm = list(
    namn = "SOS Alarm", huvudman = "SOS Alarm", typ = "Uppgifter ur larmsystemet",
    om = paste0("Uppgifter om larm och tider ur larmcentralernas system. Responstiden påverkas av avstånd och ",
                "bebyggelse och kan därför skilja sig mellan regioner av skäl som inte handlar om organisationen."))
)

#' Källposten för en nyckel, ur rapportens register först och annars härifrån.
oppen_kallpost <- function(nyckel) {
  k <- if (!is.null(SKR_KALLOR[[nyckel]])) SKR_KALLOR[[nyckel]] else OPPEN_KALLOR[[nyckel]]
  if (is.null(k)) stop("Källan saknas i registren: ", nyckel, call. = FALSE)
  k
}

#' Källobjektet för ett mått. Länken går till måttets egen sida i Vården i
#' siffror, där värdet går att slå upp.
oppen_kalla <- function(nyckel, slug = NA, takt = NULL) {
  k <- oppen_kallpost(nyckel)
  ut <- list(id = nyckel, namn = k$namn, huvudman = k$huvudman, typ = k$typ, om = k$om)
  if (!is.null(takt)) ut$uppdatering <- takt
  if (!is.na(slug)) ut$url <- paste0("https://vardenisiffror.se/sv/indikatorer/", slug)
  else if (!is.null(k$url)) ut$url <- k$url
  ut
}
