# textbank.R: de skrivna texterna och låset mot datan
#
# Årets analyser, avsnittens inledningar och kapitlens huvudpunkter skrivs i
# markdownfiler, en per kapitel (R/teman/oppen/texter/). Formen:
#
#   # kapitel skr-saker-vard
#   - [kolada-n70641] En punkt under Det viktigaste, med måttet den gäller.
#
#   ## avsnitt saker-skador
#   Avsnittets inledning, en eller två meningar.
#
#   ### kolada-n70641
#   Måttets analys, två till fyra meningar.
#
# En skriven text får aldrig stå kvar när siffrorna har ändrats. Därför har varje
# mått ett avtryck av datan som texten är skriven mot (avtryck.csv): Hallands
# serie, platserna, riket och de tre främsta. Stämmer avtrycket inte längre
# används den beräknade texten (analysmotor.R), och bygget skriver ut vilka
# texter som behöver ses över. Avsnittets inledning och kapitlets punkter visas
# bara när alla mått de vilar på stämmer.
#
# Så ändras en text: skriv om den i markdownfilen, kör R/teman/oppen/godkann-texter.R
# som prövar varje tal mot datan och uppdaterar avtrycken, och sedan
# R/uppdatera-texter.R som lägger in texterna och exporterar.

TEXTBANK_MAPP <- "R/teman/oppen/texter"
TEXTBANK_AVTRYCK <- file.path(TEXTBANK_MAPP, "avtryck.csv")

# Hårt blanksteg mellan tusental och före det tal som hör till ordet, så att
# "4 855" och "plats 3" aldrig bryts mellan två rader
textbank_blanksteg <- function(t) {
  nbsp <- intToUtf8(160)
  t <- gsub("(?<=[0-9]) (?=[0-9]{3}([^0-9]|$))", nbsp, t, perl = TRUE)
  gsub("(?<=plats) (?=[0-9])", nbsp, t, perl = TRUE)
}

#' Läser alla markdownfiler: list(kpi, avsnitt, punkter).
textbank_las <- function(mapp = TEXTBANK_MAPP) {
  ut <- list(kpi = list(), avsnitt = list(), punkter = list())
  if (!dir.exists(mapp)) return(ut)
  for (fil in sort(list.files(mapp, pattern = "[.]md$", full.names = TRUE))) {
    slag <- NULL; id <- NULL
    for (rad in trimws(readLines(fil, encoding = "UTF-8", warn = FALSE))) {
      if (!nzchar(rad)) next
      if (startsWith(rad, "### ")) { slag <- "kpi"; id <- trimws(substring(rad, 5)); next }
      if (startsWith(rad, "## avsnitt ")) { slag <- "avsnitt"; id <- trimws(substring(rad, 12)); next }
      if (startsWith(rad, "# kapitel ")) { slag <- "punkter"; id <- trimws(substring(rad, 11)); next }
      if (startsWith(rad, "#") || is.null(slag)) next
      if (slag == "punkter") {
        slut <- regexpr("]", rad, fixed = TRUE)
        if (!startsWith(rad, "- [") || slut < 4) stop("Punkten saknar mått: ", fil, " ", rad, call. = FALSE)
        ut$punkter[[id]] <- c(ut$punkter[[id]], list(list(
          kpi_id = substr(rad, 4, slut - 1), text = textbank_blanksteg(trimws(substring(rad, slut + 1))))))
      } else {
        ut[[slag]][[id]] <- textbank_blanksteg(paste(c(ut[[slag]][[id]], rad), collapse = " "))
      }
    }
  }
  ut
}

# ── Datan bakom ett mått, oavsett format ────────────────────────────────────

#' Regionernas värden per period: list(perioder, halland, riket, ovriga (matris)).
textbank_data <- function(k) {
  tom <- function(v) if (is.null(v)) NA_real_ else as.numeric(v)
  per <- vapply(k$tidsserie, function(x) x$period, "")
  hal <- vapply(k$tidsserie, function(x) tom(x$varde), 0)
  ur <- function(ts) { m <- match(per, vapply(ts, function(x) x$period, "")); vapply(m, function(i) if (is.na(i)) NA_real_ else tom(ts[[i]]$varde), 0) }
  tat <- function(v) { v <- vapply(v, tom, 0); v[match(per, unlist(k$regioner$perioder))] }
  if (!is.null(k$regioner)) {
    ovriga <- do.call(rbind, lapply(k$regioner$serier, tat))
    riket <- if (is.null(k$regioner$riket)) rep(NA_real_, length(per)) else tat(k$regioner$riket)
  } else {
    ovriga <- do.call(rbind, lapply(k$kontext_serier, function(s) ur(s$tidsserie)))
    riket <- if (is.null(k$riket_serie)) rep(NA_real_, length(per)) else ur(k$riket_serie)
  }
  list(perioder = per, halland = hal, riket = riket, ovriga = ovriga)
}

#' Hallands plats per period. Neutrala mått räknas från det högsta värdet.
textbank_platser <- function(k, d = textbank_data(k)) {
  vapply(seq_along(d$perioder), function(j) {
    v <- d$ovriga[, j]; v <- v[!is.na(v)]
    1 + if (isTRUE(k$inverterad)) sum(v < d$halland[j]) else sum(v > d$halland[j])
  }, 0)
}

#' Avtrycket som texten är skriven mot, i läsbar form.
textbank_avtryck <- function(k) {
  d <- textbank_data(k)
  j <- length(d$perioder)
  sista <- sort(d$ovriga[!is.na(d$ovriga[, j]), j], decreasing = !isTRUE(k$inverterad))
  paste0(paste0(substr(d$perioder, 1, 7), "=", d$halland, "(", textbank_platser(k, d), ")", collapse = " "),
         " riket=", d$riket[j], " tredje=", if (length(sista) >= 3) sista[3] else NA, " n=", length(sista) + 1)
}

textbank_las_avtryck <- function(fil = TEXTBANK_AVTRYCK) {
  if (!file.exists(fil)) return(character())
  d <- utils::read.csv(fil, fileEncoding = "UTF-8", colClasses = "character")
  setNames(d$avtryck, d$id)
}

# ── Texterna in i årsvyns kapitel ───────────────────────────────────────────

#' Lägger in de skrivna texterna. Den beräknade texten sparas i `analys_beraknad`
#' (tas bort i exporten), så att funktionen kan köras om på samma data.
textbank_lagg_in <- function(sektioner, bank = textbank_las(), avtryck = textbank_las_avtryck()) {
  gamla <- character(); saknas <- character(); n <- 0
  for (si in seq_along(sektioner)) {
    s <- sektioner[[si]]
    if (is.null(s$delar)) next
    giltig <- logical()
    for (ki in seq_along(s$kpier)) {
      k <- s$kpier[[ki]]
      if (is.null(k$analys_beraknad)) k$analys_beraknad <- k$analystext
      text <- bank$kpi[[k$id]]
      ok <- !is.null(text) && identical(unname(avtryck[k$id]), textbank_avtryck(k))
      if (is.null(text)) saknas <- c(saknas, k$id) else if (!ok) gamla <- c(gamla, k$id)
      k$analystext <- if (ok) text else k$analys_beraknad
      giltig[k$id] <- ok; n <- n + ok
      s$kpier[[ki]] <- k
    }
    for (di in seq_along(s$delar)) {
      ids <- unlist(s$delar[[di]]$kpi_ids)
      s$delar[[di]]$dek <- if (all(giltig[ids])) bank$avsnitt[[s$delar[[di]]$id]] else NULL
    }
    punkter <- Filter(function(p) isTRUE(giltig[p$kpi_id]), bank$punkter[[s$id]])
    ton <- c(gron = "positiv", gul = "neutral", rod = "negativ")
    s$huvudpunkter <- if (!length(punkter)) NULL else lapply(punkter, function(p) {
      k <- Find(function(x) x$id == p$kpi_id, s$kpier)
      if (is.null(k)) stop("Huvudpunkten pekar på ett mått utanför kapitlet: ", p$kpi_id, call. = FALSE)
      list(text = p$text, kpi_id = p$kpi_id, ton = if (isTRUE(k$utan_mal)) "neutral" else unname(ton[k$status]))
    })
    sektioner[[si]] <- s
  }
  cat(sprintf("Textbanken: %d skrivna analyser, %d utan skriven text, %d där datan har ändrats\n", n, length(saknas), length(gamla)))
  if (length(saknas)) cat("  Utan text:", paste(saknas, collapse = ", "), "\n")
  if (length(gamla)) cat("  Behöver ses över:", paste(gamla, collapse = ", "), "\n")
  sektioner
}
