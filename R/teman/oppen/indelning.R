# indelning.R: rapportens kapitel och avsnitt på öppna data
#
# En lista bestämmer vilka kapitel som finns, i vilken ordning avsnitten står och
# vad de heter. Vilka mått som ingår står i två filer: SKR-rapportens egna
# indikatorer i R/teman/kolada/config.R och de tillagda i katalog.R. Ett avsnitt
# kan ha mått från båda.
#
# Tanken bakom indelningen (2026-12-22):
#   - De sex kapitlen ur SKR:s rapport behåller sina id och sina egna indikatorer,
#     så att länkar till dem fungerar.
#   - Två kapitel tillkommer för det som inte hör hemma i dem: befolkningens hälsa,
#     och personal, vårdplatser och besök. De har bara tillagda mått.
#   - Inom kapitlen följer avsnitten patientens väg eller vårdens led, och måtten
#     som svarar på samma fråga står i samma avsnitt oavsett källa.

OPPEN_RAM <- paste0(
  "Kapitlet samlar öppen statistik om Halland och jämför med övriga regioner. Det hör inte till SKR:s ",
  "Hälso- och sjukvårdsrapport, men ger bakgrunden till de kapitel som gör det. Därför räknas måtten ",
  "inte i läget på startsidan.")

RAPPORT_KAPITEL <- list(

  list(id = "skr-syn-pa-varden", avsnitt = c(
    "syn-fortroende"        = "Förtroende för vården",
    "syn-tillgang"          = "Upplevd tillgång och väntetid",
    "syn-patientupplevelse" = "Helhetsintrycket i vårdens olika delar",
    "syn-vardcentral"       = "Besöket på vårdcentralen",
    "syn-sjukhusmottagning" = "Besöket på sjukhusets mottagningar",
    "syn-avdelning"         = "Tiden på vårdavdelning",
    "syn-akutmottagning"    = "Besöket på akutmottagningen",
    "syn-digitalt"          = "Digital vård och 1177")),

  list(id = "skr-tillganglighet", avsnitt = c(
    "tillg-primarvard"       = "Primärvården",
    "tillg-specialiserad"    = "Vårdgarantin i specialiserad vård",
    "tillg-besok-omrade"     = "Första besök, område för område",
    "tillg-operation-omrade" = "Operation, område för område",
    "tillg-cancer"           = "Cancervårdens ledtider",
    "tillg-psykiatri"        = "Psykiatri för vuxna och barn",
    "tillg-akut"             = "Akutmottagning och ambulans",
    "tillg-ovriga"           = "Syn och sömnapné")),

  list(id = "skr-saker-vard", avsnitt = c(
    "saker-skador"       = "Skador och trycksår",
    "saker-rutiner"      = "Hygien och säker operation",
    "saker-belastning"   = "Belastningen på vårdplatserna",
    "saker-intensivvard" = "Intensivvård",
    "saker-forlossning"  = "Förlossningsvård",
    "saker-lakemedel"    = "Läkemedel hos äldre",
    "saker-antibiotika"  = "Antibiotika")),

  list(id = "skr-kunskapsbaserad", avsnitt = c(
    "kunskap-stroke"     = "Strokevård",
    "kunskap-hjarta"     = "Hjärtsjukvård",
    "kunskap-cancer"     = "Cancervård",
    "kunskap-rorelse"    = "Höft, knä och frakturer",
    "kunskap-diabetes"   = "Diabetesvård",
    "kunskap-lungor"     = "Astma och KOL",
    "kunskap-kroniska"   = "Reumatisk sjukdom, MS och njursjukdom",
    "kunskap-primarvard" = "Kontinuitet och kvalitet i primärvården",
    "kunskap-demens"     = "Demenssjukdom",
    "kunskap-palliativ"  = "Vård i livets slutskede")),

  list(id = "skr-sjukdomsforekomst", avsnitt = c(
    "sjukdom-overlevnad" = "Livslängd och åtgärdbar dödlighet",
    "sjukdom-forekomst"  = "Insjuknande i de stora sjukdomarna",
    "sjukdom-cancer"     = "Överlevnad och dödlighet i cancer",
    "sjukdom-utfall"     = "Hur det går efter vården",
    "sjukdom-graviditet" = "Graviditet och nyfödda",
    "sjukdom-primarvard" = "Diagnoser på vårdcentralerna")),

  list(id = "befolkningens-halsa", namn = "Befolkningens hälsa och levnadsvanor",
    inledning = c(
      paste0("Hälsan i befolkningen avgör till stor del hur mycket vård som behövs. Kapitlet visar hur hallänningarna ",
             "själva beskriver sin hälsa, hur många som är sjukskrivna, hur skyddet av vaccination och screening ser ut ",
             "och hur snabbt den äldsta delen av befolkningen växer."),
      paste0("Uppgifterna om hälsa och levnadsvanor kommer ur den nationella folkhälsoenkäten och är självrapporterade. ",
             "Varje värde är ett medelvärde för fyra år, så en förändring syns långsamt och två värden i följd bygger ",
             "delvis på samma svar. Ohälsotal och sjukfall kommer från Försäkringskassan, vaccinationerna från ",
             "Folkhälsomyndigheten, screeningen från Nationellt kvalitetsregister för cervixcancerprevention, tandhälsan ",
             "från Skapa och Tandhälsoregistret, och befolkningen från SCB."),
      paste0("Regionerna skiljer sig åt i ålder, utbildning och inkomster, och det påverkar hälsan mer än vad vården gör. ",
             "En hög placering är därför inte i sig ett resultat av vårdens arbete.")),
    avsnitt = c(
      "halsa-levnadsvanor" = "Hälsa och levnadsvanor",
      "halsa-sjukfall"     = "Ohälsotal och sjukfall",
      "halsa-prevention"   = "Vaccination och screening",
      "halsa-tander"       = "Tandhälsa",
      "halsa-alder"        = "Befolkningens ålder")),

  list(id = "skr-kostnader", avsnitt = c(
    "kostnad-niva"              = "Kostnadsnivå och produktivitet",
    "kostnad-kopt"              = "Vård hos andra utförare",
    "kostnad-volym"             = "Vårdtillfällen, vårdplatser och akutbesök",
    "kostnad-utskrivningsklara" = "Vårdtider och utskrivningsklara patienter",
    "kostnad-ekonomi"           = "Regionens ekonomiska ställning")),

  list(id = "personal-och-vardplatser", namn = "Personal, vårdplatser och besök",
    inledning = c(
      paste0("Vad vården kan göra bestäms av hur många som arbetar där, hur många vårdplatser som är öppna och hur besöken ",
             "är fördelade mellan sjukhus och vårdcentraler. Kapitlet är underlag för att läsa de andra kapitlen: långa köer, ",
             "överbeläggningar och kostnader hänger ihop med vilka resurser som finns."),
      paste0("De flesta måtten beskriver storlek och saknar målriktning. Fler vårdplatser är inte självklart bättre, och en ",
             "region med hög andel privata utförare får färre egna anställda utan att bemanningen i vården är lägre. ",
             "Personalstatistiken räknar bara regionens egna anställda, vilket är viktigt att komma ihåg för Halland, ",
             "där en stor del av primärvården drivs privat."),
      paste0("Personal, vårdplatser och besök kommer ur SKR:s öppna statistik, vårddagar och operationer ur patientregistret ",
             "hos Socialstyrelsen. Uppgifterna om operationer är åldersstandardiserade, så att regioner med olika ",
             "åldersfördelning går att jämföra.")),
    avsnitt = c(
      "resurs-personal"    = "Anställda i vården",
      "resurs-arbetsmiljo" = "Sjukfrånvaro, rörlighet och hyrpersonal",
      "resurs-vardplatser" = "Vårdplatser och vårddagar",
      "resurs-besok"       = "Besök och vårdcentraler",
      "resurs-operationer" = "Hur ofta olika operationer görs"))
)

#' Kapitlen med namn och inledning, SKR-kapitlens ur config.R. Avbryter om ett
#' avsnitt i config.R eller katalog.R saknar plats, så att inga mått försvinner tyst.
rapportens_kapitel <- function() {
  kapitel <- lapply(RAPPORT_KAPITEL, function(kap) {
    egen <- Find(function(x) x$id == kap$id, kolada_tema$kapitel)
    if (is.null(egen)) return(c(kap, list(skr = FALSE)))
    list(id = kap$id, namn = egen$namn, inledning = egen$inledning, avsnitt = kap$avsnitt, skr = TRUE)
  })
  finns <- unlist(lapply(kapitel, function(k) paste(k$id, names(k$avsnitt))))
  behovs <- c(
    unlist(lapply(kolada_tema$kapitel, function(k) paste(k$id, vapply(k$delar, function(d) d$id, "")))),
    unlist(lapply(names(OPPEN_KAPITEL), function(id) paste(id, vapply(OPPEN_KAPITEL[[id]], function(a) a$id, "")))))
  utan <- setdiff(behovs, finns)
  if (length(utan)) stop("Avsnitt utan plats i indelningen: ", paste(utan, collapse = ", "), call. = FALSE)
  kapitel
}
