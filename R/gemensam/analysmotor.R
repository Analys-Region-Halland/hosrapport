# analysmotor.R: den beräknade analystexten för mått som jämför regionerna
#
# Årets analystexter skrivs en och en och ligger i textbanken
# (R/gemensam/textbank.R). Den beräknade texten används där det inte finns någon
# skriven text: per kvartal och månad, för en annan källa i källväljaren och när
# datan har ändrats sedan texten skrevs.
#
# Ordningen är läge och plats, riket, utveckling, förbehåll (docs/stilguide.md
# 3.4). Texten ska gå att läsa för den som inte ser figuren: varje tal har sin
# jämförelse, och avståndet till de tre främsta står i klartext.

RK_LITET_N <- 50        # under så många fall nämns det i texten
RK_MANADER <- c("januari", "februari", "mars", "april", "maj", "juni", "juli", "augusti",
                "september", "oktober", "november", "december")
RK_KVARTAL <- c("första", "andra", "tredje", "fjärde")

rk_kvartal <- function(d) (as.integer(format(d, "%m")) + 2) %/% 3
rk_manad <- function(d) RK_MANADER[as.integer(format(d, "%m"))]

#' Perioden i löptext: "2025", "oktober 2026", "kvartal 3 2026".
rk_period <- function(d, vy) {
  switch(vy,
    ar      = format(d, "%Y"),
    manad   = paste(rk_manad(d), format(d, "%Y")),
    kvartal = paste("kvartal", rk_kvartal(d), format(d, "%Y")))
}

#' Perioden som tidsadverbial: "2025", "i oktober 2026", "tredje kvartalet 2026".
rk_nar <- function(d, vy) {
  switch(vy,
    ar      = format(d, "%Y"),
    manad   = paste("i", rk_period(d, vy)),
    kvartal = paste(RK_KVARTAL[rk_kvartal(d)], "kvartalet", format(d, "%Y")))
}

#' Samma period året före.
rk_aret_fore <- function(d) as.Date(paste0(as.integer(format(d, "%Y")) - 1, format(d, "-%m-%d")))

rk_tal <- function(v, dec) {
  # Hårt blanksteg, så att "1 080" aldrig bryts mellan två rader
  ut <- format(round(v, dec), big.mark = intToUtf8(160), decimal.mark = ",", trim = TRUE, scientific = FALSE, nsmall = 0)
  sub("^-", "−", ut)
}

rk_signal <- function(rank) if (rank <= 3) "gron" else if (rank <= 7) "gul" else "rod"

#' Enheten efter talet, ur Koladas titel ("..., antal per 100 000 inv").
kolada_suffix <- function(titel, procent) {
  if (procent) return(" procent")
  t <- tolower(titel)
  har <- function(x) grepl(x, t, fixed = TRUE)
  if (har("drg-poäng")) " kronor per DRG-poäng"
  else if (har("kr/inv")) " kronor per invånare"
  else if (har("antal vårddygn")) " vårddygn per 1 000 invånare"
  else if (har("100 disponibla vårdplatser")) " per 100 vårdplatser"
  else if (har("100 000 inv")) " per 100 000 invånare"
  else if (har("1000 inv")) " per 1 000 invånare"
  else ""
}

#' Analystexten ur datan.
#'
#' serie    period (Date) och varde för Halland, i tidsordning
#' platser  en post per period i serie, list(rank, n) eller NULL
#' riket    rikets värde samma period som det senaste, NA om det saknas
#' tredje   den tredje bästa regionens värde samma period, NA om det saknas
#' suffix   enheten efter talet, med inledande blanksteg
analys_beraknad <- function(riktning, vy, serie, platser, riket, tredje, dec, suffix, n_fokus = NA, brott = NULL) {
  k <- nrow(serie)
  nu <- serie$varde[k]; nar <- serie$period[k]
  med <- function(v) paste0(rk_tal(v, dec), suffix)
  enhet_diff <- if (suffix == " procent") " procentenheter" else if (suffix %in% c(" minuter", " dagar", " timmar", " år")) suffix else ""
  skillnad <- function(v) paste0(rk_tal(abs(v), dec), enhet_diff)
  battre <- function(a, b) if (riktning == "lag") a < b else a > b
  lika <- function(a, b, grans) abs(a - b) < grans * max(abs(b), 1e-9)

  # 1. Läget
  p <- if (length(platser)) platser[[k]] else NULL
  lage <- if (is.null(p)) paste0("Halland låg på ", med(nu), " ", rk_nar(nar, vy), ".") else {
    kvar <- if (!is.na(tredje) && p$rank > 3 && !lika(nu, tredje, 0.001)) skillnad(nu - tredje) else NULL
    if (p$rank == 1) paste0("Halland låg främst av ", p$n, " regioner ", rk_nar(nar, vy), ", med ", med(nu), ".")
    else if (p$rank <= 3) paste0("Halland hörde till de tre främsta regionerna ", rk_nar(nar, vy), ", med ", med(nu), " och plats ", p$rank, " av ", p$n, ".")
    else if (p$rank <= 7) paste0("Med ", med(nu), " låg Halland på plats ", p$rank, " av ", p$n, " ", rk_nar(nar, vy),
                                 if (!is.null(kvar)) paste0(", ", kvar, " från de tre främsta regionerna") else "", ".")
    else paste0("Halland låg på plats ", p$rank, " av ", p$n, " ", rk_nar(nar, vy), ", med ", med(nu),
                if (3 * p$rank > 2 * p$n) " och bland den tredjedel av regionerna som ligger sämst till" else "", ".",
                if (!is.null(kvar)) paste0(" Avståndet till de tre främsta var ", kvar, ".") else "")
  }

  # 2. Riket
  rik <- if (is.na(riket)) "" else if (lika(nu, riket, 0.01)) paste0(" Det är i nivå med riket, som låg på ", med(riket), ".")
    else paste0(" I riket var värdet ", med(riket), ", alltså ", skillnad(nu - riket), if (riket > nu) " högre" else " lägre", " än i Halland.")

  # 3. Utvecklingen: fem år tillbaka i årsvyn, annars samma period året före
  i0 <- if (vy == "ar") max(1, k - 5) else {
    j <- which(serie$period == rk_aret_fore(nar))
    if (length(j)) j else NA
  }
  utv <- ""
  if (!is.na(i0) && i0 < k) {
    fore <- serie$varde[i0]
    sedan <- if (vy == "ar") paste0("Sedan ", rk_period(serie$period[i0], vy)) else "Jämfört med samma period året före"
    p0 <- if (length(platser)) platser[[i0]] else NULL
    flytt <- if (!is.null(p) && !is.null(p0) && abs(p0$rank - p$rank) >= 3) paste0(" från plats ", p0$rank, " till plats ", p$rank) else NULL
    if (lika(nu, fore, 0.03)) {
      utv <- paste0(" ", sedan, " är nivån i stort sett oförändrad",
                    if (!is.null(flytt)) paste0(", men Halland har gått", flytt) else "", ".")
    } else {
      rorelse <- paste0(" ", sedan, " har värdet ", if (nu > fore) "ökat" else "minskat", " från ", rk_tal(fore, dec), " till ", rk_tal(nu, dec))
      # En förbättrad nivå kan gå ihop med en sämre plats, när andra regioner har gått fortare
      utv <- if (riktning == "neutral") paste0(rorelse, ".") else {
        upp <- battre(nu, fore)
        motsatt <- !is.null(flytt) && upp != (p$rank < p0$rank)
        paste0(rorelse, ", en ", if (upp) "förbättring" else "försämring",
               if (is.null(flytt)) "" else if (motsatt) paste0(", samtidigt som Halland har gått", flytt) else paste0(" som har fört Halland", flytt), ".")
      }
    }
    # Brottet nämns bara när jämförelsen går över det
    if (!is.null(brott) && serie$period[i0] < brott$datum && nar >= brott$forsta[[vy]]) utv <- paste0(utv, " ", brott$mening)
  }

  litet <- if (!is.na(n_fokus) && n_fokus < RK_LITET_N)
    paste0(" Värdet bygger på ", rk_tal(n_fokus, 0), " fall i Halland och kan därför svänga mellan mätningarna.") else ""
  paste0(lage, rik, utv, litet)
}
