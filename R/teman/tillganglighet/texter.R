# texter.R — Analystexter och huvudpunkter för kapitlet Tillgänglighet.
#
# Ordningen i varje indikators analys (minnet analystext-struktur): läge och
# period, mål, utveckling (föregående månad och samma månad i fjol), sedan
# enheterna eller dimensionen. Inga em dash, inga siffror som redan står i
# figurens titel. Texten genereras per variant, så att gränsen 30, 60 eller 90
# dagar får en egen text.

NBSP <- intToUtf8(160)
MANADER <- c("januari", "februari", "mars", "april", "maj", "juni", "juli",
             "augusti", "september", "oktober", "november", "december")

manad_text <- function(d, ar = TRUE) {
  d <- as.Date(d)
  paste0(MANADER[as.integer(format(d, "%m"))], if (ar) paste0(" ", format(d, "%Y")) else "")
}
decimal <- function(x, d = 1) sub(".", ",", formatC(x, format = "f", digits = d), fixed = TRUE)
pct <- function(x, d = 1) paste0(decimal(x, d), NBSP, "%")
antal_text <- function(x) formatC(round(x), format = "d", big.mark = NBSP)
pe <- function(x) {
  x <- abs(x)
  paste0(decimal(x), " procentenhet", if (round(x, 1) == 1) "" else "er")
}
ordtal <- function(n) {
  ord <- c("en", "två", "tre", "fyra", "fem", "sex", "sju", "åtta", "nio", "tio", "elva", "tolv")
  if (n >= 1 && n <= 12) ord[n] else as.character(n)
}
versal1 <- function(s) paste0(toupper(substr(s, 1, 1)), substr(s, 2, nchar(s)))

#' Gränsen i löptext: "90 dagar", "tre dagar", "medicinskt måldatum".
grans_text <- function(g) {
  switch(as.character(g),
         `3` = "tre dagar", `30` = "30 dagar", `60` = "60 dagar", `90` = "90 dagar",
         `4h` = "fyra timmar", `1h` = "en timme", maldatum = "det medicinska måldatumet",
         bokad = "bokad tid", as.character(g))
}

# ── Första meningen per indikator ────────────────────────────────────────────
# Platshållare: {period} månaden, {n} nämnaren, {t} täljaren, {v} värdet,
# {g} gränsen i löptext, {over} antal över gränsen.
TG_MENING1 <- list(
  "tg-pv-bedomning"      = "Av de {n} vårdgarantibesöken med medicinsk bedömning i primärvården i {period} skedde {v} inom tre dagar.",
  "tg-pv-forsta-linjen"  = "Av de {n} vårdgarantibesöken i första linjen för barn och unga i {period} skedde {v} inom tre dagar.",
  "tg-pv-aterbesok"      = "Av de {n} återbesök i primärvården som genomfördes i {period} skedde {v} senast på det medicinska måldatumet.",
  "tg-vant-forsta"       = "Vid utgången av {period} väntade {n} patienter på en första kontakt i den specialiserade vården, och {v} av dem hade väntat högst {g}.",
  "tg-vant-undersokning" = "Vid utgången av {period} väntade {n} patienter på en undersökning, och {v} av dem hade väntat högst {g}.",
  "tg-vant-operation"    = "Vid utgången av {period} väntade {n} patienter på en operation eller åtgärd, och {v} av dem hade väntat högst {g}.",
  "tg-vant-aterbesok"    = "Vid utgången av {period} väntade {n} patienter på ett återbesök i den specialiserade vården, och för {v} av dem hade det medicinska måldatumet inte passerat.",
  "tg-genf-forsta"       = "Av de {n} första kontakter som genomfördes i {period} skedde {v} inom {g}.",
  "tg-genf-undersokning" = "Av de {n} undersökningar som genomfördes i {period} skedde {v} inom {g}.",
  "tg-genf-operation"    = "Av de {n} operationer och åtgärder som genomfördes i {period} skedde {v} inom {g}.",
  "tg-genf-aterbesok"    = "Av de {n} återbesök i den specialiserade vården som genomfördes i {period} skedde {v} senast på det medicinska måldatumet.",
  "tg-bup-vant"          = "Vid utgången av {period} väntade {n} barn och unga i barn- och ungdomspsykiatrin, och {v} av dem hade väntat högst 30 dagar.",
  "tg-bup-genf"          = "Av de {n} första bedömningar, utredningar och behandlingar som påbörjades i barn- och ungdomspsykiatrin i {period} skedde {v} inom 30 dagar.",
  "tg-bup-balans"        = "I {period} fick {t} barn sin första kontakt i barn- och ungdomspsykiatrin, medan {n} nya barn tillkom i kön. Det motsvarar {v}.",
  "tg-akut-vistelse"     = "Av de {n} besöken på akutmottagningarna i {period} avslutades {v} inom fyra timmar.",
  "tg-akut-bedomning"    = "Av de {n} besöken på akutmottagningarna i {period} bedömdes {v} av hälso- och sjukvårdspersonal inom en timme.",
  "tg-kon-storlek"       = "Vid utgången av {period} väntade {n} patienter på en första kontakt, en undersökning eller en operation i den specialiserade vården, och {over} av dem hade väntat längre än 90 dagar.",
  "tg-kon-balans"        = "I {period} genomfördes {t} första kontakter, undersökningar och operationer, mot {n} nya beslut om sådan vård. Det motsvarar {v}.",
  "tg-kon-bokade"        = "Vid utgången av {period} hade {v} av de {n} väntande i den specialiserade vården en bokad tid."
)

#' Ord för enheterna i löptext.
TG_ENHETSORD <- c(verksamhet = "verksamheterna", kommun = "kommunerna", mottagning = "mottagningarna",
                  sjukhus = "akutmottagningarna", yrkeskategori = "yrkeskategorierna", fas = "faserna")

fyll <- function(mall, ...) {
  v <- list(...)
  for (k in names(v)) mall <- gsub(paste0("{", k, "}"), v[[k]], mall, fixed = TRUE)
  mall
}

#' Förändring i ord för andelar ("ökat med 2,1 procentenheter").
forandring_ord <- function(d, enhet = "procent") {
  if (is.na(d)) return(NA_character_)
  if (enhet == "procent") {
    if (abs(d) < 0.5) return("är i stort sett oförändrad")
    return(paste0(if (d > 0) "har ökat" else "har minskat", " med ", pe(d)))
  }
  rel <- d
  if (abs(rel) < 1) return("är i stort sett oförändrat")
  paste0(if (rel > 0) "har ökat" else "har minskat", " med ", antal_text(abs(rel)))
}

#' Analystexten för en indikator (eller variant). `s` är regionens serie
#' (data.frame med period, varde, n, t, over), `enh_lista` en tabell per grupp
#' (id, namn, varde, n, dold), `ind` katalogposten, `g` gränsen.
tg_analys <- function(ind, g, s, enh_lista, mal) {
  sista <- nrow(s)
  p <- s$period[sista]
  v <- s$varde[sista]
  procent <- ind$typ != "antal"
  vtext <- if (ind$typ == "kvot") paste(pct(v), "av de nytillkomna") else pct(v)
  if (ind$id == "tg-kon-balans") vtext <- pct(v)
  m1 <- fyll(TG_MENING1[[ind$id]],
             period = manad_text(p), n = antal_text(s$n[sista]), t = antal_text(s$t[sista]),
             v = vtext, g = grans_text(g), over = antal_text(s$over[sista]))
  meningar <- m1

  # Mål
  if (!is.na(mal)) {
    d <- v - mal
    meningar <- c(meningar, if (d >= 0) {
      if (ind$typ == "kvot") sprintf("Fler fick vård än som tillkom, så kön krymper%s.",
                                     if (d >= 0.5) sprintf(" (målet är %s)", pct(mal, 0)) else "")
      else sprintf("Målet på %s nås%s.", pct(mal, 0), if (d >= 1) sprintf(" med %s marginal", pe(d)) else "")
    } else {
      if (ind$typ == "kvot") sprintf("Färre fick vård än som tillkom, så kön växer. Målet är %s.", pct(mal, 0))
      else sprintf("Det är %s under målet på %s.", pe(d), pct(mal, 0))
    })
  } else if (ind$typ == "grans" && length(ind$granser) > 1 && g != ind$standard) {
    meningar <- c(meningar, sprintf(
      "Gränsen %s har inget beslutat mål. Den följs inför den skärpta vårdgarantin som föreslås gälla från juli 2028.", grans_text(g)))
  }

  # Utveckling: föregående månad och samma månad i fjol
  if (procent) {
    fg <- if (sista > 1) v - s$varde[sista - 1] else NA
    i_fjol <- which(s$period == seq(as.Date(p), by = "-1 year", length.out = 2)[2])
    fj <- if (length(i_fjol)) v - s$varde[i_fjol] else NA
    subj <- if (ind$typ == "kvot") "Kvoten" else "Andelen"
    if (!is.na(fg) && !is.na(fj)) {
      meningar <- c(meningar, sprintf("%s %s sedan %s och %s i %s.", subj,
                                      forandring_ord(fg), manad_text(s$period[sista - 1], FALSE),
                                      if (abs(fj) < 0.5) "är lika hög som" else paste0("är ", pe(fj), if (fj > 0) " högre än" else " lägre än"),
                                      manad_text(s$period[i_fjol])))
    } else if (!is.na(fg)) {
      meningar <- c(meningar, sprintf("%s %s sedan %s.", subj, forandring_ord(fg), manad_text(s$period[sista - 1], FALSE)))
    }
  } else {
    i_fjol <- which(s$period == seq(as.Date(p), by = "-1 year", length.out = 2)[2])
    if (length(i_fjol)) {
      d <- s$n[sista] - s$n[i_fjol]
      meningar <- c(meningar, sprintf("Kön är %s patienter %s än i %s.", antal_text(abs(d)),
                                      if (d > 0) "längre" else "kortare", manad_text(s$period[i_fjol])))
    }
  }

  # Över gränsen, i antal (kön)
  if (ind$perspektiv == "vantande" && ind$typ == "grans" && !is.na(s$over[sista]) && ind$id != "tg-kon-storlek") {
    i_fjol <- which(s$period == seq(as.Date(p), by = "-1 year", length.out = 2)[2])
    extra <- if (length(i_fjol) && !is.na(s$over[i_fjol])) {
      d <- s$over[sista] - s$over[i_fjol]
      if (abs(d) >= 1) sprintf(", %s %s än för ett år sedan", antal_text(abs(d)), if (d > 0) "fler" else "färre") else ""
    } else ""
    meningar <- c(meningar, sprintf("Av de väntande har %s väntat längre än %s%s.", antal_text(s$over[sista]), grans_text(g), extra))
  }

  # Enheterna och dimensionen (en tabell per grupp)
  n_dold <- 0L
  for (enh in enh_lista) {
    synliga <- enh |> filter(!dold, !is.na(varde))
    ord <- TG_ENHETSORD[[enh$niva[1]]]
    if (nrow(synliga) >= 2 && procent) {
      lag <- synliga[which.min(synliga$varde), ]
      hog <- synliga[which.max(synliga$varde), ]
      if (enh$niva[1] == "yrkeskategori") {
        meningar <- c(meningar, sprintf("Bland %s är andelen lägst för %s (%s) och högst för %s (%s).",
                                        ord, plural(lag$namn), pct(lag$varde), plural(hog$namn), pct(hog$varde)))
      } else {
        meningar <- c(meningar, sprintf("Bland %s har %s lägst %s (%s) och %s högst (%s).", ord, lag$namn,
                                        if (ind$typ == "kvot") "kvot" else "andel", pct(lag$varde), hog$namn, pct(hog$varde)))
      }
    } else if (nrow(synliga) >= 2 && !procent) {
      stor <- synliga[which.max(synliga$n), ]
      meningar <- c(meningar, sprintf("Flest väntar på %s (%s).", tolower(stor$namn), antal_text(stor$n)))
    }
    n_dold <- n_dold + sum(enh$dold)
  }
  if (n_dold > 0) {
    meningar <- c(meningar, sprintf("%s visas inte för %s enligt regeln om minsta antal.",
                                    if (n_dold == 1) "En enhet" else paste(versal1(ordtal(n_dold)), "enheter"),
                                    manad_text(p, FALSE)))
  }
  paste(meningar, collapse = " ")
}

#' Status mot målet: I fas vid målet, Bevaka inom `bevaka` procentenheter under.
tg_status <- function(v, mal, bevaka) {
  if (is.na(mal) || is.na(v)) return(NA_character_)
  if (v >= mal) "gron" else if (v >= mal - bevaka) "gul" else "rod"
}

#' Yrkeskategorins namn i plural, för löptext.
plural <- function(namn) {
  p <- c("Läkare" = "läkare", "Sjuksköterska" = "sjuksköterskor", "Fysioterapeut" = "fysioterapeuter",
         "Psykolog" = "psykologer", "Övriga legitimerade" = "övriga legitimerade", "Övriga" = "övriga legitimerade")
  if (namn %in% names(p)) p[[namn]] else tolower(namn)
}

#' Korta namn för huvudpunkterna.
TG_KORT <- c(
  "tg-pv-bedomning" = "Medicinsk bedömning i primärvården", "tg-pv-forsta-linjen" = "Första linjen för barn och unga",
  "tg-pv-aterbesok" = "Återbesöken i primärvården", "tg-vant-forsta" = "Kön till första kontakt",
  "tg-vant-undersokning" = "Kön till undersökning", "tg-vant-operation" = "Kön till operation eller åtgärd",
  "tg-vant-aterbesok" = "Kön till återbesök", "tg-genf-forsta" = "De genomförda första kontakterna",
  "tg-genf-undersokning" = "De genomförda undersökningarna", "tg-genf-operation" = "De genomförda operationerna",
  "tg-genf-aterbesok" = "De genomförda återbesöken", "tg-bup-vant" = "Kön till barn- och ungdomspsykiatrin",
  "tg-bup-genf" = "Den genomförda vården i barn- och ungdomspsykiatrin", "tg-bup-balans" = "Balansen i barn- och ungdomspsykiatrin",
  "tg-akut-vistelse" = "Vistelsetiden på akutmottagningarna", "tg-akut-bedomning" = "Bedömningen på akutmottagningarna")

#' Högst sex huvudpunkter för Det viktigaste, varje indikator högst en gång.
#' `rader` per indikator: id, namn, typ, varde, mal, status, fj (förändring sedan
#' samma månad i fjol), period, n, n_fjol, samsta_enhet, samsta_varde.
tg_huvudpunkter <- function(rader) {
  punkter <- list()
  anvanda <- character(0)
  lagg <- function(text, id, ton) {
    punkter[[length(punkter) + 1]] <<- list(text = text, kpi_id = id, ton = ton)
    anvanda <<- c(anvanda, id)
  }
  kort <- function(id) TG_KORT[[id]]

  # 1. Längst från målet
  avv <- rader |> filter(status == "rod", typ != "kvot") |> mutate(gap = mal - varde) |> arrange(desc(gap))
  if (nrow(avv)) {
    r <- avv[1, ]
    lagg(sprintf("%s ligger längst från målet: %s mot målet %s.", kort(r$id), pct(r$varde), pct(r$mal, 0)), r$id, "negativ")
  }
  # 2 och 3. Störst förbättring och försämring på ett år
  ar <- rader |> filter(!is.na(fj), !is.na(mal), typ != "kvot")
  forb <- ar |> filter(!(id %in% anvanda), fj >= 2) |> arrange(desc(fj))
  if (nrow(forb)) lagg(sprintf("%s har förbättrats mest på ett år, med %s.", kort(forb$id[1]), pe(forb$fj[1])), forb$id[1], "positiv")
  fors <- ar |> filter(!(id %in% anvanda), fj <= -2) |> arrange(fj)
  if (nrow(fors)) lagg(sprintf("%s har försämrats mest på ett år, med %s.", kort(fors$id[1]), pe(fors$fj[1])), fors$id[1], "negativ")
  # 4. Den enhet som drar ned operationskön
  op <- rader |> filter(id == "tg-vant-operation", !(id %in% anvanda))
  if (nrow(op) && !is.na(op$samsta_enhet)) {
    lagg(sprintf("I kön till operation har %s lägst andel som väntat högst 90 dagar, %s.", op$samsta_enhet, pct(op$samsta_varde)), op$id, "negativ")
  }
  # 5. Köns storlek
  ks <- rader |> filter(id == "tg-kon-storlek")
  if (nrow(ks) && !is.na(ks$n_fjol)) {
    d <- 100 * (ks$n - ks$n_fjol)/ks$n_fjol
    lagg(sprintf("Kön till den specialiserade vården är %s än för ett år sedan, %s patienter.",
                 if (abs(d) < 1) "lika lång som" else paste0(decimal(abs(d), 0), NBSP, "%", if (d > 0) " längre" else " kortare"),
                 antal_text(ks$n)), ks$id, if (d > 1) "negativ" else "neutral")
  }
  # 6. Köbalansen
  kb <- rader |> filter(id == "tg-kon-balans")
  if (nrow(kb)) {
    lagg(sprintf("Köbalansen var %s i %s: %s.", pct(kb$varde), manad_text(kb$period, FALSE),
                 if (kb$varde >= 100) "fler fick vård än som tillkom" else "färre fick vård än som tillkom"),
         kb$id, if (kb$varde >= 100) "positiv" else "negativ")
  }
  head(punkter, 6)
}
