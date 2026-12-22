# varden-i-siffror.R, hämtar Vården i siffror via det öppna API:t
#
# Dokumentation: https://vardenisiffror.se/sv/dataexport/api-dokumentation
# Hämtar indikatorer för de 21 regionerna, riket, Hallands sjukhus och Hallands
# kommuner från 2016, i grupper om tio indikatorer. Varje grupp sparas i
# data/raw/vis/ så att en avbruten körning kan fortsätta. Radera mappen för en
# ny hämtning. Mappen data/raw/ är gitignorerad.

suppressPackageStartupMessages({
  library(httr)
  library(jsonlite)
  library(dplyr)
  library(tidyr)
})

VIS_API   <- "https://vardenisiffror.se/api/workspace/vardenisiffror/"
VIS_AGENT <- user_agent("Mozilla/5.0 (compatible; open-data)")
VIS_FRAN  <- 2016
VIS_MAPP  <- "data/raw/vis"

# Ett anrop med upp till fyra försök. NULL om alla misslyckas.
vis_json <- function(tjanst, q) {
  for (forsok in 1:4) {
    svar <- tryCatch({
      s <- GET(paste0(VIS_API, tjanst), query = q, VIS_AGENT, timeout(150))
      if (status_code(s) != 200) stop("status ", status_code(s))
      fromJSON(content(s, "text", encoding = "UTF-8"))
    }, error = function(e) { Sys.sleep(5 * forsok); NULL })
    if (!is.null(svar)) return(svar)
  }
  NULL
}

# Alla sidor för en grupp indikatorer.
vis_grupp <- function(ids, enheter) {
  ut <- list()
  off <- 0
  repeat {
    r <- vis_json("export", list(
      indicators = paste(ids, collapse = ","), regions = paste(enheter, collapse = ","),
      startYear = VIS_FRAN, limit = 10000, offset = off))
    if (is.null(r)) return(NULL)
    if (NROW(r$data)) {
      ut[[length(ut) + 1]] <- as_tibble(r$data) |> mutate(across(everything(), as.character))
    }
    if (!isTRUE(r$meta$hasMore)) break
    off <- r$meta$nextOffset
    Sys.sleep(0.2)
  }
  bind_rows(ut)
}

# Perioden i API:t ("2026", "2026-10", "2026-Q3") som periodens första dag.
vis_period <- function(period, typ) {
  siffra <- suppressWarnings(as.integer(sub("^.*[^0-9]", "", substr(period, 5, 12))))
  steg <- c("Månad" = 1L, "Kvartal" = 3L, "Tertial" = 4L, "Halvår" = 6L)[typ]
  man <- ifelse(is.na(steg) | is.na(siffra), 1L, (siffra - 1L) * steg + 1L)
  as.Date(sprintf("%s-%02d-01", substr(period, 1, 4), as.integer(man)))
}

# Hämtar det som saknas och returnerar filerna.
hamta_vis <- function(katalog, enheter) {
  dir.create(VIS_MAPP, recursive = TRUE, showWarnings = FALSE)
  grupper <- split(katalog, (seq_along(katalog) - 1) %/% 10 + 1)
  for (nr in names(grupper)) {
    fil <- file.path(VIS_MAPP, sprintf("grupp_%03d.rds", as.integer(nr)))
    if (file.exists(fil)) next
    d <- vis_grupp(grupper[[nr]], enheter)
    if (is.null(d)) { cat("  MISSLYCKAD grupp", nr, "\n"); next }
    saveRDS(d, fil)
    if (as.integer(nr) %% 10 == 0) cat("  grupp", nr, "av", length(grupper), format(Sys.time(), "%H.%M"), "\n")
  }
  saknas <- setdiff(sprintf("grupp_%03d.rds", seq_along(grupper)), list.files(VIS_MAPP))
  if (length(saknas)) cat("OBS,", length(saknas), "grupper saknas, kör igen\n")
  list.files(VIS_MAPP, pattern = "^grupp_", full.names = TRUE)
}
