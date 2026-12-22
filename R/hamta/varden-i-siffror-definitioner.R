# varden-i-siffror-definitioner.R: källans egen definition av varje mått i
# R/teman/oppen/katalog.R, hämtad från måttets sida på vardenisiffror.se.
#
# Skriver data/oppen/vis-definitioner.rds med en rad per mått:
#   id, api, matt (measureId i mätdatan), slug, namn_kalla, kort, taljare,
#   namnare, tolkning, forbehall, kalla_text, enhet_kalla, riktning_kalla, hamtad
#
# Kräver katalogerna från R/hamta/varden-i-siffror.R. Körs från projektets rot.
# Sidor som redan är hämtade hämtas inte igen (data/oppen/vis-sidor/).

suppressPackageStartupMessages({ library(dplyr); library(httr); library(jsonlite) })
source("R/teman/oppen/katalog.R")

hk <- readRDS("_claude_arbete/oppna-data/api/vis_halland_katalog.rds")
stora <- readRDS("_claude_arbete/oppna-data/api/vis_katalog.rds")

# apiId ur början på id:t: exakt träff först, annars en unik början
hitta_api <- function(api) {
  if (api %in% hk$apiId) return(api)
  traff <- unique(hk$apiId[startsWith(hk$apiId, api)])
  if (length(traff) == 1) return(traff)
  stop("Måttet är inte entydigt: ", api, " ger ", length(traff), " träffar: ", paste(traff, collapse = ", "), call. = FALSE)
}

matt <- Filter(function(x) is.null(x$fil), oppna_matt())
fel <- character()
rader <- lapply(matt, function(x) {
  a <- tryCatch(hitta_api(x$api), error = function(e) { fel <<- c(fel, paste0(x$id, " -> ", conditionMessage(e))); NA_character_ })
  data.frame(id = x$id, api = a)
})
tab <- bind_rows(rader)
if (length(fel)) { cat("FEL:\n", paste(fel, collapse = "\n"), "\n"); stop("Rätta katalogen först", call. = FALSE) }
if (anyDuplicated(tab$id)) stop("Dubbla id: ", paste(tab$id[duplicated(tab$id)], collapse = ", "), call. = FALSE)
if (anyDuplicated(tab$api)) stop("Samma mått två gånger: ", paste(tab$api[duplicated(tab$api)], collapse = ", "), call. = FALSE)

tab <- tab |>
  left_join(hk |> distinct(apiId, .keep_all = TRUE) |> select(api = apiId, matt = measureId, namn_kalla = measureName, enhet_kalla = enhet, riktning_kalla = riktning, kalla_text = kalla), by = "api") |>
  left_join(stora |> distinct(id, .keep_all = TRUE) |> select(api = id, slug), by = "api")
cat("mått i katalogen:", nrow(tab), "utan slug:", sum(is.na(tab$slug)), "\n")

mapp <- "data/oppen/vis-sidor"
dir.create(mapp, recursive = TRUE, showWarnings = FALSE)
hamta_sida <- function(slug) {
  fil <- file.path(mapp, paste0(substr(slug, 1, 120), ".json"))
  if (!file.exists(fil)) {
    svar <- GET(paste0("https://vardenisiffror.se/sv/indikatorer/", slug), user_agent("Mozilla/5.0"), timeout(60))
    if (status_code(svar) != 200) return(NULL)
    html <- content(svar, "text", encoding = "UTF-8")
    del <- regmatches(html, regexpr("<script id=\"__NEXT_DATA__\"[^>]*>.*?</script>", html, perl = TRUE))
    if (!length(del)) return(NULL)
    writeLines(sub("^<script[^>]*>", "", sub("</script>$", "", del)), fil, useBytes = TRUE)
    Sys.sleep(0.4)
  }
  fromJSON(paste(readLines(fil, encoding = "UTF-8", warn = FALSE), collapse = "\n"), simplifyVector = FALSE)
}

# Texten i ett fält: properties med schema-id som börjar på `start`
falt <- function(ind, start) {
  for (p in ind$properties) {
    sid <- p$schema$id
    if (is.null(sid) || !startsWith(sid, start)) next
    for (s in p$statements) {
      v <- s$data_value
      if (is.list(v)) v <- v$sv
      if (is.character(v) && nzchar(trimws(v))) return(trimws(gsub("[[:space:]]+", " ", v)))
    }
  }
  NA_character_
}

ut <- lapply(seq_len(nrow(tab)), function(i) {
  r <- tab[i, ]
  if (is.na(r$slug)) return(r)
  sida <- tryCatch(hamta_sida(r$slug), error = function(e) NULL)
  ind <- sida$props$pageProps$indicator
  if (is.null(ind)) { cat("ingen sida:", r$id, r$slug, "\n"); return(r) }
  if (i == 1) cat("fält på sidan:", paste(vapply(ind$properties, function(p) as.character(p$schema$id %||% "?"), ""), collapse = ", "), "\n")
  r$kort <- falt(ind, "full_name")
  r$malvarde <- falt(ind, "target_value")
  r$population <- falt(ind, "mpopdefinition")
  r$taljare <- falt(ind, "numerator_definition")
  r$namnare <- falt(ind, "denominator_definiti")
  r$tolkning <- falt(ind, "interpretation_help")
  r$forbehall <- falt(ind, "interpretation_notes")
  r
})
ut <- bind_rows(ut)
ut$hamtad <- as.character(Sys.Date())
saveRDS(ut, "data/oppen/vis-definitioner.rds")
cat("\nsparat:", nrow(ut), "mått. Saknas: kort", sum(is.na(ut$kort)), "täljare", sum(is.na(ut$taljare)),
    "nämnare", sum(is.na(ut$namnare)), "tolkning", sum(is.na(ut$tolkning)), "förbehåll", sum(is.na(ut$forbehall)), "\n")

# Vilka av rapportens 76 indikatorer som är samma mått i Vården i siffror
# (framräknat i _claude_arbete/oppna-data/api/matcha_kolada_vis.R: samma serie
# när medianskillnaden är under en procent för regionerna).
par <- readRDS("_claude_arbete/oppna-data/api/match_kolada_vis.rds")
cat("kolumner i matchningen:", paste(names(par), collapse = ", "), "\n")
par <- as.data.frame(par)
mid <- intersect(c("matt", "measureId", "matt_id"), names(par))[1]
par <- data.frame(kpi = par$kpi, matt = par[[mid]])
par$slug <- stora$slug[match(hk$apiId[match(par$matt, hk$measureId)], stora$id)]
saveRDS(par, "data/oppen/vis-kolada-par.rds")
cat("par:", nrow(par), "utan slug:", sum(is.na(par$slug)), "\n")

# Läsbar lista för granskning av namn, enhet och riktning mot källan
rad <- function(i) {
  x <- matt[[i]]; r <- ut[i, ]
  paste0(x$id, " | ", x$riktning, " | ", x$enhet, " | ", x$namn,
         "\n   ", r$riktning_kalla, " | ", r$enhet_kalla, " | ", substr(r$kort, 1, 230),
         if (!is.na(r$malvarde)) paste0(" | MÅL ", substr(r$malvarde, 1, 80)) else "")
}
writeLines(vapply(seq_len(nrow(ut)), rad, ""), "_claude_arbete/oppna-data/api/vis_definitioner.txt", useBytes = TRUE)
