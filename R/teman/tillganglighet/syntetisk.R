# syntetisk.R — Syntetisk aggregatfil för kapitlet Tillgänglighet (zon Z4).
#
# Skriver data/tillganglighet/aggregat-syntetisk.csv i exakt samma format som
# det riktiga månadsuttaget (kontraktet i docs/tillganglighet-kapitel.md och
# tg_kontrollera_aggregat() i rojandekontroll.R). Byggsteget kan därför läsa
# den riktiga filen i stället utan att något annat ändras.
#
# Ingen kontakt med individdata eller riktiga aggregat: nivåerna är satta för
# hand så att de liknar publicerad nationell statistik, och mönstren (sommaren,
# Cosmic-starten, en verksamhet som tappar, BUP som förbättras) är valda för
# att visa vad kapitlet kan. Precis som i det riktiga flödet körs
# röjandekontrollen innan filen skrivs; de orörda cellerna lämnar aldrig
# funktionen.
#
# Användning (från repo-roten):
#   Rscript -e "source('R/teman/tillganglighet/syntetisk.R'); tg_skriv_syntetisk()"

source("paket.R")
source("R/teman/tillganglighet/katalog.R")
source("R/teman/tillganglighet/rojandekontroll.R")

TG_SISTA_MANAD <- as.Date("2026-09-01")

# ── Säsong ───────────────────────────────────────────────────────────────────
# Index jan–dec. Produktionen (genomförda) faller kraftigt i juli; kön växer
# över sommaren och åldras, så andelen väntande inom gränsen sjunker i augusti.
# När verksamheten tar hand om dem som väntat längst efter sommaren sjunker i
# stället andelen genomförda inom gränsen (september–oktober).
SAS_PROD      <- c(1.00, 1.00, 1.03, 0.96, 1.00, 0.93, 0.55, 0.84, 1.04, 1.03, 1.00, 0.86)
SAS_KO        <- c(1.00, 0.99, 0.98, 0.99, 0.99, 1.01, 1.07, 1.10, 1.06, 1.02, 1.00, 1.02)
SAS_ANDEL_KO  <- c(-0.010, 0, 0, 0, 0, 0, -0.025, -0.050, -0.035, -0.015, 0, -0.010)
SAS_ANDEL_GEN <- c(0, 0, 0, 0, 0, 0, 0.010, -0.025, -0.045, -0.030, -0.010, 0)
# Primärvården: influensa i januari, semester i juli
SAS_PV_N      <- c(1.12, 1.05, 1.02, 0.98, 0.97, 0.92, 0.72, 0.90, 1.02, 1.04, 1.03, 0.92)
SAS_PV_ANDEL  <- c(-0.030, -0.015, 0, 0, 0, -0.005, -0.035, -0.010, 0, 0, 0, -0.015)
# Akuten: Hallandskusten fylls på sommaren
SAS_AKUT_N    <- c(0.95, 0.92, 0.97, 0.98, 1.02, 1.08, 1.18, 1.12, 1.00, 0.98, 0.96, 1.00)
SAS_AKUT_AND  <- c(-0.010, 0, 0, 0, 0, -0.015, -0.050, -0.030, 0, 0, 0, -0.010)
# Köbalans: genomförda i förhållande till nya beslut per månad
SAS_BALANS    <- c(0.99, 1.00, 1.01, 0.99, 0.98, 0.94, 0.70, 0.92, 1.06, 1.05, 1.01, 0.90)
SAS_BUP_KVOT  <- c(0, 0, 0, 0, 0, 0, -0.25, 0.05, 0.10, 0.04, 0, -0.08)

#' Cosmic-starten: april–juni 2025 lägre produktion och längre väntan.
cosmic_andel <- function(t) c(-0.040, -0.030, -0.015, rep(0, 100))[t + 1]
cosmic_prod  <- function(t) c(0.90, 0.93, 0.97, rep(1, 100))[t + 1]

klamp <- function(x, lo, hi) pmin(pmax(x, lo), hi)
manad_nr <- function(d) as.integer(format(d, "%m"))

#' Kumulativa andelar inom 30, 60 och 90 dagar.
andelar_granser <- function(a90, gap60, gap30) {
  a60 <- klamp(a90 - gap60 * exp(rnorm(length(a90), 0, 0.05)), 0.05, a90)
  a30 <- klamp(a60 - gap30 * exp(rnorm(length(a90), 0, 0.05)), 0.02, a60)
  list(`30` = a30, `60` = a60, `90` = a90)
}

# ── Parametrar per enhet ─────────────────────────────────────────────────────
# Kolumnerna: n = nivå (antal väntande, eller genomförda per månad), a = andel
# inom standardgränsen i april 2025 utan säsong, tr = förändring över 18 månader,
# gap60 och gap30 = hur mycket lägre andelen är vid 60 och 30 dagar.
P <- list(
  vant_forsta = tibble(
    id    = TG_SPEC_FORSTA,
    n     = c(1400, 900, 520, 700, 820, 640, 1100, 610, 360),
    a     = c(0.74, 0.88, 0.70, 0.90, 0.85, 0.80, 0.87, 0.66, 0.76),
    tr    = c(-0.06, 0.02, -0.01, 0.01, 0.03, 0.00, 0.01, 0.06, 0.03),
    gap60 = c(0.17, 0.12, 0.18, 0.10, 0.14, 0.15, 0.12, 0.19, 0.16),
    gap30 = c(0.24, 0.24, 0.22, 0.26, 0.25, 0.24, 0.27, 0.20, 0.22)),
  vant_us = tibble(
    id    = TG_SPEC_US,
    n     = c(2600, 720, 660),
    a     = c(0.86, 0.69, 0.68),
    tr    = c(0.03, 0.05, -0.03),
    gap60 = c(0.14, 0.18, 0.17),
    gap30 = c(0.26, 0.20, 0.21)),
  vant_op = tibble(
    id    = TG_SPEC_OP,
    n     = c(900, 520, 260, 300, 650, 210, 9.4),
    a     = c(0.70, 0.82, 0.73, 0.85, 0.88, 0.76, 0.84),
    tr    = c(-0.12, 0.01, -0.02, 0.00, 0.03, -0.01, 0.00),
    gap60 = c(0.20, 0.17, 0.19, 0.16, 0.18, 0.19, 0.20),
    gap30 = c(0.22, 0.24, 0.22, 0.25, 0.27, 0.22, 0.24)),
  vant_ater = tibble(
    id    = TG_SPEC_FORSTA,
    n     = c(6100, 3900, 2800, 2600, 5200, 2300, 7400, 1900, 2100),
    a     = c(0.70, 0.79, 0.74, 0.82, 0.69, 0.80, 0.77, 0.72, 0.76),
    tr    = c(-0.03, 0.01, 0.00, 0.01, -0.02, 0.01, -0.01, 0.02, 0.00)),
  # Genomförda per månad
  genf_forsta = tibble(
    id    = TG_SPEC_FORSTA,
    n     = c(820, 640, 330, 560, 600, 470, 790, 380, 230),
    a     = c(0.79, 0.90, 0.76, 0.92, 0.89, 0.84, 0.90, 0.72, 0.80),
    tr    = c(-0.05, 0.01, -0.01, 0.00, 0.02, 0.00, 0.01, 0.05, 0.02),
    gap60 = c(0.16, 0.11, 0.17, 0.09, 0.13, 0.14, 0.11, 0.18, 0.15),
    gap30 = c(0.25, 0.25, 0.23, 0.27, 0.26, 0.25, 0.28, 0.21, 0.23)),
  genf_us = tibble(
    id    = TG_SPEC_US,
    n     = c(3400, 520, 480),
    a     = c(0.90, 0.75, 0.73),
    tr    = c(0.02, 0.05, -0.03),
    gap60 = c(0.12, 0.17, 0.16),
    gap30 = c(0.27, 0.21, 0.22)),
  genf_op = tibble(
    id    = TG_SPEC_OP,
    n     = c(310, 260, 120, 170, 420, 110, 15),
    a     = c(0.69, 0.84, 0.75, 0.87, 0.90, 0.78, 0.86),
    tr    = c(-0.09, 0.01, -0.02, 0.00, 0.02, -0.01, 0.00),
    gap60 = c(0.19, 0.16, 0.18, 0.15, 0.17, 0.18, 0.19),
    gap30 = c(0.23, 0.25, 0.23, 0.26, 0.28, 0.23, 0.25)),
  genf_ater = tibble(
    id    = TG_SPEC_FORSTA,
    n     = c(2300, 1500, 1050, 1100, 2100, 900, 2700, 700, 800),
    a     = c(0.78, 0.85, 0.80, 0.87, 0.76, 0.85, 0.83, 0.79, 0.82),
    tr    = c(-0.02, 0.01, 0.00, 0.01, -0.02, 0.01, -0.01, 0.02, 0.00)),
  # Primärvården: genomförda vårdgarantibesök per månad, ungefär efter
  # befolkning (norr till söder)
  pv_bed = tibble(
    id = TG_KOMMUNER,
    n  = c(1650, 1300, 900, 215, 2050, 520),
    a  = c(0.85, 0.91, 0.88, 0.80, 0.86, 0.89),
    tr = c(0.02, 0.01, 0.01, 0.03, 0.02, 0.00)),
  pv_ater = tibble(
    id = TG_KOMMUNER,
    n  = c(2900, 2300, 1600, 380, 3600, 920),
    a  = c(0.86, 0.90, 0.88, 0.83, 0.85, 0.89),
    tr = c(0.01, 0.00, 0.01, 0.02, 0.02, 0.00)),
  bup_vant = tibble(
    id = TG_BUP,
    n  = c(210, 180, 260),
    a  = c(0.47, 0.60, 0.52),
    tr = c(0.20, 0.10, 0.16)),
  bup_genf = tibble(
    id = TG_BUP,
    n  = c(95, 80, 120),
    a  = c(0.55, 0.66, 0.58),
    tr = c(0.17, 0.09, 0.14)),
  bup_nya = tibble(
    id = TG_BUP,
    n  = c(62, 50, 78),
    kv = c(0.97, 1.02, 0.98),
    tr = c(0.08, 0.02, 0.07)),
  akut = tibble(
    id = TG_AKUT,
    n  = c(3300, 4300),
    a4 = c(0.72, 0.63),
    t4 = c(0.01, -0.02),
    a1 = c(0.81, 0.74),
    t1 = c(0.01, 0.01))
)

# Yrkeskategorierna i primärvårdens bedömning: andel av besöken och relativ
# andel inom tre dagar (skalas så att summan stämmer med regionen).
YRKEN <- tibble(
  id    = TG_YRKEN,
  vol   = c(0.42, 0.36, 0.13, 0.05, 0.04),
  rel   = c(0.91, 1.07, 1.02, 0.66, 0.99)
)

# ── Simulering ───────────────────────────────────────────────────────────────

manader <- function() seq(TG_FORSTA_MANAD, TG_SISTA_MANAD, by = "month")

#' En rad per enhet och månad med n och täljare inom 30, 60 och 90 dagar.
#' typ "ko" (väntande) eller "gen" (genomförda) styr säsongen.
sim_granser <- function(p, typ) {
  m <- manader()
  t <- seq_along(m) - 1L
  mo <- manad_nr(m)
  sas_n <- if (typ == "ko") SAS_KO[mo] else SAS_PROD[mo] * cosmic_prod(t)
  sas_a <- if (typ == "ko") SAS_ANDEL_KO[mo] else SAS_ANDEL_GEN[mo]
  purrr::map_dfr(seq_len(nrow(p)), function(i) {
    r <- p[i, ]
    n <- pmax(0L, round(r$n * (1 + 0.04 * t/17) * sas_n * exp(rnorm(length(t), 0, 0.035))))
    a <- klamp(r$a + r$tr * t/17 + sas_a + cosmic_andel(t) + rnorm(length(t), 0, 0.012), 0.15, 0.99)
    an <- andelar_granser(a, r$gap60, r$gap30)
    i90 <- pmin(n, round(n * an$`90`))
    i60 <- pmin(i90, round(n * an$`60`))
    i30 <- pmin(i60, round(n * an$`30`))
    tibble(period = m, enhet_id = r$id, n = n, `30` = i30, `60` = i60, `90` = i90)
  })
}

#' Enkel andel (en gräns) med egen säsong.
sim_andel <- function(p, grans, sas_n, sas_a, a_col = "a", tr_col = "tr", n_sd = 0.035, a_sd = 0.012) {
  m <- manader()
  t <- seq_along(m) - 1L
  mo <- manad_nr(m)
  purrr::map_dfr(seq_len(nrow(p)), function(i) {
    r <- p[i, ]
    n <- pmax(0L, round(r$n * (1 + 0.03 * t/17) * sas_n[mo] * exp(rnorm(length(t), 0, n_sd))))
    a <- klamp(r[[a_col]] + r[[tr_col]] * t/17 + sas_a[mo] + rnorm(length(t), 0, a_sd), 0.15, 0.995)
    ut <- tibble(period = m, enhet_id = r$id, n = n)
    ut[[grans]] <- pmin(n, round(n * a))
    ut
  })
}

#' Summerar enheterna till regionen (id "0013").
lagg_till_region <- function(d) {
  region <- d |>
    group_by(period) |>
    summarise(across(-enhet_id, function(x) sum(x, na.rm = TRUE)), .groups = "drop") |>
    mutate(enhet_id = "0013")
  bind_rows(region, d)
}

#' Fördelar regionens celler på yrkeskategorier så att summan stämmer exakt.
fordela_yrken <- function(region, grans) {
  purrr::map_dfr(seq_len(nrow(region)), function(i) {
    r <- region[i, ]
    vol <- YRKEN$vol * exp(rnorm(nrow(YRKEN), 0, 0.03))
    n <- round(r$n * vol/sum(vol))
    n[1] <- n[1] + (r$n - sum(n))
    ra <- YRKEN$rel * exp(rnorm(nrow(YRKEN), 0, 0.01))
    ra <- ra * (r[[grans]]/r$n)/sum(ra * n/r$n)
    inom <- pmin(n, round(n * pmin(ra, 0.995)))
    # Avrundningsresten på den största kategorin, inom dess n
    inom[1] <- klamp(inom[1] + (r[[grans]] - sum(inom)), 0, n[1])
    ut <- tibble(period = r$period, enhet_id = YRKEN$id, n = n)
    ut[[grans]] <- inom
    ut
  })
}

#' Långt format enligt kontraktet: en rad per cell och gräns.
langt <- function(d, indikator) {
  granskol <- setdiff(names(d), c("period", "enhet_id", "n"))
  d |>
    pivot_longer(all_of(granskol), names_to = "grans", values_to = "antal") |>
    mutate(indikator = indikator)
}

#' Regionens rader ur en fasindikator som en kategori i dimensionen fas.
per_fas <- function(d, fas) d |> filter(enhet_id == "0013") |> mutate(enhet_id = fas)

#' Simulerar alla indikatorer. Returnerar de ORÖRDA cellerna (före röjandekontrollen).
tg_simulera <- function(seed = 20261014) {
  set.seed(seed)
  ut <- list()

  # Specialiserad vård, kön och genomförda (30, 60 och 90 dagar)
  vf <- lagg_till_region(sim_granser(P$vant_forsta, "ko"))
  vu <- lagg_till_region(sim_granser(P$vant_us, "ko"))
  vo <- lagg_till_region(sim_granser(P$vant_op, "ko"))
  gf <- lagg_till_region(sim_granser(P$genf_forsta, "gen"))
  gu <- lagg_till_region(sim_granser(P$genf_us, "gen"))
  go <- lagg_till_region(sim_granser(P$genf_op, "gen"))
  ut$vf <- langt(vf, "tg-vant-forsta")
  ut$vu <- langt(vu, "tg-vant-undersokning")
  ut$vo <- langt(vo, "tg-vant-operation")
  ut$gf <- langt(gf, "tg-genf-forsta")
  ut$gu <- langt(gu, "tg-genf-undersokning")
  ut$go <- langt(go, "tg-genf-operation")

  # Återbesök inom medicinskt måldatum
  ut$va <- langt(lagg_till_region(sim_andel(P$vant_ater, "maldatum", SAS_KO, SAS_ANDEL_KO)), "tg-vant-aterbesok")
  ut$ga <- langt(lagg_till_region(sim_andel(P$genf_ater, "maldatum", SAS_PROD, SAS_ANDEL_GEN)), "tg-genf-aterbesok")

  # Primärvården
  pb <- lagg_till_region(sim_andel(P$pv_bed, "3", SAS_PV_N, SAS_PV_ANDEL))
  py <- fordela_yrken(filter(pb, enhet_id == "0013"), "3")
  ut$pb <- langt(bind_rows(pb, py), "tg-pv-bedomning")
  fl <- sim_andel(tibble(id = "0013", n = 290, a = 0.79, tr = 0.07), "3", SAS_PV_N, SAS_PV_ANDEL, a_sd = 0.018)
  ut$fl <- langt(fl, "tg-pv-forsta-linjen")
  ut$pa <- langt(lagg_till_region(sim_andel(P$pv_ater, "maldatum", SAS_PV_N, SAS_PV_ANDEL * 0.6)), "tg-pv-aterbesok")

  # BUP
  ut$bv <- langt(lagg_till_region(sim_andel(P$bup_vant, "30", SAS_KO, SAS_ANDEL_KO, a_sd = 0.02)), "tg-bup-vant")
  ut$bg <- langt(lagg_till_region(sim_andel(P$bup_genf, "30", SAS_PROD, SAS_ANDEL_GEN, a_sd = 0.025)), "tg-bup-genf")
  # Nya barn i kön (nämnaren) och genomförda första kontakter (täljaren). Kvoten
  # kan överstiga 100 %, då krymper kön.
  m <- manader()
  bn <- purrr::map_dfr(seq_len(nrow(P$bup_nya)), function(i) {
    r <- P$bup_nya[i, ]
    t <- seq_along(m) - 1L
    n <- round(r$n * exp(rnorm(length(t), 0, 0.08)))
    kvot <- klamp(r$kv + r$tr * t/17 + SAS_BUP_KVOT[manad_nr(m)] + rnorm(length(t), 0, 0.05), 0.4, 1.6)
    tibble(period = m, enhet_id = r$id, n = n, taljare = round(n * kvot))
  })
  ut$bb <- langt(lagg_till_region(bn), "tg-bup-balans")

  # Akuten
  ak <- purrr::map_dfr(seq_len(nrow(P$akut)), function(i) {
    r <- P$akut[i, ]
    t <- seq_along(m) - 1L
    mo <- manad_nr(m)
    n <- round(r$n * (1 + 0.03 * t/17) * SAS_AKUT_N[mo] * exp(rnorm(length(t), 0, 0.025)))
    a4 <- klamp(r$a4 + r$t4 * t/17 + SAS_AKUT_AND[mo] + rnorm(length(t), 0, 0.012), 0.2, 0.99)
    a1 <- klamp(r$a1 + r$t1 * t/17 + SAS_AKUT_AND[mo] * 0.6 + rnorm(length(t), 0, 0.012), 0.2, 0.99)
    tibble(period = m, enhet_id = r$id, n = n, `4h` = pmin(n, round(n * a4)), `1h` = pmin(n, round(n * a1)))
  })
  ut$a4 <- langt(lagg_till_region(select(ak, -`1h`)), "tg-akut-vistelse")
  ut$a1 <- langt(lagg_till_region(select(ak, -`4h`)), "tg-akut-bedomning")

  # Kön och kapaciteten: per fas, med regionens tal ur fasindikatorerna så att
  # kapitlet hänger ihop (köns storlek per fas = regionens väntande i fasen).
  ks <- bind_rows(per_fas(vf, "fas-forsta"), per_fas(vu, "fas-undersokning"), per_fas(vo, "fas-operation"))
  ut$ks <- langt(lagg_till_region(ks), "tg-kon-storlek")

  # Köbalans: genomförda (ur fasindikatorerna) mot nya beslut. Beslut =
  # genomförda delat med kvoten, som är låg under sommaren när produktionen
  # faller mer än remisserna.
  FASJUST <- c(`fas-forsta` = 0.005, `fas-undersokning` = 0.015, `fas-operation` = -0.02)
  kb <- bind_rows(per_fas(gf, "fas-forsta"), per_fas(gu, "fas-undersokning"), per_fas(go, "fas-operation")) |>
    select(period, enhet_id, taljare = n) |>
    group_by(enhet_id) |>
    mutate(t = row_number() - 1L,
           kvot = SAS_BALANS[manad_nr(period)] + FASJUST[enhet_id] + cosmic_andel(t) + rnorm(n(), 0, 0.012),
           n = round(taljare/kvot)) |>
    ungroup() |>
    select(period, enhet_id, n, taljare)
  ut$kb <- langt(lagg_till_region(kb), "tg-kon-balans")

  # Bokade av de väntande: en lägre andel i operationskön
  BOK <- c(`fas-forsta` = 0.36, `fas-undersokning` = 0.47, `fas-operation` = 0.29)
  kk <- ks |>
    select(period, enhet_id, n) |>
    group_by(enhet_id) |>
    mutate(t = row_number() - 1L,
           bokad = round(n * klamp(BOK[enhet_id] + 0.03 * t/17 + rnorm(n(), 0, 0.01), 0.05, 0.95))) |>
    ungroup() |>
    select(period, enhet_id, n, bokad)
  ut$kk <- langt(lagg_till_region(kk), "tg-kon-bokade")

  bind_rows(ut) |>
    mutate(period = format(period, "%Y-%m-%d"), n = as.integer(n), antal = as.integer(antal)) |>
    select(period, indikator, enhet_id, grans, n, antal)
}

#' Kub-måttets id för en cells täljare (spårbarhet mot datalagret).
kub_id <- function(indikator, grans) {
  purrr::map2_int(indikator, grans, function(i, g) {
    k <- tg_indikatorer[[i]]$kub
    v <- if (g == "taljare") k$taljare else k$inom[[g]]
    if (is.null(v)) NA_integer_ else as.integer(v)
  })
}

#' Skriver den syntetiska aggregatfilen efter röjandekontroll.
tg_skriv_syntetisk <- function(fil = "data/tillganglighet/aggregat-syntetisk.csv") {
  celler <- tg_simulera()
  kontrollerad <- tg_rojandekontroll(celler, tg_enheter)
  ut <- kontrollerad |>
    mutate(kub_matt_id = kub_id(indikator, grans),
           kalla = vapply(indikator, function(i) tg_indikatorer[[i]]$kub$kalla, character(1)),
           uttag = "2026-10-12",
           syntetisk = TRUE)
  dir.create(dirname(fil), recursive = TRUE, showWarnings = FALSE)
  readr::write_csv(ut, fil, na = "")
  tg_kontrollera_aggregat(tg_las_aggregat(fil), tg_enheter)
  cat(sprintf("Skrev %s: %d rader, %d celler undertryckta\n", fil, nrow(ut),
              nrow(distinct(filter(ut, undertryckt), period, indikator, enhet_id))))
  invisible(ut)
}
