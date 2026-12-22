# regional-kpi.R: en indikator ur värden per region och period
#
# Gemensam byggare för öppna data som jämför regionerna, oavsett källa och
# tidsupplösning. Samma signal (plats 1 till 3, 4 till 7, 8 och lägre) och samma
# beräknade analystext (analysmotor.R) som bygg_kpi() i R/teman/kolada/bearbeta.R,
# så att måtten läses lika i kapitlet.
#
# Skillnader mot Kolada-måtten:
#   - perioderna kan vara månader och kvartal; utvecklingen jämförs då med samma
#     period året före, eftersom vården har säsonger
#   - regionernas serier skrivs tätt (regioner: perioder + värden), annars blir
#     filerna för stora med 22 enheter och 70 månader per mått
#   - formatet och enhetens text följer med, så att dagar, kvoter och antal per
#     1 000 invånare skrivs rätt

RK_FOKUS <- "0013"
RK_RIKET <- "0000"
RK_MIN_REGIONER <- 10   # färre regioner med värde: ingen plats och ingen signal

source("R/gemensam/analysmotor.R")   # perioder, tal, signal och den beräknade texten

#' Plats för en region bland dem som har värde. Lika värden delar plats.
rk_plats <- function(d, region, riktning) {
  if (riktning == "neutral") return(NULL)
  d <- d[d$niva == "region" & !is.na(d$varde), ]
  i <- which(d$enhet_id == region)
  if (!length(i) || nrow(d) < RK_MIN_REGIONER) return(NULL)
  v <- if (riktning == "lag") d$varde else -d$varde
  list(rank = rank(v, ties.method = "min")[i], n = nrow(d))
}

#' Den tredje bästa regionens värde: gränsen för en plats bland de tre främsta.
rk_tredje <- function(varden, riktning) {
  varden <- varden[!is.na(varden)]
  if (riktning == "neutral" || length(varden) < RK_MIN_REGIONER) return(NA_real_)
  sort(varden, decreasing = riktning == "hog")[3]
}

#' En indikator ur `d`, en rad per enhet och period i vyns upplösning.
#'
#' d       tibble: niva (region, riket, sjukhus, kommun), enhet_id, enhet, period (Date), varde, n
#' spec    list: id, namn, riktning, enh (post ur OPPEN_ENHETER), titel, beskrivning, kalla;
#'         valfritt: fakta, noter (list av list(typ, period, text)), brott (list(datum, forsta, text, mening))
#' vy      "ar", "kvartal" eller "manad"
#' aldst   äldsta godtagna senaste period för Halland; äldre ger NULL
regional_kpi <- function(d, spec, vy, aldst) {
  d <- d[!is.na(d$varde), ]
  # Platserna räknas på samma avrundade värden som figuren visar: regioner med
  # lika värden delar plats, i texten, i figuren och i tabellen
  d$varde <- round(d$varde, max(spec$enh$format$decimaler, 1))
  fokus <- d[d$niva == "region" & d$enhet_id == RK_FOKUS, ]
  fokus <- fokus[order(fokus$period), ]
  if (!nrow(fokus) || max(fokus$period) < aldst) return(NULL)
  d <- d[d$period >= min(fokus$period), ]
  dec <- spec$enh$format$decimaler
  runda <- function(v) round(v, max(dec, 1))
  senast <- max(fokus$period)
  i_senaste <- d[d$period == senast, ]
  if (sum(i_senaste$niva == "region") < RK_MIN_REGIONER) return(NULL)

  platser <- lapply(fokus$period, function(p) rk_plats(d[d$period == p, ], RK_FOKUS, spec$riktning))
  k <- nrow(fokus)
  signal <- vapply(platser, function(p) if (is.null(p)) NA_character_ else rk_signal(p$rank), "")
  riket_nu <- i_senaste$varde[i_senaste$niva == "riket"][1]
  if (!length(riket_nu)) riket_nu <- NA_real_

  perioder <- sort(unique(d$period[d$niva %in% c("region", "riket")]))
  rad <- function(x) { v <- rep(NA_real_, length(perioder)); v[match(x$period, perioder)] <- runda(x$varde); I(v) }
  reg <- d[d$niva == "region" & d$enhet_id != RK_FOKUS, ]
  regioner <- list(perioder = I(format(perioder, "%Y-%m-%d")), serier = lapply(split(reg, reg$enhet_id), rad))
  rik <- d[d$niva == "riket", ]
  if (nrow(rik)) regioner$riket <- rad(rik)

  tidsserie <- lapply(seq_len(k), function(j) {
    ut <- list(period = format(fokus$period[j], "%Y-%m-%d"), etikett = rk_period(fokus$period[j], vy), varde = runda(fokus$varde[j]))
    if (!is.na(signal[j])) ut$signal <- signal[j]
    if (!is.na(fokus$n[j])) ut$n <- fokus$n[j]
    ut
  })

  nu <- fokus$varde[k]
  forandring <- if (k >= 2) runda(nu - fokus$varde[k - 1]) else 0
  neutral <- spec$riktning == "neutral"
  status <- if (neutral) "gron" else signal[k]
  kpi <- list(
    id = spec$id, namn = spec$namn, enhet = spec$enh$enhet, inverterad = spec$riktning == "lag",
    senaste = runda(nu), forandring = forandring,
    forandringar = list(list(etikett = c(ar = "år", kvartal = "kvartal", manad = "månad")[[vy]], varde = forandring)),
    status = status,
    status_fg = if (neutral || k < 2 || is.na(signal[k - 1])) status else signal[k - 1],
    analystext = analys_beraknad(spec$riktning, vy, fokus, platser, riket_nu,
                                 rk_tredje(i_senaste$varde[i_senaste$niva == "region"], spec$riktning),
                                 dec, spec$enh$suffix, fokus$n[k], spec$brott),
    beskrivning = paste0(spec$titel, " — ", spec$beskrivning),
    kalla = spec$kalla,
    tidsserie = tidsserie,
    regioner = regioner,
    format = spec$enh$format
  )
  if (!grepl("^Antal", spec$titel)) kpi$enhetstext <- spec$enh$text
  if (!is.na(riket_nu)) kpi$referens <- list(
    period = format(senast, "%Y-%m-%d"), etikett = paste("Riket", rk_period(senast, vy)),
    varde = runda(riket_nu), forandring = runda(nu - riket_nu))
  if (!is.null(platser[[k]])) { kpi$rank <- platser[[k]]$rank; kpi$rank_av <- platser[[k]]$n }
  if (neutral) kpi$utan_mal <- TRUE
  if (!is.null(spec$fakta)) kpi$fakta <- spec$fakta

  noter <- spec$noter
  if (!is.null(spec$brott) && min(fokus$period) < spec$brott$datum && senast >= spec$brott$forsta[[vy]])
    noter <- c(noter, list(list(typ = "seriebrott", period = spec$brott$forsta[[vy]], text = spec$brott$text)))
  if (length(noter)) kpi$noter <- noter

  under <- rk_under(d, perioder, senast, runda)
  if (!is.null(under)) kpi$under <- under
  kpi
}

# Enheterna under regionen: sjukhusen om de finns, annars kommunerna. Minst två
# enheter med ett värde under det senaste året, annars ingen egen flik.
RK_ENHETSNAMN <- c(
  "Hallands sjukhus Halmstad" = "Halmstad", "Hallands sjukhus Varberg" = "Varberg", "Hallands sjukhus Kungsbacka" = "Kungsbacka",
  "Halmstads kommun" = "Halmstad", "Falkenbergs kommun" = "Falkenberg", "Hylte kommun" = "Hylte",
  "Varbergs kommun" = "Varberg", "Kungsbacka kommun" = "Kungsbacka", "Laholms kommun" = "Laholm")

rk_under <- function(d, perioder, senast, runda) {
  for (niva in c("sjukhus", "kommun")) {
    u <- d[d$niva == niva & d$period %in% perioder, ]
    if (!nrow(u)) next
    farska <- unique(u$enhet[u$period >= rk_aret_fore(senast)])
    if (length(farska) < 2) next
    u <- u[u$enhet %in% farska, ]
    serier <- lapply(split(u, u$enhet), function(x) {
      v <- rep(NA_real_, length(perioder)); v[match(x$period, perioder)] <- runda(x$varde); I(v)
    })
    kort <- unname(RK_ENHETSNAMN[names(serier)])
    kort[is.na(kort)] <- names(serier)[is.na(kort)]
    names(serier) <- kort
    return(list(niva = niva, serier = serier))
  }
  NULL
}
