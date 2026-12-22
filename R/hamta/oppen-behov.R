# oppen-behov.R, öppna data om befolkningens behov av vård
#
# Ohälsotal, sjukfall, befolkning och framskrivning, medellivslängd, självskattad
# hälsa, levnadsvanor, vaccination, screening och påverkbar slutenvård för 21
# regioner och riket. Källor: Försäkringskassan, SCB, Kolada,
# Folkhälsomyndigheten, NKCx och Socialstyrelsen. Råsvaren sparas i
# data/raw/oppen/ så att en avbruten körning kan fortsätta. Radera filerna för
# en ny hämtning. Mappen data/raw/ är gitignorerad.
#
# Resultat: data/oppen/behov.rds och data/oppen/behov-meta.rds
# Körs från projektroten. Resurser hämtas i oppen-resurser.R, där samma
# hjälpfunktioner finns.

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
SOS    <- "https://dataanalys.socialstyrelsen.se"
FOHM   <- "https://fohm-app.folkhalsomyndigheten.se/Folkhalsodata/api/v1/sv/A_Folkhalsodata/"
FOHMW  <- "https://www.folkhalsomyndigheten.se/"
FK     <- "https://www.forsakringskassan.se/api/sprstatistikrapportera/public/v1/"
SCB    <- "https://api.scb.se/OV0104/v1/doris/sv/ssd/BE/BE0401/BE0401A/BefProgRegFakN"
NKCX   <- "https://nkcx.se/templates/_rsrapport_"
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
  "0000" = "Riket|Sverige|Hela landet|enomsnitt")
LAN <- substr(setdiff(names(REGION), "0000"), 3, 4)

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

# PxWeb: tabellens värden för en variabel, och en fråga med json-stat2 som svar
px_varden <- function(namn, url, kod) {
  m <- fromJSON(rafil(paste0(namn, "_meta.json"), url), simplifyVector = FALSE)$variables
  unlist(Filter(function(v) v$code == kod, m)[[1]]$values)
}
px <- function(namn, url, urval) {
  val <- lapply(names(urval), function(v) list(code = v, selection = list(filter = "item", values = as.list(as.character(urval[[v]])))))
  fraga <- toJSON(list(query = val, response = list(format = "json-stat2")), auto_unbox = TRUE)
  j <- fromJSON(rafil(paste0(namn, ".json"), url, fraga), simplifyVector = FALSE)
  koder <- function(v) {
    ix <- j$dimension[[v]]$category$index
    if (is.null(names(ix))) unlist(ix) else names(ix)[order(unlist(ix))]
  }
  dimension <- unlist(j$id)
  d <- as_tibble(expand.grid(setNames(lapply(rev(dimension), koder), rev(dimension)), stringsAsFactors = FALSE))
  d$varde <- vapply(j$value, function(x) if (is.null(x)) NA_real_ else as.numeric(x), 0)
  d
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

pdf_rader <- function(f) unlist(strsplit(suppressMessages(pdftools::pdf_text(f)), "\n"))
tal <- function(x) as.numeric(gsub("[^0-9.]", "", sub(",", ".", x)))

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

# ---- Sjukskrivning, Försäkringskassan -------------------------------------------

# Filerna innehåller alla kommuner, län och riket per månad (omkring 18 MB styck)
fk <- function(namn, tabell, matt) {
  d <- fromJSON(rafil(namn, paste0(FK, tabell)), flatten = TRUE)
  names(d) <- sub("^dimensions[.]", "", sub("^observations[.]", "", names(d)))
  manad <- intersect(c("man", "manad"), names(d))
  as_tibble(d) |> transmute(kod = kommun_kod, ar = suppressWarnings(as.integer(ar)), man = suppressWarnings(as.integer(.data[[manad]])),
                            varde = suppressWarnings(as.numeric(.data[[matt]]))) |>
    filter(grepl("^ALL_([0-9]{2}|ALL)$", kod), !is.na(ar), !is.na(man), man >= 1, man <= 12, ar >= FRAN) |>
    transmute(region_id = ifelse(kod == "ALL_ALL", "0000", paste0("00", substr(kod, 5, 6))), period = as.Date(sprintf("%d-%02d-01", ar, man)), varde)
}
lagg("ohalsotal", fk("fk_ohalsotal.json", "ohm-ohalsotal/SJPohttal.json?kon_kod=ALL&aldersklass_kod=ALL", "oht.value"),
     "Ohälsotal", "dagar", "per försäkrad och år", 1, "lag",
     "Utbetalda dagar med sjukpenning, arbetsskadesjukpenning, rehabiliteringspenning samt sjuk- och aktivitetsersättning under tolv månader, delat med antalet försäkrade 16 till 64 år. Efter bostadsort.",
     "Försäkringskassan, Ohälsotal", "Försäkringskassan", paste0(FK, "ohm-ohalsotal/SJPohttal.json?kon_kod=ALL&aldersklass_kod=ALL"), "fk_ohalsotal.json", "manad")
lagg("pagaende-sjukfall", fk("fk_sjukfall.json", "sjp-pagaende-sjukfall-1000-alder-langd/SJPPagSjukfall1000Kommun.json?kon_kod=ALL", "antalper1000.value"),
     "Pågående sjukfall", "antal", "per 1 000 försäkrade", 1, "lag",
     "Pågående sjukfall med sjukpenning i slutet av månaden per 1 000 försäkrade. Efter bostadsort.",
     "Försäkringskassan, Pågående sjukfall", "Försäkringskassan", paste0(FK, "sjp-pagaende-sjukfall-1000-alder-langd/SJPPagSjukfall1000Kommun.json?kon_kod=ALL"), "fk_sjukfall.json", "manad")

# ---- Befolkning och framskrivning --------------------------------------------------

# Nämnaren är hela befolkningen för andelarna. För ökningarna är den antalet äldre i dag, som källan inte anger.
pop <- kolada("N01951") |> rename(n = varde)
rakt <- function(matt, kpi, namn, enhetstext, definition)
  lagg(matt, kolada(kpi) |> left_join(pop, by = c("region_id", "ar")) |> mutate(n = if (grepl("^andel", matt)) n else NA_real_), namn, "procent", enhetstext, 1, "neutral", definition,
       paste0("Kolada ", kpi, " (SCB)"), "SCB", paste0(KOLADA, kpi, "/municipality/0013"), paste0("kolada_", kpi, ".rds"))
rakt("andel-65", "N01960", "Invånare 65 år och äldre", "av befolkningen", "Invånare 65 år och äldre som andel av befolkningen den 31 december.")
rakt("andel-80", "N01813", "Invånare 80 år och äldre", "av befolkningen", "Invånare 80 år och äldre som andel av befolkningen den 31 december.")
rakt("okning-65-5ar", "N02920", "Väntad ökning av antalet 65 år och äldre på fem år", "förändring på fem år", "Förväntad förändring av antalet invånare 65 år och äldre de kommande fem åren enligt SCB:s framskrivning.")
rakt("okning-80-5ar", "N02922", "Väntad ökning av antalet 80 år och äldre på fem år", "förändring på fem år", "Förväntad förändring av antalet invånare 80 år och äldre de kommande fem åren enligt SCB:s framskrivning.")
rakt("okning-80-10ar", "N02842", "Väntad ökning av antalet 80 år och äldre på tio år", "förändring på tio år", "Förväntad förändring av antalet invånare 80 år och äldre de kommande tio åren enligt SCB:s framskrivning.")

# SCB:s framskrivning per ettårsklass, summerad till andelar. Riket är summan av länen.
ald <- c(0:99, "100+")
fram <- px("scb_framskrivning", SCB, list(Region = LAN, InrikesUtrikes = "83", Kon = c("1", "2"), Alder = ald, ContentsCode = "000005RC", Tid = 2024:2040)) |>
  mutate(region_id = paste0("00", Region), alder = as.integer(sub("[+]", "", Alder)), ar = as.integer(Tid))
fram <- bind_rows(fram, fram |> mutate(region_id = "0000")) |> group_by(region_id, ar) |>
  summarise(a65 = 100 * sum(varde[alder >= 65])/sum(varde), a80 = 100 * sum(varde[alder >= 80])/sum(varde), n = sum(varde), .groups = "drop")
for (a in c("65", "80"))
  lagg(paste0("andel-", a, "-framskrivning"), fram |> filter(ar > max(pop$ar)) |> mutate(varde = .data[[paste0("a", a)]]), paste0("Invånare ", a, " år och äldre, framskrivning"), "procent", "av befolkningen", 1, "neutral",
       paste0("SCB:s befolkningsframskrivning per region. Invånare ", a, " år och äldre som andel av den väntade befolkningen den 31 december."), "SCB, Befolkningsframskrivning per region", "SCB", SCB, "scb_framskrivning.json")

# ---- Hälsa och levnadsvanor, Folkhälsomyndigheten -------------------------------------

REG <- c("00", LAN)
ml_url <- paste0(FOHM, "A_Mo8/Halsoutfall/01Overgrip/01.03medlivs/MedlivsXReg.px")
ml <- px("fohm_medellivslangd", ml_url, list("Region" = REG, "Återstående medellivslängd" = "0", "Kön" = "1+2", "År" = FRAN:2025))
lagg("medellivslangd", ml |> transmute(region_id = paste0("00", Region), ar = as.integer(.data[["År"]]), varde), "Medellivslängd", "antal", "år", 1, "hog",
     "Återstående medellivslängd vid födseln, kvinnor och män.", "Folkhälsomyndigheten, Folkhälsodata (SCB)", "SCB", ml_url, "fohm_medellivslangd.json")

# Nationella folkhälsoenkäten: medelvärden över fyra år. Perioden anges med det sista året, som i Kolada.
hlv <- function(matt, fil, tabell, variabel, kod, namn, enhetstext, riktning, definition) {
  url <- paste0(FOHM, "B_HLV/", tabell)
  d <- px(fil, url, setNames(list(REG, kod, c("01", "04"), "00", px_varden(fil, url, "År")), c("Region", variabel, "Andel och konfidensintervall", "Kön", "År"))) |>
    pivot_wider(names_from = "Andel och konfidensintervall", values_from = "varde") |>
    transmute(region_id = paste0("00", Region), ar = as.integer(substr(.data[["År"]], 6, 9)), varde = .data[["01"]], n = .data[["04"]]) |> filter(ar >= FRAN)
  lagg(matt, d, namn, "procent", enhetstext, 1, riktning, paste(definition, "Självrapporterat, 16 till 84 år. Varje värde är ett medelvärde för fyra år, och perioden anges med det sista året. Nämnaren är antalet svar."),
       "Folkhälsomyndigheten, Nationella folkhälsoenkäten", "Folkhälsomyndigheten", url, paste0(fil, ".json"))
}
PSYK <- "dPsykhals/hlv1psyxreg.px"
hlv("bra-halsa", "fohm_hlv_halsa", "bFyshals/bbaFyshalsallman/hlv1allmxreg.px", "Hälsotillstånd", "01", "Bra självskattad hälsa", "av befolkningen 16 till 84 år", "hog", "Andel som uppger att deras allmänna hälsotillstånd är bra eller mycket bra.")
hlv("obesitas", "fohm_hlv_obesitas", "bFyshals/bbeFyshalsvikt/hlv1bmixreg.px", "Viktstatus (BMI)", "07", "Obesitas", "av befolkningen 16 till 84 år", "lag", "Andel med BMI 30 eller högre, beräknat på uppgiven längd och vikt.")
hlv("rokning-dagligen", "fohm_hlv_tobak", "aLevvanor/aagLevvanortobak/hlv1tobxreg.px", "Användning av tobaks- och nikotinprodukter", "01", "Röker dagligen", "av befolkningen 16 till 84 år", "lag", "Andel som uppger att de röker tobak dagligen.")
hlv("psykiskt-valbefinnande", "fohm_hlv_valbefinnande", PSYK, "Psykisk hälsa", "01", "Gott psykiskt välbefinnande", "av befolkningen 16 till 84 år", "hog", "Andel med gott psykiskt välbefinnande.")
hlv("psykisk-pafrestning", "fohm_hlv_pafrestning", PSYK, "Psykisk hälsa", "21", "Allvarlig psykisk påfrestning", "av befolkningen 16 till 84 år", "lag", "Andel med allvarlig psykisk påfrestning.")

# ---- Vaccination -----------------------------------------------------------------------

mpr_url <- paste0(FOHM, "L_Vaccin/BarnvaccNVR/vacbarn.px")
mpr <- px("fohm_mpr", mpr_url, list("Region" = REG, "Vaccin" = c("3", "2"), "Andel" = "1", "År" = px_varden("fohm_mpr", mpr_url, "År"))) |>
  transmute(region_id = paste0("00", Region), vaccin = Vaccin, ar = as.integer(.data[["År"]]), varde)
MPR <- "med vaccin mot mässling, påssjuka och röda hund enligt Nationella vaccinationsregistret."
lagg("mpr-2ar", mpr |> filter(vaccin == "3"), "MPR-vaccinerade tvååringar", "procent", "av tvååringarna", 1, "hog", paste("Andel barn som har fått dos 1", MPR),
     "Folkhälsomyndigheten, Barnvaccinationer", "Folkhälsomyndigheten", mpr_url, "fohm_mpr.json")
lagg("mpr-9ar", mpr |> filter(vaccin == "2"), "MPR-vaccinerade nioåringar", "procent", "av nioåringarna", 1, "hog", paste("Andel barn som har fått dos 2", MPR),
     "Folkhälsomyndigheten, Barnvaccinationer", "Folkhälsomyndigheten", mpr_url, "fohm_mpr.json")

# Influensa 65 år och äldre: en pdf eller webbsida per säsong. Nyckeln är säsongens första år.
INF_PDF <- paste0(FOHMW, "contentassets/fd95add32f77479bac3ca61934527008/")
INF_SIDA <- paste0(FOHMW, "statistik-och-data/hitta-statistik-och-data/vaccinationer-statistik/statistik-om-influensavaccinationer-bland-personer-over-65-ar/")
INF <- c("2013" = "influensa-vaccination-2013-2014.pdf", "2014" = "influensa-vaccination-2014-2015.pdf",
         "2015" = "vaccinationstackningen-mot-influensa-2015-2016_final.pdf", "2016" = "vaccinationstackningen-influensa-2016-2017.pdf",
         "2017" = "vaccinationstackningen-influensa-2017-2018.pdf", "2018" = "vaccinationstackningen-influensa-2018-2019.pdf",
         "2019" = "vaccinationstackningen-mot-influensa-2019-2020.pdf", "2020" = "vaccinationstackningen-mot-influensa-2020-2021.pdf",
         "2021" = "vaccinationstackningen-mot-influensa-2021-2022.pdf", "2022" = "2022-2023", "2023" = "2023-2024", "2024" = "2024-2025")
# Värdet är det första tvåsiffriga talet på regionens rad. Står raden tom finns det på raden ovanför.
inf_rader <- function(rader) {
  ut <- c()
  forsta <- function(r) { x <- regmatches(r, regexpr("(?<![0-9-])[0-9]{2}(?![0-9-])", r, perl = TRUE)); if (length(x)) as.numeric(x) else NA_real_ }
  for (i in seq_along(rader)) {
    id <- region_id(substr(trimws(rader[i]), 1, 30))
    if (is.na(id) || id %in% names(ut)) next
    v <- forsta(rader[i])
    if (is.na(v) && i > 1 && is.na(region_id(rader[i - 1])) && grepl("%", rader[i - 1])) v <- forsta(rader[i - 1])
    if (is.na(v)) next
    ut[id] <- v
    if (id == "0000") break
  }
  ut
}
inf <- bind_rows(lapply(names(INF), function(s) {
  if (grepl("pdf$", INF[[s]])) {
    rader <- pdf_rader(rafil(paste0("influensa_", s, ".pdf"), paste0(INF_PDF, INF[[s]])))
  } else {
    sida <- xml2::read_html(rafil(paste0("influensa_", s, ".html"), paste0(INF_SIDA, "vaccinationstackning-bland-personer-65-ar-och-aldre-sasongen-", INF[[s]], "/")))
    rader <- vapply(xml2::xml_find_all(sida, "//tr"), function(r) paste(trimws(xml2::xml_text(xml2::xml_find_all(r, "./td|./th"))), collapse = "   "), "")
  }
  v <- inf_rader(rader)
  tibble(region_id = names(v), ar = as.integer(s), varde = unname(v))
}))
lagg("influensavaccination-65", inf, "Influensavaccinerade 65 år och äldre", "procent", "av invånarna 65 år och äldre", 0, "hog",
     "Andel vaccinerade mot influensa under säsongen. Perioden anges med det år säsongen börjar, så 2024 är säsongen 2024 till 2025. Regionerna tar fram uppgiften på olika sätt, med journalsystem, register eller enkät.",
     "Folkhälsomyndigheten, Vaccinationstäckning mot influensa", "Folkhälsomyndigheten", INF_SIDA, "influensa_2024.html")

# ---- Cellprovtagning, NKCx årsrapporter --------------------------------------------------

# Tabellen börjar vid rubriken och slutar vid raden för hela landet
nkcx <- function(rapport, rubrik) {
  rader <- pdf_rader(rafil(paste0("nkcx_", rapport, ".pdf"), paste0(NKCX, rapport, ".pdf")))
  for (i in grep(rubrik, rader)) {
    r <- rader[(i + 1):min(i + 60, length(rader))]
    slut <- grep("Hela landet", r)[1]
    if (is.na(slut)) next
    r <- r[seq_len(slut)]
    delar <- strsplit(trimws(r), "[[:space:]]{2,}")
    ok <- !is.na(region_id(r)) & lengths(delar) >= 4
    if (sum(ok) < 20) next
    return(tibble(region_id = region_id(r[ok]), varde = vapply(delar[ok], function(x) tal(x[length(x)]), 0), n = vapply(delar[ok], function(x) tal(x[length(x) - 2]), 0)))
  }
  stop("Tabellen finns inte i rapporten ", rapport)
}
kallade <- bind_rows(lapply(2020:2026, function(a) nkcx(a, "Deltagande efter kallelse") |> mutate(ar = a - 2L))) |>
  # I rapporten 2023 ser raderna för Halland och Skåne ut att ha bytt plats (89 583 kallade i Halland, 5 609 i Skåne)
  filter(!(ar == 2021 & region_id %in% c("0012", "0013")))
lagg("cellprov-deltagande", kallade, "Cellprov inom ett år efter kallelse", "procent", "av kallade kvinnor", 0, "hog",
     "Andel av de kvinnor som kallades till cellprovtagning under året som lämnade ett prov inom ett år. Perioden är kallelseåret. Nämnaren är antalet kallade. För kallelser från 2023 räknas bara HPV-prov. Halland och Skåne saknas 2021 eftersom uppgifterna ser omkastade ut i källan, och Gotland saknas från 2022.",
     "Nationellt kvalitetsregister för cervixcancerprevention (NKCx), årsrapporter", "NKCx", paste0(NKCX, "2026.pdf"), "nkcx_2026.pdf")
tackning <- bind_rows(lapply(2024:2026, function(a) nkcx(a, "års täckningsgrad .*efter (region|län)") |> mutate(ar = a - 1L, n = NA_real_)))
lagg("cellprov-tackning", tackning, "Täckningsgrad för cellprovtagning", "procent", "av kvinnor 23 till 70 år", 0, "hog",
     "Andel av kvinnor 23 till 70 år som har ett HPV-prov inom 5,5 år (23 till 50 år) eller 7,5 år (51 till 70 år). Äldre rapporter har en annan uppföljningstid och ingår inte.",
     "Nationellt kvalitetsregister för cervixcancerprevention (NKCx), årsrapporter", "NKCx", paste0(NKCX, "2026.pdf"), "nkcx_2026.pdf")

# ---- Påverkbar slutenvård, Socialstyrelsen -------------------------------------------------

pav <- function(tavla, id) {
  d <- sos(tavla, id)
  names(d)[names(d) == "Region_lan"] <- "Enhet"
  # Tabellen för äldre har även kommuner, och regionerna är där märkta (region/län)
  if (any(grepl("region/län", d$Enhet))) d <- d |> filter(grepl("region/län", Enhet) | Enhet == "Riket")
  d |> filter(Alder == "Ålder, totalt", Kon == "Kön, totalt") |> transmute(region_id = region_id(Enhet), ar = as.integer(Matperiod_char), varde = as.numeric(Varde), n = as.numeric(n)) |> filter(ar >= FRAN)
}
lagg("paverkbar-slutenvard-aldre", pav("G020_Paverkbar_slv_aldre", 2396L), "Påverkbar slutenvård bland äldre", "antal", "per 100 000 invånare 65 år och äldre", 0, "lag",
     "Personer 65 år och äldre som skrivits in på sjukhus för tillstånd som kan påverkas av insatser i öppen vård och omsorg.",
     "Socialstyrelsens analysverktyg, indikator G020", "Socialstyrelsen", paste0(SOS, "/superset/dashboard/G020_Paverkbar_slv_aldre/"), "sos_G020_Paverkbar_slv_aldre.json")
lagg("paverkbar-slutenvard-kronisk", pav("G014_Paverkbar_slv_kronisk", 2476L), "Påverkbar slutenvård vid kronisk sjukdom", "antal", "per 100 000 invånare 20 år och äldre", 0, "lag",
     "Personer som skrivits in på sjukhus för utvalda kroniska sjukdomar där god öppenvård kan förebygga inläggning. Gävleborgs värden 2013 till 2024 är enligt källan sannolikt underskattade eftersom Bollnäs närsjukhus saknas i rapporteringen.",
     "Socialstyrelsens analysverktyg, indikator G014", "Socialstyrelsen", paste0(SOS, "/superset/dashboard/G014_Paverkbar_slv_kronisk/"), "sos_G014_Paverkbar_slv_kronisk.json")

# ---- Sparas ------------------------------------------------------------------------------

behov <- bind_rows(data) |> arrange(matt, region_id, period)
behov_meta <- bind_rows(meta)
stopifnot(!anyDuplicated(behov[c("matt", "region_id", "period")]), setequal(unique(behov$matt), behov_meta$matt))
saveRDS(behov, file.path(UT, "behov.rds"))
saveRDS(behov_meta, file.path(UT, "behov-meta.rds"))
cat("behov:", nrow(behov), "rader,", nrow(behov_meta), "mått\n")
