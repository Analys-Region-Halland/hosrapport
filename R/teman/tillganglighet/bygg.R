# bygg.R — Från aggregatfilen till kapitlets JSON (kontrakt v2).
#
#   aggregatfil (syntetisk eller riktig, samma format)
#     → tg_kontrollera_aggregat()   stoppar om reglerna för minsta antal brutits
#     → serier per indikator, enhet och gräns, status mot mål, väntetidsprofil
#     → analystexter (texter.R), faktablock (fakta.R), huvudpunkter
#     → app/public/data/manad-tillganglighet.json + kapitlets post i index.json
#
# Vilken fil som läses: miljövariabeln TILLGANGLIGHET_AGGREGAT, annars den
# syntetiska. Under vägval B (inget riktigt data i AI-miljön) körs samma kod
# lokalt i regionens miljö med variabeln satt till det riktiga uttaget.
#
# Körs av R/exportera.R (hela pipelinen) eller fristående:
#   Rscript R/teman/tillganglighet/kor.R

source("R/teman/tillganglighet/katalog.R")
source("R/teman/tillganglighet/rojandekontroll.R")
source("R/teman/tillganglighet/texter.R")
source("R/teman/tillganglighet/fakta.R")
source("R/teman/tillganglighet/uppsattning.R")

TG_KAPITEL_ID <- "tillganglighet"
TG_KAPITEL_NAMN <- "Tillgänglighet och vårdgaranti"
TG_SYNTETISK_FIL <- "data/tillganglighet/aggregat-syntetisk.csv"

tg_aggregatfil <- function() {
  f <- Sys.getenv("TILLGANGLIGHET_AGGREGAT", "")
  if (nzchar(f)) f else TG_SYNTETISK_FIL
}

# ── Serier ───────────────────────────────────────────────────────────────────

#' Värdet i en cell enligt indikatorns typ.
cell_varde <- function(typ, n, antal) {
  if (typ == "antal") return(as.numeric(n))
  ifelse(is.na(n) | n == 0, NA_real_, 100 * antal/n)
}

#' En enhets serie för en gräns: period, varde, n, t (täljare), over, dold.
enhetsserie <- function(d, ind, enhet, g) {
  rad_n <- d |> filter(enhet_id == enhet) |> distinct(period, n, undertryckt)
  if (!nrow(rad_n)) return(NULL)
  tal <- if (ind$typ == "antal") {
    d |> filter(enhet_id == enhet, grans == "90") |> select(period, t = antal)
  } else {
    d |> filter(enhet_id == enhet, grans == g) |> select(period, t = antal)
  }
  rad_n |>
    left_join(tal, by = "period") |>
    arrange(period) |>
    mutate(varde = cell_varde(ind$typ, n, t),
           over = if (ind$typ %in% c("grans", "maldatum", "antal") && ind$typ != "andel") n - t else NA_integer_)
}

avrunda <- function(v, typ) if (typ == "antal") round(v) else round(v, 1)

#' EnhetSerie i JSON-form.
serie_json <- function(s, ind, mal) {
  med <- which(!is.na(s$varde))
  sista <- if (length(med)) max(med) else NA
  ut <- list(
    senaste = if (is.na(sista)) NA else avrunda(s$varde[sista], ind$typ),
    tidsserie = lapply(seq_len(nrow(s)), function(i) {
      p <- list(period = s$period[i], varde = if (is.na(s$varde[i])) NA else avrunda(s$varde[i], ind$typ))
      if (!is.na(s$n[i])) p$n <- s$n[i]
      if (isTRUE(s$undertryckt[i])) p$undertryckt <- TRUE
      p
    })
  )
  if (!is.na(sista) && sista > 1 && !is.na(s$varde[sista - 1])) {
    ut$forandring <- avrunda(s$varde[sista] - s$varde[sista - 1], ind$typ)
  }
  st <- tg_status(if (is.na(sista)) NA else round(s$varde[sista], 1), mal, ind$bevaka %||% 5)
  if (!is.na(st)) ut$status <- st
  ut
}

# ── En indikator ─────────────────────────────────────────────────────────────

TG_FORMAT <- list(
  procent = list(enhet = "procent", decimaler = 1L, etikett = "%"),
  antal   = list(enhet = "antal", decimaler = 0L, etikett = "")
)

TG_KALLA <- list(
  id = "datalager-tillganglighet",
  namn = "Regionens datalager, modellen Tillgänglighet",
  huvudman = "Region Halland",
  typ = "Regionens egna system",
  om = paste("Väntetider ur journalsystemet Cosmic, sammanställda i regionens datalager. Månadsvärdena kommer ur",
             "den frysta tabellen, som låses när månaden rapporteras. Exempeldata tills uttaget är på plats."),
  uppdatering = "Månadsvis"
)

#' Enheterna (org) och dimensionskategorierna en indikator redovisar.
indikatorns_enheter <- function(ind) c(ind$enheter, ind$dimension)

#' Senaste värdena för en grupp enheter (för analystexten).
senaste_for <- function(serier, ids, d_sista) {
  if (!length(ids)) return(tibble())
  purrr::map_dfr(ids, function(id) {
    s <- serier[[id]]
    if (is.null(s)) return(NULL)
    r <- s[nrow(s), ]
    e <- tg_enheter[tg_enheter$id == id, ]
    tibble(id = id, namn = coalesce(e$kortnamn, e$namn), niva = e$niva,
           varde = r$varde, n = r$n, dold = isTRUE(r$undertryckt))
  })
}

#' Kpi-objektet för en indikator och en gräns (utan varianter och profil).
kpi_for_grans <- function(d, ind, g, ar_standard) {
  mal <- if (ar_standard) ind$mal %||% NA else NA
  ids <- c("0013", indikatorns_enheter(ind))
  serier <- purrr::set_names(lapply(ids, function(id) enhetsserie(d, ind, id, g)), ids)
  serier <- Filter(Negate(is.null), serier)
  region <- serier[["0013"]]

  enh_lista <- list(senaste_for(serier, ind$enheter), senaste_for(serier, ind$dimension))
  enh_lista <- Filter(nrow, enh_lista)
  analys <- tg_analys(ind, g, region, enh_lista, mal)

  beskr <- gsub("{g}", sub(" dagar", "", grans_text(g)), ind$matt_kort, fixed = TRUE)
  noter <- list(list(typ = "fotnot", text = "Serien börjar i april 2025, när journalsystemet Cosmic infördes. Tidigare månader är inte jämförbara."))
  if (any(d$undertryckt[d$enhet_id %in% ids])) {
    noter <- c(noter, list(list(typ = "undertryckt", begrepp_id = "minsta-antal",
      text = sprintf("Värden som bygger på färre än %d patienter visas inte, och inte heller värden som annars skulle göra det möjligt att räkna fram dem.", TG_MIN_N))))
  }
  if (ind$kub$kalla == "dag") {
    noter <- c(noter, list(list(typ = "fotnot", text = "Måttet finns bara i datalagrets dagliga tabell och kan ändras i efterhand när registreringar rättas.")))
  }
  if (!ar_standard) {
    noter <- c(noter, list(list(typ = "fotnot", text = "Skuggmått inför den skärpta vårdgarantin som föreslås i SOU 2026:38. Inget mål är beslutat.")))
  }

  status <- tg_status(round(region$varde[nrow(region)], 1), mal, ind$bevaka %||% 5)
  kpi <- list(
    id = if (ar_standard) ind$id else paste0(ind$id, "-", g),
    namn = ind$namn,
    format = if (ind$typ == "antal") TG_FORMAT$antal else TG_FORMAT$procent,
    aggregering = if (ind$typ == "antal") "summa" else "andel",
    riktning = if (is.na(ind$mal %||% NA)) "neutral" else "hog",
    status = if (is.na(status)) NA else status,
    mal = mal,
    fokus = "0013",
    beskrivning = beskr,
    analystext = analys,
    kalla = TG_KALLA,
    noter = noter,
    serier = lapply(serier, serie_json, ind = ind, mal = mal)
  )
  f <- tg_fakta_for(ind$id)
  if (!is.null(f)) {
    # Varianten beskriver sin egen gräns i första meningen (figurens undertitel)
    if (!ar_standard) f$matt <- sub("högst 90 dagar", paste("högst", g, "dagar"), f$matt, fixed = TRUE)
    kpi$fakta <- f
  }
  # Rutan om datalagret och redovisningen (varianterna ärver indikatorns)
  if (ar_standard) {
    u <- tg_uppsattning_for(ind)
    if (!is.null(u)) kpi$uppsattning <- u
  }
  # Jämförelse: föregående månad, för Läget i korthet
  n <- nrow(region)
  if (n > 1 && !is.na(region$varde[n - 1])) {
    kpi$jamforelse <- list(typ = "foregaende_period", varde = avrunda(region$varde[n - 1], ind$typ),
                           period = region$period[n - 1])
  }
  attr(kpi, "region") <- region
  attr(kpi, "serier") <- serier
  kpi
}

#' Väntetidsprofilen: antal per intervall och enhet och månad.
profil_for <- function(d, ind) {
  ids <- c("0013", ind$enheter)
  segment <- list(list(id = "0-30", etikett = "0–30 dagar"), list(id = "31-60", etikett = "31–60 dagar"),
                  list(id = "61-90", etikett = "61–90 dagar"), list(id = "over-90", etikett = "Över 90 dagar"))
  serier <- lapply(ids, function(id) {
    w <- d |> filter(enhet_id == id, grans %in% c("30", "60", "90")) |>
      select(period, n, grans, antal, undertryckt) |>
      pivot_wider(names_from = grans, values_from = antal) |>
      arrange(period)
    if (!nrow(w)) return(NULL)
    lapply(seq_len(nrow(w)), function(i) {
      r <- w[i, ]
      if (isTRUE(r$undertryckt)) return(list(period = r$period, antal = NA, undertryckt = TRUE))
      if (is.na(r$n)) return(list(period = r$period, antal = NA))
      list(period = r$period, antal = c(r$`30`, r$`60` - r$`30`, r$`90` - r$`60`, r$n - r$`90`))
    })
  })
  names(serier) <- ids
  list(segment = segment, serier = Filter(Negate(is.null), serier))
}

#' Hela indikatorn: standardgränsen som kpi, övriga gränser som varianter.
bygg_indikator <- function(d_alla, ind) {
  d <- d_alla |> filter(indikator == ind$id)
  g_std <- as.character(ind$standard %||% (if (ind$typ == "kvot") "taljare" else names(ind$kub$inom)[1]))
  kpi <- kpi_for_grans(d, ind, g_std, TRUE)
  if (ind$typ == "grans" && length(ind$granser) > 1) {
    kpi$varianter <- list(
      etikett = "Väntat högst",
      standard = g_std,
      val = lapply(as.character(ind$granser), function(g) {
        v <- list(id = g, etikett = paste(g, "dagar"))
        if (g == g_std) {
          v$beskrivning <- "Vårdgarantin"
        } else {
          v$beskrivning <- "Skuggmått 2028"
          k <- kpi_for_grans(d, ind, g, FALSE)
          attr(k, "region") <- NULL; attr(k, "serier") <- NULL
          v$kpi <- k
        }
        v
      })
    )
  }
  if (isTRUE(ind$profil)) kpi$profil <- profil_for(d, ind)
  kpi
}

# ── Kapitlet ─────────────────────────────────────────────────────────────────

TG_OM_STATISTIKEN <- c(
  "Kapitlet följer tillgängligheten i Region Halland månad för månad, ur regionens eget datalager. Det finns inga jämförelser med andra regioner; måtten jämförs med regionens mål, med föregående månad och med samma månad året innan.",
  "Månadsvärdena kommer ur datalagrets frysta tabell. Den låses när en månad rapporteras, så att siffrorna inte ändras när registreringar rättas i efterhand. Köbalansen och andelen bokade finns bara i den dagliga tabellen och kan därför ändras.",
  "Väntande räknas den sista dagen i månaden och visar kön. Genomförda räknas under hela månaden och visar hur länge de som fick vård hade väntat. Väntetiden räknas i dagar från beslut om vård till den dag vården ges. Medicinskt orsakad väntan och särskilt orsakad väntan (bara i barn- och ungdomspsykiatrin) räknas inte. Patientvald väntan räknas till och med gränsen men inte därefter.",
  "Serien börjar i april 2025, när journalsystemet Cosmic infördes. Månaderna före kommer ur ett annat system och är inte jämförbara.",
  "Gränserna 30 och 60 dagar är skuggmått inför den skärpta vårdgarantin som föreslås i SOU 2026:38 och kan gälla från juli 2028. De har inga beslutade mål och därför ingen status.",
  sprintf("Inga uppgifter om enskilda patienter lämnar regionens miljö; kapitlet bygger på antal per enhet och månad. Ett värde som bygger på färre än %d patienter visas inte, och inte heller ett värde som annars skulle göra det möjligt att räkna fram ett dolt värde ur regionens total. Regeln gäller lika på alla nivåer.", TG_MIN_N),
  "Målvärdena är exempel tills regionen har beslutat mål per indikator. För barn- och ungdomspsykiatrin motsvarar 80 procent grundnivån i statens prestationsbaserade medel för 2026.",
  "Siffrorna i kapitlet är syntetiska exempeldata. De visar hur kapitlet fungerar och säger ingenting om tillgängligheten i Halland."
)

#' Bygger kapitlet. Returnerar list(sektion, summering).
bygg_tillganglighet <- function(fil = tg_aggregatfil()) {
  d <- tg_las_aggregat(fil)
  tg_kontrollera_aggregat(d, tg_enheter)
  syntetisk <- all(d$syntetisk)

  kpier <- lapply(tg_indikatorer, bygg_indikator, d_alla = d)
  sista <- max(d$period)

  # Huvudpunkter ur standardvarianterna
  rader <- purrr::map_dfr(tg_indikatorer, function(ind) {
    k <- kpier[[ind$id]]
    reg <- k$serier[["0013"]]$tidsserie
    v <- reg[[length(reg)]]$varde
    fj <- if (length(reg) > 12) v - reg[[length(reg) - 12]]$varde else NA
    nf <- if (length(reg) > 12) reg[[length(reg) - 12]]$n %||% NA else NA
    org <- setdiff(names(k$serier), c("0013", ind$dimension))
    sam <- if (length(org)) {
      s <- purrr::map_dfr(org, function(id) tibble(id = id, v = k$serier[[id]]$senaste %||% NA)) |> filter(!is.na(v)) |> arrange(v)
      if (nrow(s)) s[1, ] else NULL
    } else NULL
    e <- if (!is.null(sam)) tg_enheter[tg_enheter$id == sam$id, ] else NULL
    tibble(id = ind$id, namn = ind$namn, typ = ind$typ, varde = v, mal = ind$mal %||% NA,
           status = if (is.na(k$status %||% NA)) NA_character_ else k$status, fj = fj,
           period = reg[[length(reg)]]$period, n = reg[[length(reg)]]$n %||% NA, n_fjol = nf,
           samsta_enhet = if (is.null(e)) NA_character_ else coalesce(e$kortnamn, e$namn),
           samsta_varde = if (is.null(sam)) NA_real_ else sam$v)
  })
  huvudpunkter <- tg_huvudpunkter(rader)

  anvanda <- unique(unlist(lapply(kpier, function(k) names(k$serier))))
  enheter <- tg_enheter |> filter(id %in% anvanda)
  enheter_json <- lapply(seq_len(nrow(enheter)), function(i) {
    e <- enheter[i, ]
    ut <- list(id = e$id, namn = e$namn, niva = e$niva, parent_id = if (is.na(e$parent_id)) NA else e$parent_id)
    if (!is.na(e$kortnamn)) ut$kortnamn <- e$kortnamn
    if (!is.na(e$ordning)) ut$ordning <- e$ordning
    ut
  })

  avsnitt <- lapply(seq_len(nrow(tg_avsnitt)), function(i) {
    a <- tg_avsnitt[i, ]
    list(id = a$id, namn = a$namn, dek = a$dek,
         kpi_ids = unname(vapply(Filter(function(x) x$avsnitt == a$id, tg_indikatorer), `[[`, "", "id")))
  })

  nasta <- as.Date(sista) + months(2) + 15
  sektion <- list(
    kontrakt_version = 2L,
    id = TG_KAPITEL_ID,
    namn = TG_KAPITEL_NAMN,
    dek = "Väntetider och vårdgaranti månad för månad, ur regionens eget datalager. Kön och den genomförda vården redovisas för sig, och varje gräns är ett val i samma indikator.",
    period = list(iso = sista, text = manad_text(sista)),
    nasta_period = list(datum = format(nasta), etikett = format(nasta)),
    syntetisk = syntetisk,
    min_n = TG_MIN_N,
    enheter = enheter_json,
    avsnitt = avsnitt,
    huvudpunkter = huvudpunkter,
    inledning = TG_OM_STATISTIKEN,
    kallor = list(c(TG_KALLA, list(n_indikatorer = length(kpier)))),
    kpier = unname(kpier)
  )

  status <- vapply(kpier, function(k) if (is.na(k$status %||% NA)) NA_character_ else k$status, "")
  summering <- list(
    id = TG_KAPITEL_ID, namn = TG_KAPITEL_NAMN, n_kpier = length(kpier), n_delar = length(avsnitt),
    status = list(gron = sum(status == "gron", na.rm = TRUE), gul = sum(status == "gul", na.rm = TRUE),
                  rod = sum(status == "rod", na.rm = TRUE)),
    period = manad_text(sista),
    nasta_period = list(datum = format(nasta), etikett = format(nasta))
  )
  list(sektion = sektion, summering = summering)
}

tg_json <- function(obj) jsonlite::toJSON(obj, auto_unbox = TRUE, pretty = FALSE, na = "null", null = "null", digits = NA)

#' Skriver kapitlets fil och lägger kapitlet i manifestets månadsvy.
#' `manifest` = manifestet som lista (exportera.R) eller NULL för att läsa och
#' skriva index.json på plats (fristående körning).
tg_exportera <- function(out_dir = "app/public/data", manifest = NULL) {
  b <- bygg_tillganglighet()
  write(tg_json(b$sektion), file.path(out_dir, paste0("manad-", TG_KAPITEL_ID, ".json")))
  pa_plats <- is.null(manifest)
  if (pa_plats) manifest <- jsonlite::fromJSON(file.path(out_dir, "index.json"), simplifyVector = FALSE)
  if (is.null(manifest$manad)) stop("Manifestet saknar månadsvyn", call. = FALSE)
  sek <- Filter(function(s) !identical(s$id, TG_KAPITEL_ID), manifest$manad$sektioner)
  manifest$manad$sektioner <- c(sek, list(b$summering))
  if (pa_plats) write(tg_json(manifest), file.path(out_dir, "index.json"))
  cat(sprintf("Tillgänglighet: %d indikatorer, period %s, status %d/%d/%d\n", b$summering$n_kpier,
              b$summering$period, b$summering$status$gron, b$summering$status$gul, b$summering$status$rod))
  invisible(manifest)
}
