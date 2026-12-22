# oppen-resurser.R, öppna data om personal, vårdplatser, produktion, ekonomi, läkemedel och ambulans
#
# Hämtar 21 regioner och riket från Kolada, SKR, Socialstyrelsen och
# Folkhälsomyndigheten och lägger serierna i en lång tabell. Råsvaren sparas i
# data/raw/oppen/ så att en avbruten körning kan fortsätta. Radera filerna för
# en ny hämtning. Mappen data/raw/ är gitignorerad.
#
# Resultat: data/oppen/resurser.rds och data/oppen/resurser-meta.rds
# Körs från projektroten. Behov (sjuklighet, befolkning, vaccination) hämtas i
# oppen-behov.R. Vården i siffror hämtas i varden-i-siffror.R.

suppressPackageStartupMessages({
  library(httr)
  library(jsonlite)
  library(dplyr)
  library(tidyr)
})

RA     <- "data/raw/oppen"
UT     <- "data/oppen"
AGENT  <- user_agent("Mozilla/5.0 (compatible; open-data)")
FRAN   <- 2010L
KOLADA <- "https://api.kolada.se/v3/data/kpi/"
SKR    <- "https://skr.se/download/"
SKRCSV <- "https://catalog.skl.se/store/1/resource/"
SOS    <- "https://dataanalys.socialstyrelsen.se"
FOHM   <- "https://fohm-app.folkhalsomyndigheten.se/Folkhalsodata/api/v1/sv/A_Folkhalsodata/"
dir.create(RA, recursive = TRUE, showWarnings = FALSE)
dir.create(UT, recursive = TRUE, showWarnings = FALSE)
options(timeout = 300, scipen = 100)

# Regionens namn i källorna och Koladas kod
REGION <- c(
  "0001" = "Stoc?kh?olm", "0003" = "Uppsala", "0004" = "Sörmland|Södermanland", "0005" = "Östergötland",
  "0006" = "Jönköping", "0007" = "Kronoberg", "0008" = "Kalmar", "0009" = "Gotland", "0010" = "Blekinge",
  "0012" = "Skåne", "0013" = "Halland", "0014" = "Västra", "0017" = "Värmland", "0018" = "Örebro",
  "0019" = "Västmanland", "0020" = "Dalarna", "0021" = "Gävleborg", "0022" = "Västernorrland",
  "0023" = "Jämtland|Härjedalen", "0024" = "Västerbotten", "0025" = "Norrbotten",
  "0000" = "Riket|Sverige|Totalsumma|Totalt")

region_id <- function(namn) {
  ut <- rep(NA_character_, length(namn))
  for (id in names(REGION)) ut[is.na(ut) & grepl(REGION[[id]], namn)] <- id
  ut
}

# ---- Hämtning ----------------------------------------------------------------

# Ett anrop i taget med upp till fyra försök. Det som redan är hämtat ligger kvar.
anrop <- function(url, kropp = NULL, ...) {
  for (forsok in 1:4) {
    Sys.sleep(0.6)
    svar <- tryCatch({
      s <- if (is.null(kropp)) GET(url, AGENT, timeout(240), ...) else
        POST(url, AGENT, timeout(240), body = kropp, encode = "raw", content_type_json(), ...)
      if (status_code(s) != 200) stop("status ", status_code(s))
      content(s, "raw")
    }, error = function(e) { Sys.sleep(4 * forsok); NULL })
    if (!is.null(svar)) return(svar)
  }
  stop("Hämtningen misslyckades fyra gånger, ", url)
}

som_text <- function(r) { x <- rawToChar(r); Encoding(x) <- "UTF-8"; x }

# Filen hämtas en gång och läses sedan från data/raw/oppen
rafil <- function(namn, url, kropp = NULL) {
  f <- file.path(RA, namn)
  if (!file.exists(f)) writeBin(anrop(url, kropp), f)
  f
}

kolada <- function(kpi) {
  f <- file.path(RA, paste0("kolada_", kpi, ".rds"))
  if (!file.exists(f)) {
    j <- fromJSON(som_text(anrop(paste0(KOLADA, kpi, "/municipality/", paste(names(REGION), collapse = ","), "?per_page=5000"))))$values
    total <- function(x) { v <- x$value[x$gender == "T"]; if (length(v)) as.numeric(v[1]) else NA_real_ }
    saveRDS(tibble(kpi = kpi, region_id = j$municipality, ar = as.integer(j$period), varde = vapply(j$values, total, 0)), f)
  }
  readRDS(f) |> filter(!is.na(varde), ar >= FRAN) |> select(region_id, ar, varde)
}

# Socialstyrelsens analysverktyg: tavlans tabell hämtas med tavlans egna filter
sos <- function(tavla, id) {
  f <- file.path(RA, paste0("sos_", tavla, ".json"))
  if (!file.exists(f)) {
    alla <- fromJSON(som_text(anrop(paste0(SOS, "/api/v1/dashboard/", tavla, "/charts"))), simplifyVector = FALSE)$result
    form <- Filter(function(d) as.integer(d$id) == id, alla)[[1]]$form_data
    filter <- Filter(function(d) identical(d$expressionType, "SIMPLE") && !is.null(d$subject) && !identical(d$operator, "TEMPORAL_RANGE"), form$adhoc_filters)
    sql <- Filter(function(d) identical(d$expressionType, "SQL"), form$adhoc_filters)
    kalla <- strsplit(form$datasource, "__")[[1]]
    fraga <- list(filters = lapply(filter, function(d) list(col = d$subject, op = d$operator, val = d$comparator)),
                  extras = list(where = paste(vapply(sql, function(d) paste0("(", d$sqlExpression, ")"), ""), collapse = " AND "), having = ""),
                  columns = form$all_columns, metrics = NULL, row_limit = 50000, orderby = list())
    kropp <- toJSON(list(datasource = list(id = as.integer(kalla[1]), type = kalla[2]), force = FALSE, queries = list(fraga),
                         form_data = form, result_format = "json", result_type = "full"), auto_unbox = TRUE, null = "null")
    writeBin(anrop(paste0(SOS, "/api/v1/chart/data"), kropp, add_headers(Referer = SOS)), f)
  }
  d <- as_tibble(fromJSON(f)$result$data[[1]])
  names(d) <- trimws(names(d))
  d
}

# ---- Resultattabell och metadata ----------------------------------------------

data <- list()
meta <- list()

# Lägger ett mått i tabellen. ra är råfilen som avgör hämtningsdatum.
lagg <- function(matt, d, namn, enhet, enhetstext, decimaler, riktning, definition, kalla, huvudman, url, ra, upplosning = "ar") {
  if (!"n" %in% names(d)) d$n <- NA_real_
  if (!"period" %in% names(d)) d$period <- as.Date(sprintf("%d-01-01", as.integer(d$ar)))
  data[[matt]] <<- d |> filter(!is.na(varde), !is.na(region_id)) |>
    transmute(matt = matt, region_id, period, upplosning = upplosning, varde = as.numeric(varde), n = as.numeric(n))
  meta[[matt]] <<- tibble(matt = matt, namn = namn, enhet = enhet, enhetstext = enhetstext, decimaler = as.integer(decimaler), riktning = riktning,
    definition = definition, kalla = kalla, huvudman = huvudman, url = url, hamtad = as.Date(file.mtime(file.path(RA, ra))))
}

pop <- kolada("N01951") |> rename(inv = varde)

# Tal per invånare. d har region_id, ar och antal. Riket är de redovisande
# regionernas summa delad med samma regioners befolkning.
per_inv <- function(d, per = 1000) {
  r <- d |> filter(region_id != "0000") |> group_by(region_id, ar) |> summarise(antal = sum(antal), .groups = "drop") |>
    inner_join(pop, by = c("region_id", "ar"))
  bind_rows(r, r |> group_by(ar) |> summarise(region_id = "0000", antal = sum(antal), inv = sum(inv))) |>
    transmute(region_id, ar, varde = per * antal/inv, n = inv)
}

# Riket som befolkningsvägt medelvärde av de regioner som har ett värde
med_riket <- function(d) {
  r <- d |> filter(region_id != "0000") |> inner_join(pop, by = c("region_id", "ar"))
  bind_rows(r, r |> group_by(ar) |> summarise(region_id = "0000", varde = weighted.mean(varde, inv), inv = sum(inv))) |>
    transmute(region_id, ar, varde, n = inv)
}

INV   <- "per 1 000 invånare"
BAK   <- "Riket är de redovisande regionernas summa delad med samma regioners befolkning."
BORTA <- "För 2025 saknas Gävleborg, Västerbotten och Västernorrland."

# ---- 1. Personal ---------------------------------------------------------------

# Kolada, mått som tas rakt av
rakt <- function(matt, kpi, namn, enhet, enhetstext, decimaler, riktning, huvudman, definition, stryk = NULL) {
  d <- kolada(kpi)
  if (!is.null(stryk)) d <- stryk(d)
  lagg(matt, d, namn, enhet, enhetstext, decimaler, riktning, definition, paste0("Kolada ", kpi, " (", huvudman, ")"), huvudman,
       paste0(KOLADA, kpi, "/municipality/0013"), paste0("kolada_", kpi, ".rds"))
}
utan_nollor <- function(d) d |> filter(varde != 0)

rakt("sjukfranvaro", "N60030", "Sjukfrånvaro", "procent", "av ordinarie arbetstid", 1, "lag", "SKR",
     "Den totala sjukfrånvarotiden under året som andel av den tillgängliga ordinarie arbetstiden, regionens anställda.")
rakt("sjukfranvaro-lang", "N60031", "Sjukfrånvaro längre än 59 dagar", "procent", "av all sjukfrånvaro", 1, "lag", "SKR",
     "Sjukfrånvaro mer än 59 dagar som andel av regionens totala sjukfrånvaro under året.")
rakt("personal-avgangna", "N60084", "Anställda som slutat", "procent", "av tillsvidareanställda året före", 1, "lag", "SKR",
     "Tillsvidareanställda i november året före som inte är tillsvidareanställda i regionen i november, som andel av antalet året före. Månadsavlönade i hela regionen.")
rakt("personal-nyanstallda", "N60083", "Nya anställda", "procent", "av tillsvidareanställda året före", 1, "neutral", "SKR",
     "Tillsvidareanställda i november som inte var det året före, som andel av antalet året före. Månadsavlönade i hela regionen.")

# Antal i Kolada som delas med befolkningen. Flera nyckeltal summeras.
per_invanare <- function(matt, kpi, namn, decimaler, definition) {
  d <- bind_rows(lapply(kpi, kolada)) |> group_by(region_id, ar) |> filter(n() == length(kpi)) |> summarise(antal = sum(varde), .groups = "drop") |>
    inner_join(pop, by = c("region_id", "ar")) |> transmute(region_id, ar, varde = 1000 * antal/inv, n = inv)
  lagg(matt, d, namn, "antal", INV, decimaler, "neutral", paste(definition, "Privata vårdgivares personal ingår inte. Delat med befolkningen den 31 december."),
       paste0("Kolada ", paste(c(kpi, "N01951"), collapse = " och "), " (SKR, SCB)"), "SKR", paste0(KOLADA, kpi[1], "/municipality/0013"), paste0("kolada_", kpi[1], ".rds"))
}
per_invanare("manadsavlonade", "N60026", "Månadsavlönade i regionen", 1, "Månadsavlönade anställda i regionen i november, alla verksamheter.")
per_invanare("arsarbetare", "N60065", "Årsarbetare i regionen", 1, "Årsarbetare anställda av regionen, alla verksamheter.")
per_invanare("arsarbetare-lakare", c("N70034", "N70024"), "Läkare", 2, "Årsarbetare, regionanställda läkare med och utan specialistkompetens.")
per_invanare("arsarbetare-specialistlakare", "N70034", "Specialistläkare", 2, "Årsarbetare, regionanställda läkare med specialistkompetens.")
per_invanare("arsarbetare-sjukskoterskor", "N70031", "Sjuksköterskor", 2, "Årsarbetare, regionanställda sjuksköterskor.")
per_invanare("arsarbetare-underskoterskor", "N70035", "Undersköterskor och skötare", 2, "Årsarbetare, regionanställda undersköterskor och skötare.")

# Hyrpersonal: SKR publicerar tabellen i pdf-rapporter, en för helåret och en för första halvåret
HYR <- c(
  "2020"   = "18.1bd4a187199a31bc44792f02/1759833368633/Bemanningstrend_i_halso_och_sjukvarden_helar_2020.pdf",
  "2021"   = "18.1bd4a187199a31bc44792ce8/1759833327328/Kostnader-for-inhyrd-personal-i-halso-och-sjukvarden_2021.pdf",
  "2022"   = "18.1bd4a187199a31bc44792ce6/1759833278808/Kostnader_for_inhyrd_personal_i_halso_och_sjukvarden_helar_2022.pdf",
  "2023"   = "18.1bd4a187199a31bc44792ce5/1759833259383/Kostnader-for-inhyrd-personal-halso-och-sjukvarden-2023-240307.pdf",
  "2024"   = "18.1bd4a187199a31bc44792cd9/1759833220818/Kostnad-inhyrd-personal-helar-2024_SKR.pdf",
  "2025"   = "18.2036519719cbdeeaf5788075/1773067906560/Bemanningstrend-helarssammanstallning.2025.pdf",
  "2021h1" = "18.1bd4a187199a31bc44792dca/1759833345352/Kostnader-inhyrd-personal-halso-och-sjukvard-halvar1-2021.pdf",
  "2022h1" = "18.1bd4a187199a31bc44792ce7/1759833297930/Kostnader-for-inhyrd-personal-i%20halso-och-sjukvarden_halvar1_2022.pdf",
  "2023h1" = "18.1bd4a187199a31bc44792cda/1759833239489/Kostnader-for-inhyrd-personal-i-halso-och-sjukvard-halvar-1-2023.pdf",
  "2024h1" = "18.1bd4a187199a31bc44792ccc/1759833202237/Bemanningstrend-Halvar-1-2024.pdf",
  "2025h1" = "18.1bd4a187199a31bc44792b20/1759833022679/Halv%C3%A5r%201%202025%20tillg%C3%A4nglighetsanpassad.pdf",
  "2026h1" = "18.3ab15c21a0adc92ba21ee9c/1789722742850/Kostnad%20inhyrd%20personal_Halv%C3%A5r%201%202026.pdf")

# Andelen är sista procenttalet på regionens rad. En tabell slutar med totalraden.
# Namn som bryts över två rader känns igen på den rad där siffrorna står.
hyr_tabeller <- function(rader, antal) {
  ut <- list()
  nu <- c()
  for (r in rader) {
    id <- if (grepl("Götaland", r) && !grepl("Öster", r)) "0014" else region_id(r)
    p <- regmatches(r, gregexpr("[0-9]+(,[0-9]+)?(?= ?%)", r, perl = TRUE))[[1]]
    if (is.na(id) || !length(p)) next
    if (id == "0000" && length(nu) < 12) next
    nu[id] <- as.numeric(sub(",", ".", p[length(p)]))
    if (id == "0000") { ut[[length(ut) + 1]] <- nu; nu <- c() }
    if (length(ut) == antal) break
  }
  ut
}
hyr <- bind_rows(lapply(names(HYR), function(k) {
  f <- rafil(paste0("hyr_", k, ".pdf"), paste0(SKR, HYR[[k]]))
  rader <- unlist(strsplit(suppressMessages(pdftools::pdf_text(f)), "\n"))
  # Rapporten 2026 har brutna rader i båda tabellerna, men inte för samma regioner
  t <- hyr_tabeller(rader, if (k == "2026h1") 2 else 1)
  v <- t[[1]]
  if (length(t) > 1) v <- c(v, t[[2]][setdiff(names(t[[2]]), names(v))])
  if (k == "2024h1") v["0006"] <- 3   # Jönköpings siffror står på en egen rad i pdf-filen
  tibble(region_id = names(v), ar = as.integer(substr(k, 1, 4)), halvar = grepl("h1", k), varde = unname(v))
}))
HYRDEF <- "Regionens kostnad för inhyrd personal i hälso- och sjukvården som andel av kostnaden för egen personal."
lagg("hyrpersonal", hyr |> filter(!halvar), "Hyrpersonal", "procent", "av kostnaden för egen personal", 1, "lag",
     paste(HYRDEF, "Helår. SKR redovisade 2022 till 2024 i hela procent."), "SKR, Kostnader för inhyrd personal (pdf)", "SKR", paste0(SKR, HYR[["2025"]]), "hyr_2025.pdf")
lagg("hyrpersonal-halvar1", hyr |> filter(halvar), "Hyrpersonal, första halvåret", "procent", "av kostnaden för egen personal", 1, "lag",
     paste(HYRDEF, "Första halvåret varje år, perioden anges som 1 januari. SKR redovisade 2023 till 2025 i hela procent, så 0 betyder under en halv procent."),
     "SKR, Kostnader för inhyrd personal (pdf)", "SKR", paste0(SKR, HYR[["2026h1"]]), "hyr_2026h1.pdf")

# ---- 2. Vårdplatser -------------------------------------------------------------

# Nollor 2025 är regioner som inte har rapporterat. Riket räknas om på dem som har det.
som <- kolada("N72816") |> filter(varde > 0)
psy <- kolada("N74810") |> filter(varde > 0)
pri <- kolada("N71816") |> rename(pri = varde)
VPL <- paste("Vårdplatser som är öppna och bemannade, årsmedeltal, per 1 000 invånare den 31 december.", "Riket är ett befolkningsvägt medelvärde. För 2025 saknas Gävleborg och Västernorrland.")
lagg("vardplatser", som |> inner_join(psy |> rename(psy = varde), by = c("region_id", "ar")) |> left_join(pri, by = c("region_id", "ar")) |>
       mutate(varde = varde + psy + coalesce(pri, 0)) |> select(region_id, ar, varde) |> med_riket(),
     "Disponibla vårdplatser", "antal", INV, 2, "neutral", paste(VPL, "Summan av somatik, psykiatri och sluten primärvård."),
     "Kolada N72816, N74810 och N71816 (SKR)", "SKR", paste0(KOLADA, "N72816/municipality/0013"), "kolada_N72816.rds")
lagg("vardplatser-somatik", med_riket(som), "Disponibla vårdplatser i somatisk vård", "antal", INV, 2, "neutral", VPL,
     "Kolada N72816 (SKR)", "SKR", paste0(KOLADA, "N72816/municipality/0013"), "kolada_N72816.rds")
lagg("vardplatser-psykiatri", med_riket(psy), "Disponibla vårdplatser i psykiatrisk vård", "antal", INV, 2, "neutral", VPL,
     "Kolada N74810 (SKR)", "SKR", paste0(KOLADA, "N74810/municipality/0013"), "kolada_N74810.rds")

# Beläggning: Kolada har inget riksvärde efter 2023. Det räknas då ur regionernas
# värden, vägda med antalet vårdplatser (ger Koladas riksvärde 2020 till 2023 på 0,2 när).
bel <- kolada("N72826")
bel_riket <- bel |> filter(region_id != "0000", !ar %in% ar[region_id == "0000"]) |> inner_join(som |> rename(som = varde), by = c("region_id", "ar")) |>
  inner_join(psy |> rename(psy = varde), by = c("region_id", "ar")) |> inner_join(pop, by = c("region_id", "ar")) |>
  group_by(ar) |> summarise(region_id = "0000", varde = weighted.mean(varde, (som + psy) * inv))
lagg("belaggning", bind_rows(bel, bel_riket), "Beläggning på vårdplatserna", "procent", "av disponibla vårdplatser", 1, "lag",
     "Sammanlagd vårdtid i dagar i förhållande till antalet disponibla vårdplatser gånger 365. Vårdtiden räknas som utskrivningsdatum minus inskrivningsdatum, därför kan värdet bli över 100. Riket från 2024 är ett medelvärde av regionerna vägt med antalet vårdplatser.",
     "Kolada N72826 (Socialstyrelsen, SKR)", "Socialstyrelsen", paste0(KOLADA, "N72826/municipality/0013"), "kolada_N72826.rds")
rakt("medelvardtid", "N70832", "Medelvårdtid", "dagar", "per vårdtillfälle", 1, "neutral", "Socialstyrelsen",
     "Summa vårdtid delad med summa vårdtillfällen för regionens befolkning, oavsett var vården har getts.")

# Socialstyrelsens riktvärden, överbeläggningar och utlokaliseringar
rv_url <- "https://socialstyrelsen.se/contentassets/ce320f335d96434b8d8677cc17afc6a1/region-halland-analys-av-riktvarden-och-malsatta-matt-2026.pdf"
rv <- unlist(strsplit(suppressMessages(pdftools::pdf_text(rafil("sos_riktvarden_2026.pdf", rv_url))), "\n"))
tal <- function(x) as.numeric(gsub("[^0-9.-]", "", sub(",", ".", x)))
bilaga <- function(nr) {
  start <- grep(paste0("^[[:space:]]*Bilaga ", nr, "[^0-9]"), rv)
  slut <- grep(paste0("^[[:space:]]*Bilaga ", nr + 1, "[^0-9]"), rv)
  start <- start[start > 1000]
  r <- rv[start[1]:(slut[slut > start[1]][1] - 1)]
  strsplit(trimws(r[!is.na(region_id(r)) & !grepl("Källa", r)]), "[[:space:]]{2,}")
}
b7 <- Filter(function(x) length(x) == 4, bilaga(7))
lagg("vardplatser-riktvarde", tibble(region_id = region_id(vapply(b7, `[`, "", 1)), ar = 2025L, varde = tal(vapply(b7, `[`, "", 4)), n = tal(vapply(b7, `[`, "", 2))),
     "Vårdplatser som saknas mot riktvärdet", "procent", "av disponibla vårdplatser", 1, "lag",
     "Skillnaden mellan Socialstyrelsens riktvärde på kort sikt för 2026 och antalet disponibla vårdplatser 2025. Ett positivt tal betyder att regionen har färre vårdplatser än riktvärdet. Psykiatrisk vård ingår inte.",
     "Socialstyrelsen, Analys av riktvärden och målsatta mått 2026, bilaga 7", "Socialstyrelsen", rv_url, "sos_riktvarden_2026.pdf")

# Serien till 2024 kommer ur analysverktyget, 2025 ur rapportens bilaga (två regioner per rad)
sos_ar <- function(d) {
  names(d)[1:4] <- c("namn", "ar", "enhet", "varde")
  d |> transmute(region_id = region_id(enhet), ar = as.integer(ar), varde = as.numeric(varde)) |> filter(!is.na(varde), ar >= FRAN)
}
sista_ar <- function(nr) bind_rows(lapply(bilaga(nr), function(x) tibble(region_id = region_id(x[c(1, 5)]), ar = 2025L, varde = tal(x[c(4, 8)])))) |> filter(!is.na(region_id), !is.na(varde))
for (m in list(c("overbelaggningar", "PS20_overbelaggningar_sv", "1864", "10", "Överbeläggningar", "Inskrivna patienter på en vårdplats som inte uppfyller kraven på en disponibel vårdplats"),
               c("utlokaliseringar", "PS4_utlokalisering_sv", "1876", "11", "Utlokaliserade patienter", "Inskrivna patienter som vårdas på en annan enhet än den som har det medicinska ansvaret")))
  lagg(m[1], bind_rows(sos_ar(sos(m[2], as.integer(m[3]))), sista_ar(as.integer(m[4]))), m[5], "antal", "per 100 disponibla vårdplatser", 1, "lag",
       paste0(m[6], ", genomsnitt per dag under året i somatisk slutenvård. 2025 ur Socialstyrelsens rapport om riktvärden, en decimal."),
       "Socialstyrelsens analysverktyg och Analys av riktvärden 2026 (SKR:s väntetidsstatistik)", "SKR", paste0(SOS, "/superset/dashboard/", m[2], "/"), paste0("sos_", m[2], ".json"))

# ---- 3. Produktion ----------------------------------------------------------------

# Kontakter i regionens vård, egen och privat regi. Kolada visar samma tal, men bara från 2015.
las_csv <- function(namn, nr) read.csv(rafil(namn, paste0(SKRCSV, nr)), fileEncoding = "UTF-8-BOM", check.names = FALSE, colClasses = "character")
k <- las_csv("skr_kontakter.csv", 394)
names(k) <- c("drift", "omrade", "verksamhet", "yrke", "slag", "ar", "region", "antal")
k <- k |> filter(omrade != "Omrade") |> mutate(antal = as.numeric(antal), ar = as.integer(ar), region_id = region_id(region), lakare = yrke == "Läkare") |> filter(ar >= FRAN)
DISTANS <- c("Videokontakt", "Telefonkontakt", "Skriftlig kontakt", "Ospecificerad distanskontakt")
besok <- k |> filter(!slag %in% DISTANS)
OMR <- c("primarvard" = "Primärvård", "somatik" = "Specialiserad somatisk vård", "psykiatri" = "Specialiserad psykiatrisk vård")
OMRTXT <- c("primarvard" = " i primärvården", "somatik" = " i somatisk specialistvård", "psykiatri" = " i psykiatrisk specialistvård")
skr_kontakt <- function(matt, d, namn, decimaler, definition, enhet = "antal", enhetstext = INV)
  lagg(matt, d, namn, enhet, enhetstext, decimaler, "neutral", paste(definition, BORTA), "SKR, Verksamhetsstatistik, vårdkontakter", "SKR", paste0(SKRCSV, 394), "skr_kontakter.csv")
BESOK <- "Besök där patienten möter personal, i offentlig och privat regi med offentlig finansiering, även hembesök och dagsjukvård. Räknas i den region där vården ges."
skr_kontakt("lakarbesok", per_inv(besok |> filter(lakare)), "Läkarbesök", 0, paste(BESOK, BAK))
skr_kontakt("ovriga-besok", per_inv(besok |> filter(!lakare)), "Besök hos annan personal än läkare", 0, paste(BESOK, BAK))
for (o in names(OMR)) {
  d <- besok |> filter(omrade == OMR[[o]])
  skr_kontakt(paste0("lakarbesok-", o), per_inv(d |> filter(lakare)), paste0("Läkarbesök", OMRTXT[[o]]), 0, paste(BESOK, BAK))
  skr_kontakt(paste0("ovriga-besok-", o), per_inv(d |> filter(!lakare)), paste0("Besök hos annan personal än läkare", OMRTXT[[o]]), 0, paste(BESOK, BAK))
}

# Andelen i privat regi, riket ur de redovisande regionernas summor
andel <- function(d) {
  r <- d |> group_by(region_id, ar) |> summarise(del = sum(antal[privat]), n = sum(antal), .groups = "drop")
  bind_rows(r, r |> group_by(ar) |> summarise(region_id = "0000", del = sum(del), n = sum(n))) |> transmute(region_id, ar, varde = 100 * del/n, n)
}
skr_kontakt("lakarbesok-primarvard-privat", andel(besok |> filter(omrade == "Primärvård", lakare) |> mutate(privat = drift == "Privat")),
            "Primärvårdens läkarbesök hos privata vårdgivare", 1, "Läkarbesök i primärvården hos privata vårdgivare med offentlig finansiering som andel av alla läkarbesök i primärvården, även mödra- och barnhälsovård.", "procent", "av läkarbesöken i primärvården")

# Kontakter på distans delas upp på slag först från 2021
fjarr <- k |> filter(slag %in% DISTANS, ar >= 2021)
VIDEO <- "Vårdkontakter via video i offentlig och privat regi med offentlig finansiering. Räknas i den region som redovisar kontakten. Värmland saknas 2021."
skr_kontakt("videokontakter", per_inv(fjarr |> filter(slag == "Videokontakt")), "Videokontakter", 0, paste(VIDEO, BAK))
skr_kontakt("videokontakter-primarvard", per_inv(fjarr |> filter(slag == "Videokontakt", omrade == "Primärvård")), "Videokontakter i primärvården", 0, paste(VIDEO, BAK))
skr_kontakt("distanskontakter", per_inv(fjarr), "Kontakter på distans", 0,
            paste("Vårdkontakter via telefon, video och skrift samt ospecificerad distanskontakt. Nivåerna skiljer sig mer än trettio gånger mellan regionerna, vilket talar för att de registreras olika.", BAK))

# Vårdcentraler: en fil till och med 2022 och en från 2023
v <- bind_rows(las_csv("skr_vardcentraler_2022.csv", 406) |> setNames(c("drift", "ar", "region", "storlek", "antal")),
               las_csv("skr_vardcentraler.csv", 402) |> setNames(c("drift", "ar", "region", "storlek", "antal"))) |>
  mutate(antal = suppressWarnings(as.numeric(antal)), ar = as.integer(ar), region_id = region_id(region), privat = drift == "Privat") |>
  # Jämtland Härjedalen 2023 har dubbla rader i källan (55 mot 28 och 29 åren intill)
  filter(!is.na(antal), ar >= FRAN, !(region_id == "0023" & ar == 2023))
VC <- "Vårdcentraler i offentlig och privat regi med avtal med regionen. Gävleborg och Västernorrland saknas 2025 och Jämtland Härjedalen 2023."
lagg("vardcentraler", per_inv(v, 100000), "Vårdcentraler", "antal", "per 100 000 invånare", 1, "neutral", paste(VC, BAK),
     "SKR, Verksamhetsstatistik, vårdcentraler", "SKR", paste0(SKRCSV, 402), "skr_vardcentraler.csv")
lagg("vardcentraler-privata", andel(v), "Vårdcentraler i privat regi", "procent", "av vårdcentralerna", 1, "neutral", VC,
     "SKR, Verksamhetsstatistik, vårdcentraler", "SKR", paste0(SKRCSV, 402), "skr_vardcentraler.csv")

rakt("vardtillfallen-somatik", "N72802", "Vårdtillfällen i somatisk slutenvård", "antal", "per 100 000 invånare", 0, "neutral", "Socialstyrelsen",
     "Vårdtillfällen i specialiserad somatisk slutenvård efter patientens hemregion, per 100 000 invånare den 31 december.")
rakt("vardtillfallen-psykiatri", "N74802", "Vårdtillfällen i psykiatrisk slutenvård", "antal", "per 100 000 invånare", 0, "neutral", "Socialstyrelsen",
     "Vårdtillfällen i psykiatrisk slutenvård per 100 000 invånare den 31 december.")

# ---- 4. Ekonomi --------------------------------------------------------------------

NETTO <- "Bruttokostnad minus bruttointäkt, per invånare den 31 december."
rakt("nettokostnad", "N70061", "Nettokostnad för hälso- och sjukvård", "kronor", "per invånare", 0, "neutral", "SCB", paste(NETTO, "Läkemedel inom förmånen och tandvård ingår."))
rakt("nettokostnad-primarvard", "N71019", "Nettokostnad för primärvård", "kronor", "per invånare", 0, "neutral", "SCB", paste(NETTO, "Läkemedel inom förmånen ingår inte."))
rakt("nettokostnad-somatik", "N72009", "Nettokostnad för somatisk specialistvård", "kronor", "per invånare", 0, "neutral", "SCB", paste(NETTO, "Läkemedel inom förmånen ingår inte."))
rakt("nettokostnad-psykiatri", "N74008", "Nettokostnad för psykiatrisk specialistvård", "kronor", "per invånare", 0, "neutral", "SCB", paste(NETTO, "Läkemedel inom förmånen ingår inte."))
rakt("nettokostnad-lakemedel", "N70001", "Nettokostnad för läkemedel inom förmånen", "kronor", "per invånare", 0, "neutral", "SCB", paste(NETTO, "Läkemedel inom läkemedelsförmånen i öppen vård."))
rakt("resultat", "N63016", "Årets resultat", "procent", "av skatteintäkter och generella statsbidrag", 1, "hog", "SCB",
     "Resultat efter extraordinära poster delat med summan av skatteintäkter och generella statsbidrag.", utan_nollor)
KOP <- "Regionens köp av verksamhet från andra utförare som andel av nettokostnaden utan läkemedel inom förmånen. Nollor i källan (Gotland) är borttagna."
rakt("kopt-vard", "N70049", "Köpt hälso- och sjukvård", "procent", "av nettokostnaden", 1, "neutral", "SCB", KOP, utan_nollor)
rakt("kopt-vard-primarvard", "N71029", "Köpt primärvård", "procent", "av nettokostnaden", 1, "neutral", "SCB", KOP, utan_nollor)
rakt("kopt-vard-somatik", "N72012", "Köpt somatisk specialistvård", "procent", "av nettokostnaden", 1, "neutral", "SCB", KOP, utan_nollor)
rakt("kopt-vard-psykiatri", "N74012", "Köpt psykiatrisk specialistvård", "procent", "av nettokostnaden", 1, "neutral", "SCB", KOP, utan_nollor)

# ---- 5. Läkemedel --------------------------------------------------------------------

# Antibiotika på recept per månad, Folkhälsomyndighetens PxWeb
ab_url <- paste0(FOHM, "D_Antibiotika/Forsaljning/pcvuviMan.px")
ab_meta <- fromJSON(rafil("fohm_antibiotika_meta.json", ab_url), simplifyVector = FALSE)$variables
ab_val <- function(v, varden) list(code = v$code, selection = list(filter = "item", values = as.list(varden)))
ab_fraga <- toJSON(list(query = list(ab_val(ab_meta[[1]], unlist(ab_meta[[1]]$values)), ab_val(ab_meta[[2]], "1"), ab_val(ab_meta[[3]], unlist(ab_meta[[3]]$values))),
                        response = list(format = "json-stat2")), auto_unbox = TRUE)
ab <- fromJSON(rafil("fohm_antibiotika.json", ab_url, ab_fraga), simplifyVector = FALSE)
koder <- function(v) names(sort(unlist(ab$dimension[[v]]$category$index)))
ab_dim <- unlist(ab$id)
ab_tab <- expand.grid(setNames(lapply(rev(ab_dim), koder), rev(ab_dim)), stringsAsFactors = FALSE)
ab_tab <- tibble(region = ab_tab[[ab_meta[[1]]$code]], manad = ab_tab[[ab_meta[[3]]$code]],
                 varde = vapply(ab$value, function(x) if (is.null(x)) NA_real_ else as.numeric(x), 0))
lagg("antibiotika", ab_tab |> transmute(region_id = paste0("00", region), period = as.Date(paste0(sub("M", "-", manad), "-01")), varde), "Antibiotika på recept", "antal", "recept per 1 000 invånare", 1, "lag",
     "Antal uthämtade recept på antibiotika (J01 utom metenamin) i öppenvård per 1 000 invånare och månad.", "Folkhälsomyndigheten, Folkhälsodata, antibiotikaförsäljning per månad",
     "Folkhälsomyndigheten", ab_url, "fohm_antibiotika.json", "manad")

# Läkemedelsförmånen: SKR visar kostnaden ackumulerad under året, samma månader året före bredvid.
# September och oktober 2026 har siffrorna i diagrammet. Januari till augusti är bilder, där
# staplarnas höjd läses av mot axeln.
LM <- c("01" = "18.2c7e3f0319c6ccd4d2c5e4c0/1771603196923/L%C3%A4kemedel%20januari%202026.pptx",
        "02" = "18.6edaab4d19d04aa074e92b75/1774257699581/L%C3%A4kemedel%20februari%202026.pptx",
        "03" = "18.4d3acf5419ddcc59a6eca77c/1778065108884/L%C3%A4kemedelskostnad_mars_2026.pptx",
        "04" = "18.1ead4c6319e29004ba66fc0b/1779092523000/L%C3%A4kemedel%20april%202026.pptx",
        "05" = "18.429a48b019eb4784eab98c6/1781179037897/L%C3%A4kemedel%20maj%202026.pptx",
        "06" = "18.6b571c6c19f97d8603e6c8d0/1785245831681/Lakemedel-juni-2026.pptx",
        "07" = "18.704bc9b919fd3146688ac6bc/1786451659574/L%C3%A4kemedel%20juli%202026.pptx",
        "08" = "18.185fd2821a08621ee5f17b1d/1789025791215/L%C3%A4kemedelsstatistik%20augusti%202026.pptx",
        "09" = "18.262f6d591a12f6f9bcbe199f/1792414998416/L%C3%A4kemedel%20september%202026.pptx",
        "10" = "18.20ba60e21a1ce41ad3e282a0/1794577553862/L%C3%A4kemedel%20oktober26.pptx")
# Bilderna: axelns högsta värde, rikets värde 2026 som det står i rapporten och staplarnas ordning (länskoder)
BILD <- list(
  "01" = list(max = 450,  riket = 319,  ordning = "09 13 24 25 10 17 21 04 07 18 19 20 08 06 12 05 03 23 22 01 14 00"),
  "02" = list(max = 900,  riket = 600,  ordning = "09 13 25 24 17 10 21 04 07 18 23 19 08 22 06 12 03 20 05 01 14 00"),
  "03" = list(max = 1400, riket = 933,  ordning = "09 25 13 10 17 24 04 21 23 07 18 22 19 08 06 03 20 12 05 01 14 00"),
  "04" = list(max = 1800, riket = 1243, ordning = "09 25 13 10 17 24 04 21 22 23 18 07 19 06 08 03 12 20 05 01 14 00"),
  "05" = list(max = 2500, riket = 1546, ordning = "09 25 13 10 17 24 04 21 22 23 18 07 19 08 06 03 12 20 05 01 14 00"),
  "06" = list(max = 3000, riket = 1862, ordning = "09 25 13 10 17 04 21 24 22 23 18 07 19 03 08 06 12 20 05 01 14 00"),
  "07" = list(max = 3000, riket = 2164, ordning = "09 25 13 10 17 04 21 22 23 24 18 07 19 08 03 12 06 20 05 01 14 00"),
  "08" = list(max = 3500, riket = 2466, ordning = "09 25 13 10 17 04 21 22 18 24 23 07 19 03 08 06 12 20 05 01 14 00"))

ur_pptx <- function(f, del) {
  storlek <- utils::unzip(f, list = TRUE)
  kon <- unz(f, del, "rb")
  on.exit(close(kon))
  readBin(kon, "raw", storlek$Length[storlek$Name == del])
}
lm_fil <- function(m) rafil(paste0("lakemedel_2026_", m, ".pptx"), paste0(SKR, LM[[m]]))

# Diagrammets egna siffror
lm_diagram <- function(m) {
  f <- lm_fil(m)
  nod <- function(x, ...) xml2::xml_text(xml2::xml_find_all(x, paste0(".", paste0("//*[local-name()='", c(...), "']", collapse = ""))))
  for (del in grep("charts/chart[0-9]+[.]xml$", utils::unzip(f, list = TRUE)$Name, value = TRUE)) {
    serier <- xml2::xml_find_all(xml2::read_xml(ur_pptx(f, del)), "//*[local-name()='ser']")
    namn <- vapply(serier, function(s) nod(s, "tx", "v")[1], "")
    if (!any(grepl("^År 2025", namn)) || length(nod(serier[[1]], "cat", "pt", "v")) != 22) next
    return(bind_rows(lapply(serier, function(s) tibble(region_id = region_id(nod(s, "cat", "pt", "v")), ar = as.integer(substr(nod(s, "tx", "v")[1], 4, 7)),
                                                       manad = as.integer(m), ack = as.numeric(nod(s, "val", "pt", "v"))))))
  }
  stop("Inget diagram i presentationen för månad ", m)
}

# Staplarna i bilden på sidan 5. Axeln går mellan raderna 90 och 690 (134 och 1034 i de stora bilderna).
lm_bild <- function(m) {
  f <- lm_fil(m)
  rel <- som_text(ur_pptx(f, "ppt/slides/_rels/slide5.xml.rels"))
  p <- png::readPNG(ur_pptx(f, paste0("ppt/media/", regmatches(rel, regexpr("image[0-9]+[.]png", rel)))))
  stor <- nrow(p) > 1000
  topp <- if (stor) 134 else 90
  noll <- if (stor) 1034 else 690
  ram <- if (stor) 1.7 else 1.1      # från stapelns fyllning upp till mitten av dess svarta ram
  hojder <- function(rgb) {
    m <- (abs(p[, , 1] - rgb[1]) < 0.12 & abs(p[, , 2] - rgb[2]) < 0.12 & abs(p[, , 3] - rgb[3]) < 0.12)[(topp + 1):(noll - 3), ]
    g <- rle(colSums(m) > 20)
    slut <- cumsum(g$lengths)
    mitt <- round(slut - g$lengths/2)[g$values & g$lengths >= 8]
    topp + apply(m[, mitt], 2, function(x) min(which(x)))
  }
  blad <- BILD[[m]]
  id <- paste0("00", strsplit(blad$ordning, " ")[[1]])
  ack <- function(y) (noll - y + ram) * blad$max/(noll - topp)
  d <- bind_rows(tibble(region_id = id, ar = 2025L, ack = ack(hojder(c(125, 42, 64)/255))), tibble(region_id = id, ar = 2026L, ack = ack(hojder(c(0, 112, 162)/255))))
  cat("  läkemedel", m, "riket avläst", round(d$ack[d$region_id == "0000" & d$ar == 2026], 1), "mot", blad$riket, "\n")
  d |> mutate(ack = ifelse(region_id == "0000" & ar == 2026, blad$riket, ack), manad = as.integer(m))
}
lm <- bind_rows(lapply(names(BILD), lm_bild), lapply(c("09", "10"), lm_diagram)) |> arrange(region_id, ar, manad) |>
  group_by(region_id, ar) |> mutate(varde = round(ack - lag(ack, default = 0))) |> ungroup()
lagg("lakemedelsforman", lm |> mutate(period = as.Date(sprintf("%d-%02d-01", ar, manad))), "Kostnad för läkemedelsförmånen", "kronor", "per invånare och månad", 0, "neutral",
     "Regionens kostnad för läkemedel inom läkemedelsförmånen per invånare, inklusive moms. SKR redovisar januari till månaden i fråga, och månaden är skillnaden mot månaden före. Till och med augusti är värdena avlästa ur SKR:s diagram med en osäkerhet på ungefär 5 kronor. November och december 2025 saknas.",
     "SKR, Läkemedelsförmånen, månadspresentationer (eHälsomyndigheten)", "SKR", "https://skr.se/vardochbehandling/lakemedel/regionernaskostnaderforlakemedel.7640.html", "lakemedel_2026_10.pptx", "manad")

# ---- 7. Ambulans ------------------------------------------------------------------------

# Samma mått hos Socialstyrelsen (till 2024, med luckor) och i Kolada (2021 och framåt, alla regioner).
# Socialstyrelsen har för få regioner före 2014.
resp <- bind_rows(sos_ar(sos("PS26_responstid_amulans", 1850L)) |> filter(ar >= 2014, ar <= 2020), kolada("U07443") |> filter(ar >= 2021, ar <= 2025))
lagg("responstid-ambulans", resp, "Responstid för ambulans vid prio 1-larm", "minuter", "median", 1, "lag",
     "Mediantid från 112-samtal till att första resurs är på plats vid larm med prioritet 1. Till och med 2020 saknas Uppsala, Västmanland och Sörmland vissa år. Riket från 2021 är medianen av regionernas värden, dessförinnan Socialstyrelsens riksvärde.",
     "Socialstyrelsens analysverktyg (2014 till 2020) och Kolada U07443 (från 2021), SOS Alarm", "SOS Alarm", paste0(KOLADA, "U07443/municipality/0013"), "kolada_U07443.rds")
rakt("nettokostnad-ambulans", "N79002", "Nettokostnad för ambulans och sjuktransporter", "kronor", "per invånare", 0, "neutral", "SCB", paste(NETTO, "Ambulans och sjuktransporter till och mellan vårdenheter."))

# ---- Sparas ------------------------------------------------------------------------------

resurser <- bind_rows(data) |> arrange(matt, region_id, period)
resurser_meta <- bind_rows(meta)
stopifnot(!anyDuplicated(resurser[c("matt", "region_id", "period")]), setequal(unique(resurser$matt), resurser_meta$matt))
saveRDS(resurser, file.path(UT, "resurser.rds"))
saveRDS(resurser_meta, file.path(UT, "resurser-meta.rds"))
cat("resurser:", nrow(resurser), "rader,", nrow(resurser_meta), "mått\n")
