# bygg.R: rapportens kapitel på öppna data
#
# oppna_sektioner(kolada_sektioner, vy)
#   "ar"       de åtta kapitlen i indelning.R: SKR-rapportens 76 indikatorer, de
#              nya måtten i katalog.R och en källväljare där det finns flera källor
#   "kvartal"  samma kapitel med de mått som finns per kvartal
#   "manad"    samma kapitel med de mått som finns per månad
#
# Ett kapitel, ett mått, flera perioder (2026-12-17). Alla mått finns i
# årskapitlet. Varje mått säger vilka kortare perioder det också finns i
# (upplosningar), och läsaren byter period i figuren. Mått som källan bara ger
# per kvartal eller månad ligger med sin egen period (fältet vy). Filerna per
# kvartal och månad är därför inga egna kapitel: de hämtas när läsaren byter
# period och listas inte i manifestet (hor_till).
#
# Mått som inte ingår i SKR:s rapport har tillagg = TRUE. Läget på startsidan
# räknar bara rapportens egna, så att det betyder samma sak när kapitlen växer.
#
# Data (hämtas av skripten i R/hamta/, läses bara här):
#   data/oppen/vis.rds, vis-definitioner.rds   Vården i siffror
#   data/oppen/sos-vantetider.rds              Socialstyrelsens statistikdatabas
#   data/oppen/resurser.rds, behov.rds         Kolada, SKR, SCB, Folkhälsomyndigheten med flera
#
# Ingen siffra räknas om utom i två fall, och båda står i en not under figuren:
#   - årsvärden som källan inte ger räknas ur månaderna (ars_regel i katalogen)
#   - uppenbara fel i källan och värden på färre än tio fall visas inte (oppna_fel)

source("R/gemensam/regional-kpi.R")
source("R/teman/oppen/katalog.R")
source("R/teman/oppen/kallor.R")
source("R/teman/oppen/indelning.R")

OPPEN_ALDST <- list(ar = as.Date("2023-01-01"), kvartal = as.Date("2025-07-01"), manad = as.Date("2025-10-01"))
OPPEN_FRAN  <- list(ar = as.Date("2016-01-01"), kvartal = as.Date("2019-01-01"), manad = as.Date("2021-01-01"))

# Regionen bytte vårdinformationssystem den 29 mars 2025. Socialstyrelsen anger
# att uppgifter efter bytena ska användas med försiktighet.
OPPEN_BROTT <- list(
  datum  = as.Date("2025-04-01"),
  forsta = list(ar = "2025-01-01", kvartal = "2025-04-01", manad = "2025-04-01"),
  text   = "Region Halland bytte vårdinformationssystem i slutet av mars 2025. Jämför värden före och efter bytet med försiktighet.",
  mening = "Regionen bytte vårdinformationssystem i mars 2025, vilket kan påverka jämförelsen bakåt.")
# SKR markerar bytet i vårdplatserna också: Hallands överbeläggningar i psykiatrin
# går från 0,1 till 14,7 per 100 vårdplatser mellan mars och april 2025.
# Primärvårdskvalitet (pvq) läses ur samma system: blodförtunnande behandling vid
# förmaksflimmer går från 90 till 64 procent sommaren 2025 och tillbaka till 95.
OPPEN_BROTT_KALLOR <- c("vantetider", "utskrivningsklara", "vtdb", "vardplatser", "pvq")

OPPEN_TILLAGG <- paste0(
  "Kapitlet är utbyggt med öppna mått utöver dem i SKR:s rapport. De kommer främst ur Vården i siffror, som samlar ",
  "uppgifter från kvalitetsregister, hälsodataregister och regionernas egen rapportering, och ur Socialstyrelsens ",
  "statistikdatabas. Måtten rangordnas på samma sätt som rapportens egna, och källan står under varje figur. Läget på ",
  "startsidan och i sammanfattningen räknar bara rapportens egna indikatorer.")

OPPEN_PERIODTEXT <- paste0(
  "Årsvärden är grunden, eftersom de jämnar ut säsonger och finns för flest mått. Många mått finns också per kvartal eller ",
  "månad, ofta med nyare värden, och då går det att byta period i figuren. Läget och analysen följer med, och en månad jämförs ",
  "med samma månad året före. Där två källor ger olika tal för samma sak går det på samma sätt att växla mellan dem.")

OPPEN_VIA <- list(
  list(namn = "Vården i siffror", huvudman = "Sveriges Kommuner och Regioner", typ = "Öppen databas",
       om = "Samlar mått ur kvalitetsregister, hälsodataregister och regionernas rapportering och publicerar dem per region och enhet.",
       url = "https://vardenisiffror.se"),
  list(namn = "Statistikdatabasen", huvudman = "Socialstyrelsen", typ = "Öppen databas",
       om = "Socialstyrelsens öppna databas med officiell statistik om hälsa och sjukvård, bland annat väntetider per region och månad.",
       url = "https://sdb.socialstyrelsen.se"))

# ── Data i gemensam form ────────────────────────────────────────────────────

oppna_data <- function() {
  def <- readRDS("data/oppen/vis-definitioner.rds")
  matt <- oppna_matt()
  names(matt) <- vapply(matt, function(x) x$id, "")
  vis <- readRDS("data/oppen/vis.rds")
  vis <- vis[!is.na(vis$varde) & vis$upplosning %in% c("ar", "kvartal", "manad"), ]
  sos <- readRDS("data/oppen/sos-vantetider.rds")
  namn <- unique(vis[vis$niva == "region", c("enhet_id", "enhet")])
  sos <- tibble(matt = sos$matt, niva = ifelse(sos$region_id == RK_RIKET, "riket", "region"), enhet_id = sos$region_id,
                enhet = namn$enhet[match(sos$region_id, namn$enhet_id)], period = sos$period, upplosning = "manad",
                varde = sos$varde, n = sos$n)
  # Andelen som väntat längre än 180 dagar: antalet över 180 genom alla väntande
  for (slag in c("besok", "operation")) {
    lang <- sos[sos$matt == paste0("vantande-", slag, "-over-180"), ]
    alla <- sos[sos$matt == paste0("vantande-", slag, "-antal"), ]
    i <- match(paste(lang$enhet_id, lang$period), paste(alla$enhet_id, alla$period))
    lang$matt <- paste0("vantande-", slag, "-lang"); lang$n <- alla$varde[i]; lang$varde <- 100*lang$varde/alla$varde[i]
    sos <- rbind(sos, lang[!is.na(lang$varde), ])
  }
  # Barn- och ungdomspsykiatrin: utredning och behandling tillsammans, viktat med
  # antalet, som SKR-rapportens mått
  bup <- sos[sos$matt %in% c("bup-utredning-30", "bup-behandling-30") & !is.na(sos$n) & sos$n > 0, ] |>
    group_by(niva, enhet_id, enhet, period, upplosning) |>
    summarise(varde = sum(varde*n)/sum(n), n = sum(n), .groups = "drop")
  bup$matt <- "bup-start-30"
  sos <- rbind(sos, bup[, names(sos)])
  list(matt = matt, def = def, vis = vis[, names(sos)], sos = sos,
       sos_meta = readRDS("data/oppen/sos-vantetider-meta.rds"),
       res = bind_rows(lapply(c("resurser", "behov"), function(f) {
         r <- readRDS(paste0("data/oppen/", f, ".rds"))
         tibble(matt = r$matt, niva = ifelse(r$region_id == RK_RIKET, "riket", "region"), enhet_id = r$region_id,
                enhet = namn$enhet[match(r$region_id, namn$enhet_id)], period = r$period, upplosning = r$upplosning,
                varde = r$varde, n = r$n)
       })),
       res_meta = bind_rows(readRDS("data/oppen/resurser-meta.rds"), readRDS("data/oppen/behov-meta.rds")),
       par = readRDS("data/oppen/vis-kolada-par.rds"),
       regionnamn = as.list(setNames(namn$enhet, namn$enhet_id)))
}

#' Kända fel i källan för en region under en period. `id` är ett mönster för
#' måttens id, `fran` och `till` är månader. `region` kan vara flera, även riket
#' (0000), och med `upplosning` gäller felet bara den.
#'
#' Påverkbar slutenvård: i nio regioner, bland dem Halland, faller talet samtidigt
#' till en bråkdel från november 2025 till april 2026 (Halland från 188 till 29 per
#' 100 000) och är tillbaka i maj. Uppsala, Östergötland, Gotland och de andra ligger
#' kvar. Årsvärdet 2025 innehåller de två sista månaderna och är därför också för lågt.
PAVERKBAR_REGIONER <- c("0004", "0010", "0013", "0018", "0020", "0021", "0022", "0024", "0025")
OPPEN_KANDA_FEL <- list(
  list(id = "^paverkbar-65$", region = PAVERKBAR_REGIONER, fran = "2025-11-01", till = "2026-04-01", upplosning = "manad",
       mer = "Rikets värden för de månaderna innehåller dem och är därför för låga."),
  list(id = "^paverkbar-65$", region = "0020", fran = "2025-10-01", till = "2025-10-01", upplosning = "manad"),
  list(id = "^paverkbar-65$", region = PAVERKBAR_REGIONER, fran = "2025-01-01", till = "2025-01-01", upplosning = "ar",
       mer = "Rikets värde för 2025 innehåller dem och är därför för lågt."),
  list(id = "^paverkbar-65$", region = "0004", fran = "2026-06-01", till = "2026-06-01", upplosning = "manad"),
  # 0 procent av nästan 20 000 väntande skulle ha väntat högst 90 dagar, och
  # andelen som väntat över 180 dagar går från 31 till 81 procent
  list(id = "^(vantande|vb-|vo-|lang-vantan)", region = "0018", fran = "2026-09-01", till = "2026-10-01"),
  # En sjättedel av de väntande är kvar, och alla har väntat över 180 dagar
  list(id = "^(vantande|lang-vantan)", region = "0021", fran = "2025-12-01", till = "2025-12-01"),
  # 53 till 72 av 100 vårdplatser överbelagda, med samma tal för utlokaliserade
  # (rikets andel utlokaliserade går samtidigt från 0,3 till 0,7 och tillbaka)
  list(id = "^(overbel|utlok)-psykiatri$", region = "0010", fran = "2026-02-01", till = "2026-09-01",
       mer = "Rikets värden för de månaderna innehåller dem."),
  # Index 100 av 100 för både riket och Stockholm 2016. Nästa mätning, 2018, ger
  # omkring 82 för Stockholm
  list(id = "^mott-information$", region = c("0000", "0001"), fran = "2016-01-01", till = "2016-01-01"))

OPPEN_MINSTA_ANTAL <- 10

#' Värden som inte visas, i två slag som redovisas i var sin not.
#'   bort  uppenbara fel: OPPEN_KANDA_FEL, noll där regionen annars ligger högt, och
#'         noll procent av minst hundra fall i ett mått där högre är bättre
#'   sma   för litet underlag: färre än tio fall, mindre än fem procent av enhetens
#'         vanliga antal, eller för primärvårdens register en månad där antalet är
#'         under hälften av månaderna före och efter (en ofullständig leverans)
oppna_fel <- function(d, x) {
  region <- d$niva == "region"
  enhet <- paste(d$niva, d$enhet_id)
  # Regionens egen nivå avgör: en region som alltid ligger nära noll har inget fel
  egen <- ave(d$varde, enhet, FUN = median)
  bort <- d$niva %in% c("region", "riket") & d$varde == 0 & egen > 30 & (is.na(d$n) | d$n >= 50)
  if (x$riktning == "hog" && x$enhet == "procent") bort <- bort | (region & d$varde == 0 & !is.na(d$n) & d$n >= 100)
  mer <- NULL
  for (fel in OPPEN_KANDA_FEL) if (grepl(fel$id, x$id)) {
    traff <- d$niva %in% c("region", "riket") & d$enhet_id %in% fel$region & d$period >= as.Date(fel$fran) & d$period <= as.Date(fel$till) &
      (is.null(fel$upplosning) | d$upplosning %in% fel$upplosning)
    if (any(traff)) mer <- c(mer, fel$mer)
    bort <- bort | traff
  }

  sma <- !is.na(d$n) & d$n < 0
  if (x$enhet %in% c("procent", "index1")) {
    vanligt <- ave(d$n, enhet, FUN = function(v) median(v, na.rm = TRUE))
    sma <- sma | (!is.na(d$n) & (d$n < OPPEN_MINSTA_ANTAL | d$n < 0.05*vanligt))
    if (identical(x$kalla, "pvq")) {
      ordning <- order(enhet, d$period)
      nara <- function(v, steg) if (steg > 0) c(v[-1], NA) else c(NA, v[-length(v)])
      halv <- logical(nrow(d))
      for (rader in split(ordning, enhet[ordning])) {
        v <- d$n[rader]
        halv[rader] <- v < 0.5*nara(v, -1) & v < 0.5*nara(v, 1)
      }
      sma <- sma | (!is.na(halv) & halv)
    }
  }
  sma <- sma & !bort
  if (!any(bort | sma)) return(list(d = d))
  list(d = d[!(bort | sma), ], bort = if (any(bort)) d[bort, ], sma = if (any(sma)) d[sma, ], mer = mer)
}

#' "februari till september 2026", "2016 och 2017" eller "enstaka perioder 2019–2021"
oppna_nar <- function(p, vy) hart_fore_tal(oppna_nar_text(p, vy))

# Hårt blanksteg före siffror, så att "maj 2025" aldrig bryts mellan två rader
hart_fore_tal <- function(t) gsub(" (?=[0-9])", intToUtf8(160), t, perl = TRUE)

oppna_nar_text <- function(p, vy) {
  p <- sort(unique(p))
  if (length(p) == 1) return(rk_period(p, vy))
  ar <- unique(format(range(p), "%Y"))
  forsta <- if (vy == "manad" && length(ar) == 1) rk_manad(p[1]) else rk_period(p[1], vy)
  if (length(p) == 2) return(paste(forsta, "och", rk_period(p[2], vy)))
  alla <- seq(p[1], tail(p, 1), by = c(ar = "year", kvartal = "quarter", manad = "month")[[vy]])
  if (length(alla) == length(p)) return(paste(forsta, "till", rk_period(tail(p, 1), vy)))
  paste("enstaka perioder", paste(ar, collapse = "–"))
}

#' Noten om för litet underlag. Halland nämns med period när det gäller regionen.
oppna_smanot <- function(sma, vy) {
  if (is.null(sma)) return(NULL)
  text <- "Värden visas inte där de bygger på färre än tio fall eller där underlaget i källan är tydligt ofullständigt."
  hal <- sma$period[sma$niva == "region" & sma$enhet_id == RK_FOKUS]
  if (length(hal)) text <- paste0(text, " Det gäller bland annat Halland ", oppna_nar(hal, vy), ".")
  list(typ = "fotnot", text = text)
}

#' Noterna om värden som inte visas.
oppna_felnoter <- function(f, vy) {
  fel <- oppna_felnot(f$bort, f$d, vy)
  if (!is.null(fel) && !is.null(f$mer)) fel$text <- paste(c(fel$text, f$mer), collapse = " ")
  Filter(Negate(is.null), list(fel, oppna_smanot(f$sma, vy)))
}

oppna_felnot <- function(bort, d, vy) {
  if (is.null(bort) || !nrow(bort)) return(NULL)
  namn <- ifelse(bort$niva == "riket", "riket", bort$enhet)
  unika <- unique(namn[order(bort$niva == "riket", namn)])
  text <- if (length(unika) > 3) {
    paste0("Värden för ", oppna_nar(bort$period, vy), " visas inte för ", length(setdiff(unika, "riket")),
           " av regionerna, eftersom källan har uppenbara fel där.")
  } else {
    var <- vapply(unika, function(v) paste(v, oppna_nar(bort$period[namn == v], vy)), "")
    if (length(var) > 1) var <- paste(paste(head(var, -1), collapse = ", "), "eller", tail(var, 1))
    paste0("Värden visas inte för ", var, ", eftersom källan har uppenbara fel där.")
  }
  # Riket är källans eget värde och innehåller de felaktiga uppgifterna
  sen <- max(d$period[d$niva == "region" & d$enhet_id == RK_FOKUS])
  fel_nu <- bort[bort$period == sen, ]
  rik <- d[d$niva == "riket" & d$period == sen, ]
  if (nrow(fel_nu) && nrow(rik) && !is.na(rik$n[1])) {
    utan <- (rik$varde[1]*rik$n[1] - sum(fel_nu$varde*fel_nu$n))/(rik$n[1] - sum(fel_nu$n))
    if (abs(utan - rik$varde[1]) >= 0.5)
      text <- paste0(text, " Rikets värde innehåller dem och vore annars ", rk_tal(utan, 1), " procent ", hart_fore_tal(rk_period(sen, vy)), ".")
  }
  list(typ = "fotnot", text = text)
}

#' Årsvärden ur månaderna för mått där källan bara ger månader.
#'   "medel"     medelvärdet av årets tolv månader, viktat med antalet
#'   "december"  decembervärdet, för mått som redan räknar de senaste 12 till 18 månaderna
oppna_ar_ur_manader <- function(d, regel) {
  d <- d[order(d$niva, d$enhet_id, d$period), ]
  d$ar <- as.integer(format(d$period, "%Y"))
  if (regel == "december") {
    ut <- d[format(d$period, "%m") == "12", ]
    ut$period <- as.Date(paste0(ut$ar, "-01-01"))
    return(ut[, setdiff(names(ut), "ar")])
  }
  ut <- d |>
    group_by(matt, niva, enhet_id, enhet, ar) |>
    summarise(manader = n(),
              ny = if (all(!is.na(n)) && sum(n) > 0) sum(varde*n)/sum(n) else mean(varde),
              antal = if (all(!is.na(n))) sum(n) else NA_real_, .groups = "drop")
  ut <- ut[ut$manader == 12, ]
  tibble(matt = ut$matt, niva = ut$niva, enhet_id = ut$enhet_id, enhet = ut$enhet,
         period = as.Date(paste0(ut$ar, "-01-01")), upplosning = "ar", varde = ut$ny, n = ut$antal)
}

# ── Texter ──────────────────────────────────────────────────────────────────

meningar <- function(t) if (is.na(t)) character() else trimws(strsplit(t, "(?<=[.!?]) +(?=[A-ZÅÄÖ])", perl = TRUE)[[1]])

#' Titel (första meningen ur källans fullständiga namn), beskrivning och noter.
oppna_texter <- function(x, r) {
  hela <- meningar(gsub("1000 ", "1 000 ", r$kort, fixed = TRUE))
  titel <- if (!is.null(x$titel)) x$titel else sub("[.]$", "", hela[1])
  period <- hela[grepl("Mätperiod|årtalet|tandardisera", hela)]
  rest <- setdiff(hela[-1], period)
  tolk <- meningar(r$tolkning)
  tolk <- tolk[!grepl("http|Läs mer|förvaltas|----|SKR_|Indikatorn visar|Måttet visar", tolk)]
  behall <- character(); langd <- 0
  for (t in tolk) { if (length(behall) >= 3 || langd + nchar(t) > 520) break; behall <- c(behall, t); langd <- langd + nchar(t) }
  list(titel = titel,
       beskrivning = paste(c(paste0(titel, "."), rest, behall), collapse = " "),
       noter = if (length(period)) list(list(typ = "fotnot", text = paste(period, collapse = " "))) else NULL)
}

OPPEN_TAKT <- c(manad = "Varje månad", kvartal = "Varje kvartal", ar = "Varje år")

# ── En indikator ────────────────────────────────────────────────────────────

#' Spec för ett mått ur katalogen.
oppna_spec <- function(x, r, dat, kalla = NULL, extra = NULL) {
  t <- oppna_texter(x, r)
  finns <- unique(dat$vis$upplosning[dat$vis$matt == r$matt])
  takt <- OPPEN_TAKT[[intersect(c("manad", "kvartal", "ar"), finns)[1]]]
  if (is.null(kalla)) {
    kalla <- oppen_kalla(x$kalla, r$slug, takt)
    kalla$via <- "Vården i siffror"
  }
  list(id = paste0("vis-", x$id), namn = x$namn, riktning = x$riktning, enh = OPPEN_ENHETER[[x$enhet]],
       titel = t$titel, beskrivning = t$beskrivning, kalla = kalla, noter = c(t$noter, extra),
       brott = if (x$kalla %in% OPPEN_BROTT_KALLOR) OPPEN_BROTT else NULL)
}

#' Värdena för ett mått i en vy, med årsregeln när källan saknar årsvärden.
oppna_varden <- function(alla, mid, vy, regel = "kalla") {
  d <- alla[alla$matt == mid, ]
  v <- d[d$upplosning == vy, ]
  beraknat <- FALSE
  if (vy == "ar" && regel != "kalla") { v <- oppna_ar_ur_manader(d[d$upplosning == "manad", ], regel); beraknat <- nrow(v) > 0 }
  list(d = v[v$period >= OPPEN_FRAN[[vy]], ], beraknat = beraknat)
}

ARS_NOT <- list(
  medel = "Årsvärdet är medelvärdet av årets tolv månader, viktat med antalet.",
  december = "Årsvärdet är värdet i december, eftersom måttet räknar de senaste 12 till 18 månaderna.")

oppen_kpi <- function(x, vy, dat) {
  r <- dat$def[dat$def$id == x$id, ]
  regel <- if (is.null(x$ars_regel)) "kalla" else x$ars_regel
  v <- oppna_varden(dat$vis, r$matt, vy, regel)
  if (!nrow(v$d)) return(NULL)
  f <- oppna_fel(v$d, x)
  extra <- c(if (v$beraknat) list(list(typ = "fotnot", text = ARS_NOT[[regel]])) else NULL,
             oppna_felnoter(f, vy),
             if (!is.null(x$not)) list(list(typ = "fotnot", text = x$not)) else NULL)
  regional_kpi(f$d, oppna_spec(x, r, dat, extra = extra), vy, OPPEN_ALDST[[vy]])
}

# ── Socialstyrelsens väntetider ─────────────────────────────────────────────

sos_kalla <- function(m) list(
  id = "sos_vantetider", namn = if (grepl("^akut", m$matt)) "Patientregistret" else "Väntetider i vården", huvudman = "Socialstyrelsen", typ = "Officiell statistik",
  om = paste0("Regionerna rapporterar varje månad till Socialstyrelsen. Statistiken omfattar planerad vård hos alla yrkesgrupper. ",
              "De senaste månaderna är preliminära och kan ändras."),
  uppdatering = "Varje månad", url = m$url, via = "Statistikdatabasen")

sos_kpi <- function(sid, x, vy, dat, id = paste0("sos-", x$id)) {
  mt <- dat$sos_meta[dat$sos_meta$matt == sub("bup-start", "bup-behandling", sub("-lang$", "-over-180", sid)), ]
  v <- oppna_varden(dat$sos, sid, vy, if (vy == "ar") "medel" else "kalla")
  if (!nrow(v$d)) return(NULL)
  f <- oppna_fel(v$d, x)
  def <- meningar(mt$definition)
  titel <- if (!is.null(x$titel)) x$titel else sub("[.]$", "", def[1])
  noter <- c(if (v$beraknat) list(list(typ = "fotnot", text = ARS_NOT$medel)) else NULL,
             oppna_felnoter(f, vy))
  spec <- list(id = id, namn = x$namn, riktning = x$riktning, enh = OPPEN_ENHETER[[x$enhet]], titel = titel,
               beskrivning = paste(c(paste0(titel, "."), head(def[-1], 4)), collapse = " "), kalla = sos_kalla(mt), noter = noter,
               brott = if (grepl("^akut", sid)) NULL else OPPEN_BROTT)
  regional_kpi(f$d, spec, vy, OPPEN_ALDST[[vy]])
}

# ── Resurser och behov ──────────────────────────────────────────────────────

#' Formatet ur metadatan: enhet, decimaler och enhetens text.
res_enhet <- function(mt) {
  led <- if (mt$enhet == "kronor") paste("kronor", mt$enhetstext) else if (mt$enhet == "dagar") paste("dagar", mt$enhetstext) else mt$enhetstext
  switch(mt$enhet,
    procent = list(enhet = "procent", format = list(enhet = "procent", decimaler = max(1, mt$decimaler), etikett = "%"),
                   text = paste("procent", mt$enhetstext), suffix = " procent"),
    minuter = list(enhet = "minuter", format = list(enhet = "minuter", decimaler = mt$decimaler, etikett = "min"), text = "minuter, median", suffix = " minuter"),
    kronor  = list(enhet = "antal", format = list(enhet = "kronor", decimaler = mt$decimaler, etikett = "kr"), text = led, suffix = paste0(" ", led)),
    dagar   = list(enhet = "antal", format = list(enhet = "antal", decimaler = mt$decimaler, etikett = "dagar"), text = led, suffix = paste0(" ", led)),
    antal   = list(enhet = "antal", format = list(enhet = "antal", decimaler = mt$decimaler, etikett = ""), text = led, suffix = paste0(" ", led)),
    stop("Okänd enhet i metadatan: ", mt$enhet, call. = FALSE))
}

res_kpi <- function(x, vy, dat, id = paste0("oppen-", x$id), rid = x$res) {
  mt <- dat$res_meta[dat$res_meta$matt == rid, ]
  if (nrow(mt) != 1) stop("Måttet saknas i metadatan: ", rid, call. = FALSE)
  v <- oppna_varden(dat$res, rid, vy)$d
  if (!nrow(v)) return(NULL)
  k <- oppen_kallpost(x$kalla)
  kalla <- list(id = x$kalla, namn = k$namn, huvudman = k$huvudman, typ = k$typ, om = k$om,
                uppdatering = OPPEN_TAKT[[if (any(dat$res$matt == rid & dat$res$upplosning == "manad")) "manad" else "ar"]], url = mt$url)
  if (grepl("^Kolada", mt$kalla)) kalla$via <- "Kolada"
  def <- meningar(mt$definition)
  namn <- if (!is.null(x$namn)) x$namn else mt$namn
  spec <- list(id = id, namn = namn, riktning = if (nzchar(x$riktning)) x$riktning else mt$riktning, enh = res_enhet(mt),
               titel = namn, beskrivning = paste(def, collapse = " "), kalla = kalla,
               noter = if (!is.null(x$not)) list(list(typ = "fotnot", text = x$not)), brott = NULL)
  regional_kpi(v, spec, vy, OPPEN_ALDST[[vy]])
}

# ── Källväljaren ────────────────────────────────────────────────────────────

#' Antalet för Halland senaste gemensamma månaden i de två källorna.
antal_per_kalla <- function(x, dat) {
  a <- dat$vis[dat$vis$matt == dat$def$matt[dat$def$id == x$id] & dat$vis$enhet_id == RK_FOKUS & dat$vis$upplosning == "manad", ]
  b <- dat$sos[dat$sos$matt == x$sos & dat$sos$enhet_id == RK_FOKUS, ]
  p <- max(intersect(as.character(a$period), as.character(b$period)))
  list(nar = rk_period(as.Date(p), "manad"), vis = a$n[as.character(a$period) == p], sos = b$n[as.character(b$period) == p])
}

#' Varför talen skiljer sig åt, till info-rutan vid källväljaren.
om_vantetider <- function(x, dat, ar) {
  n <- antal_per_kalla(x, dat)
  op <- grepl("operation", x$id)
  vad <- if (grepl("^vantande", x$id)) "väntande" else if (op) "operationer och åtgärder" else "första besök"
  paste0(
    if (ar) "SKR-rapporten och Socialstyrelsen räknar på samma underlag: planerad specialiserad vård hos alla yrkesgrupper. Deras årsvärden är därför desamma, men Socialstyrelsen har ett år till för Halland. "
    else "Socialstyrelsen räknar planerad specialiserad vård hos alla yrkesgrupper, på samma sätt som SKR-rapporten. ",
    "Vården i siffror har ett mindre underlag, ", rk_tal(n$vis, 0), " ", vad, " i Halland i ", n$nar, " mot ", rk_tal(n$sos, 0),
    " hos Socialstyrelsen. Avgränsningen står inte i Vården i siffror, men antalen motsvarar den vård som ges av läkare. ",
    "Patienter som själva har valt att vänta räknas bort i båda.")
}

kallval <- function(standard, om, val) list(etikett = "Källa", typ = "kalla", standard = standard, om = om, val = val)

# Indikatorer där Vården i siffror har ett nyare år som inte ska användas.
# N70643: källan anger att 2025 års värden för vårdförloppen inte går att använda.
# N70467: 2025 har samma värden som en annan fråga (KOLADA_KANDA_FEL i config.R).
OPPEN_EJ_NYARE <- c("N70643", "N70467")

# Rapportens indikatorer som har ett annat tal i en annan källa, och varför.
OPPEN_KALLVAL <- list(
  N79179 = function(standard, arlig, dat) {
    v <- arlig(oppen_kpi(dat$matt[["telefoni"]], "ar", dat), "vis")
    if (is.null(v)) return(NULL)
    kallval("skr", paste0(
      "Båda källorna bygger på samma månadsvärden ur den nationella väntetidsdatabasen. SKR-rapporten räknar årsvärdet som ",
      "genomsnittet av årets tolv månader, medan Vården i siffror publicerar ett eget årsvärde. Skillnaden mellan dem är därför ",
      "liten och beror på räknesättet."),
      list(standard, list(id = "vis", etikett = "Vården i siffror", beskrivning = "Källans eget årsvärde", kpi = v)))
  },
  U79092 = function(standard, arlig, dat) {
    v <- arlig(oppen_kpi(dat$matt[["aterinskrivning"]], "ar", dat), "vis")
    if (is.null(v)) return(NULL)
    kallval("skr", paste0(
      "Källorna räknar olika saker. SKR-rapporten anger andelen patienter, ur patientregistret. Vården i siffror anger andelen ",
      "vårdtillfällen, ur Vårdtillfällesdatabasen. Den som återinskrivs flera gånger räknas då flera gånger, och andelen blir högre. ",
      "Båda gäller personer 65 år och äldre."),
      list(standard, list(id = "vis", etikett = "Vården i siffror", beskrivning = "Andel av vårdtillfällena", kpi = v)))
  },
  U79119 = function(standard, arlig, dat) {
    x <- list(id = "bup-start", namn = "", riktning = "hog", enhet = "procent", kalla = "sos", fil = "sos",
              titel = "Andel utredningar och behandlingar i barn- och ungdomspsykiatrin som startade inom 30 dagar")
    s <- arlig(sos_kpi("bup-start-30", x, "ar", dat), "sos")
    if (is.null(s)) return(NULL)
    sen <- tail(s$tidsserie, 1)[[1]]
    ar <- substr(sen$period, 1, 4)
    q <- dat$vis[dat$vis$matt == "54b8fdca7b46340ae8260e31" & dat$vis$enhet_id == RK_FOKUS & dat$vis$upplosning == "ar" &
                   format(dat$vis$period, "%Y") == ar, ]
    # Socialstyrelsen är standard här: åtta gånger så många starter för Halland
    standard$beskrivning <- "Mindre underlag för Halland"
    kallval("sos", paste0(
      "Båda räknar utredningar och behandlingar som startade inom 30 dagar, men underlaget skiljer sig mycket. För Halland bygger ",
      "Socialstyrelsens värde för ", ar, " på ", rk_tal(sen$n, 0), " starter och SKR-rapportens på ", rk_tal(q$n[1], 0),
      ". Därför visas Socialstyrelsens först. Det är räknat ur månadsvärdena för utredning och behandling tillsammans. ",
      "Källorna förklarar inte skillnaden i antal."),
      list(list(id = "sos", etikett = "Socialstyrelsen", beskrivning = "Större underlag för Halland", kpi = s), standard))
  }
)

#' Källväljaren på en av rapportens indikatorer. När en annan källa än
#' SKR-rapporten är standard blir den indikatorns egna värden, och rapportens
#' värden blir ett av valen.
med_kallval <- function(k, v) {
  if (is.null(v)) return(k)
  if (v$standard != "skr") {
    ny <- Find(function(x) x$id == v$standard, v$val)$kpi
    ny$id <- k$id
    egen <- k; egen$id <- paste0(k$id, "-skr")
    v$val <- lapply(v$val, function(x) {
      x$kpi <- if (x$id == v$standard) NULL else if (x$id == "skr") egen else x$kpi
      x
    })
    k <- ny
  }
  k$varianter <- v
  k
}

#' Månadsvyn: Socialstyrelsen som standard och Vården i siffror som val.
vantetid_manad <- function(x, dat, vis_kpi) {
  bas <- sos_kpi(x$sos, x, "manad", dat, id = paste0("vis-", x$id))
  if (is.null(bas) || is.null(vis_kpi)) return(if (is.null(bas)) vis_kpi else bas)
  bas$varianter <- kallval("sos", om_vantetider(x, dat, FALSE), list(
    list(id = "sos", etikett = "Socialstyrelsen", beskrivning = "Alla yrkesgrupper"),
    list(id = "vis", etikett = "Vården i siffror", beskrivning = "Motsvarar vård hos läkare", kpi = modifyList(vis_kpi, list(id = paste0("vis-", x$id, "-v"))))))
  bas
}

#' Årsvyn: källväljare på rapportens egna indikatorer. Rapportens siffra är
#' standard och ändras inte, utom för barn- och ungdomspsykiatrin (U79119), där
#' Socialstyrelsen har ett mycket större underlag. `bas` är Kolada-indikatorn.
arsval <- function(bas, dat) {
  kid <- toupper(sub("^kolada-", "", bas$id))
  x <- Find(function(m) identical(m$skr, kid), dat$matt)
  arlig <- function(k, id) { if (is.null(k)) return(NULL); k$id <- paste0(bas$id, "-", id); k$namn <- bas$namn; if (!is.null(bas$fakta)) k$fakta <- bas$fakta; k }
  ar <- function(k) as.integer(substr(tail(k$tidsserie, 1)[[1]]$period, 1, 4))
  har_till <- function(k) paste("Till och med", ar(k))
  standard <- list(id = "skr", etikett = "SKR-rapporten", beskrivning = har_till(bas))

  # 1. Samma sak räknad på olika sätt (OPPEN_KALLVAL)
  if (!is.null(OPPEN_KALLVAL[[kid]])) return(OPPEN_KALLVAL[[kid]](standard, arlig, dat))

  # 2. Väntetiderna: olika avgränsning mellan källorna
  if (!is.null(x) && !is.null(x$sos) && !isTRUE(x$sos_samma)) {
    s <- arlig(sos_kpi(x$sos, x, "ar", dat), "sos"); v <- arlig(oppen_kpi(x, "ar", dat), "vis")
    val <- c(list(standard),
             if (!is.null(s)) list(list(id = "sos", etikett = "Socialstyrelsen", beskrivning = har_till(s), kpi = s)),
             if (!is.null(v)) list(list(id = "vis", etikett = "Vården i siffror", beskrivning = paste0("Motsvarar vård hos läkare, till och med ", ar(v)), kpi = v)))
    return(kallval("skr", om_vantetider(x, dat, TRUE), val))
  }

  # 3. Samma mått med ett nyare år i Vården i siffror
  if (kid %in% OPPEN_EJ_NYARE) return(NULL)
  rad <- dat$par[dat$par$kpi == kid, ]
  if (!nrow(rad)) return(NULL)
  d <- dat$vis[dat$vis$matt == rad$matt[1] & dat$vis$upplosning == "ar" & dat$vis$period >= OPPEN_FRAN$ar, ]
  hal <- d[d$enhet_id == RK_FOKUS, ]
  if (!nrow(hal) || as.integer(format(max(hal$period), "%Y")) <= ar(bas)) return(NULL)
  enh <- if (bas$enhet == "procent") OPPEN_ENHETER$procent else {
    e <- OPPEN_ENHETER$per100k; e$suffix <- ""; e$text <- NULL; e
  }
  delar <- strsplit(bas$beskrivning, " — ", fixed = TRUE)[[1]]
  kalla <- bas$kalla; kalla$kolada_kalla <- NULL; kalla$via <- "Vården i siffror"
  if (!is.na(rad$slug[1])) kalla$url <- paste0("https://vardenisiffror.se/sv/indikatorer/", rad$slug[1])
  spec <- list(id = bas$id, namn = bas$namn, riktning = if (isTRUE(bas$utan_mal)) "neutral" else if (bas$inverterad) "lag" else "hog",
               enh = enh, titel = delar[1], beskrivning = paste(delar[-1], collapse = " "), kalla = kalla,
               brott = if (identical(bas$kalla$id, "vantetider")) OPPEN_BROTT else NULL)
  v <- arlig(regional_kpi(d, spec, "ar", OPPEN_ALDST$ar), "vis")
  if (is.null(v)) return(NULL)
  v$enhetstext <- NULL; v$under <- NULL
  if (bas$enhet != "procent") v$format <- NULL
  kallval("skr", paste0(
    "Det är samma mått i båda källorna, och åren som finns i båda har i stort sett samma värden. Vården i siffror har ",
    ar(v), " för Halland, medan SKR-rapporten stannar vid ", ar(bas), "."),
    list(standard, list(id = "vis", etikett = "Vården i siffror", beskrivning = har_till(v), kpi = v)))
}

# ── Kapitlen ────────────────────────────────────────────────────────────────

oppen_lagestext <- function(namn, kpier) {
  rank <- Filter(function(k) !isTRUE(k$utan_mal), kpier)
  s <- vapply(rank, function(k) k$status, "")
  antal <- paste0(namn, " omfattar ", length(kpier), " indikatorer.")
  if (!length(rank)) return(paste(antal, "De saknar målriktning och rangordnas inte."))
  paste0(antal, " Av de ", length(rank), " som rangordnas är ", sum(s == "gron"),
         " i fas med målet topp 3, ", sum(s == "gul"), " ligger under bevakning och ", sum(s == "rod"), " avviker.")
}

#' Måttets id i rapporten. Samma id i alla perioder, så att årskapitlet kan peka
#' på samma mått per kvartal och månad.
oppna_id <- function(x) paste0(if (identical(x$fil, "sos")) "sos-" else if (identical(x$fil, "res")) "oppen-" else "vis-", x$id)

#' Ett mått ur katalogen i en vy, NULL när källan inte har den perioden.
matt_kpi <- function(x, vy, dat) {
  id <- oppna_id(x)
  if (identical(x$fil, "sos")) return(if (vy == "manad") sos_kpi(x$sos, x, vy, dat, id = id) else NULL)
  if (identical(x$fil, "res")) return(res_kpi(x, vy, dat))
  if (vy == "manad" && !is.null(x$res_manad)) return(res_kpi(x, vy, dat, id = id, rid = x$res_manad))
  k <- oppen_kpi(x, vy, dat)
  if (vy != "manad" || is.null(x$sos)) return(k)
  if (isTRUE(x$sos_samma)) {
    s <- sos_kpi(x$sos, x, vy, dat, id = id)
    return(if (is.null(s)) k else s)
  }
  vantetid_manad(x, dat, k)
}

# Perioderna som är kortare än ett år, den längsta först. Ett mått som saknar
# årsvärden visas i den längsta period det finns i.
OPPEN_PERIODER <- c("kvartal", "manad")

#' Kapitlets mått per kvartal och månad, uppslagna på id.
oppna_finare <- function(finare, kapitel_id) lapply(finare, function(sektioner) {
  s <- Find(function(x) x$id == kapitel_id, sektioner)
  if (is.null(s)) list() else setNames(s$kpier, vapply(s$kpier, function(k) k$id, ""))
})

#' Fältet upplosningar: de kortare perioder måttet också finns i, med id i den
#' periodens fil och den senaste perioden. `mid` är måttets id där.
med_perioder <- function(k, mid, finare) {
  egen <- if (is.null(k$vy)) "ar" else k$vy
  val <- list()
  for (vyn in setdiff(OPPEN_PERIODER, egen)) {
    f <- finare[[vyn]][[mid]]
    if (!is.null(f)) val[[length(val) + 1]] <- list(vy = vyn, id = mid, till = tail(f$tidsserie, 1)[[1]]$period)
  }
  if (length(val)) k$upplosningar <- val
  k
}

#' Ett tillagt mått i årskapitlet. Saknar källan årsvärden används den längsta
#' period som finns, och fältet vy säger vilken.
ar_kpi <- function(x, dat, finare) {
  if (!is.null(x$skr)) return(NULL)   # finns redan i rapporten
  mid <- oppna_id(x)
  k <- matt_kpi(x, "ar", dat)
  for (vyn in OPPEN_PERIODER) if (is.null(k) && !is.null(finare[[vyn]][[mid]])) {
    k <- finare[[vyn]][[mid]]
    k$vy <- vyn
  }
  if (is.null(k)) return(NULL)
  k$tillagg <- TRUE
  med_perioder(k, mid, finare)
}

#' Måtten i ett avsnitt för en vy.
avsnittets_kpier <- function(avs, vy, dat, finare) {
  Filter(Negate(is.null), lapply(avs$matt, function(x) if (vy == "ar") ar_kpi(x, dat, finare) else matt_kpi(x, vy, dat)))
}

#' Rapportens egen indikator: källväljaren och de kortare perioderna.
egen_kpi <- function(k, dat, finare) {
  kid <- toupper(sub("^kolada-", "", k$id))
  x <- Find(function(m) identical(m$skr, kid), dat$matt)
  k <- med_kallval(k, arsval(k, dat))
  if (is.null(x)) k else med_perioder(k, oppna_id(x), finare)
}

#' Filerna per kvartal eller månad: bara de mått som årskapitlet pekar på, utan
#' avsnitt och kapiteltexter (de står i årskapitlet). hor_till håller dem
#' utanför manifestet.
oppna_periodsektioner <- function(sektioner, ar_sektioner, vyn) {
  ut <- lapply(sektioner, function(s) {
    ar <- Find(function(x) x$id == s$id, ar_sektioner)
    pekar <- unlist(lapply(ar$kpier, function(k) lapply(k$upplosningar, function(u) if (u$vy == vyn) u$id)))
    s$kpier <- Filter(function(k) k$id %in% pekar, s$kpier)
    s$analys <- oppen_lagestext(s$namn, s$kpier)
    s[c("delar", "inledning", "kallor", "leverans")] <- NULL
    s$hor_till <- "ar"
    s
  })
  Filter(function(s) length(s$kpier) > 0, ut)
}

oppna_kallor <- function(kpier, redan = list()) {
  kanda <- vapply(redan, function(k) k$namn, "")
  nya <- list()
  for (k in kpier) {
    q <- k$kalla
    if (is.null(q) || q$namn %in% kanda) next
    if (is.null(nya[[q$namn]])) nya[[q$namn]] <- c(q[c("id", "namn", "huvudman", "typ", "om")], list(n_indikatorer = 0L))
    nya[[q$namn]]$n_indikatorer <- nya[[q$namn]]$n_indikatorer + 1L
  }
  c(redan, unname(nya))
}

#' Regionernas namn som i rapportens egna figurer ("Jönköpings län"), så att
#' samma region heter likadant i alla figurer. Källans namn där rapporten saknar ett.
oppna_regionnamn <- function(kolada_sektioner, dat) {
  namn <- dat$regionnamn
  for (s in kolada_sektioner) for (k in s$kpier) for (r in k$kontext_serier) namn[[r$id]] <- r$namn
  namn
}

#' Leveransvägarna: rapportens egna, plus de öppna databaser som inte redan står
#' där. `oppen` skiljer dem åt, så att "Vägen till rapporten" blir rätt per indikator.
oppna_leverans <- function(egna) {
  finns <- vapply(egna, function(x) x$namn, "")
  c(egna, lapply(Filter(function(x) !(x$namn %in% finns), OPPEN_VIA), function(x) c(x, list(oppen = TRUE))))
}

#' `finare` är sektionerna per kvartal och månad, list(kvartal = …, manad = …).
#' De behövs i årsvyn, som pekar ut dem mått för mått.
oppna_sektioner <- function(kolada_sektioner, vy, dat = oppna_data(), finare = list()) {
  regionnamn <- oppna_regionnamn(kolada_sektioner, dat)
  ut <- list()
  for (kap in rapportens_kapitel()) {
    per_id <- oppna_finare(finare, kap$id)
    bas <- Find(function(s) s$id == kap$id, kolada_sektioner)
    avsnitt <- OPPEN_KAPITEL[[kap$id]]
    kpier <- list(); delar <- list(); nya <- list()
    for (o in Map(function(id, namn) list(id = id, namn = namn), names(kap$avsnitt), unname(kap$avsnitt))) {
      egna <- if (vy == "ar" && !is.null(bas)) {
        d <- Find(function(x) x$id == o$id, bas$delar)
        if (is.null(d)) list() else lapply(d$kpi_ids, function(id) Find(function(k) k$id == id, bas$kpier))
      } else list()
      egna <- lapply(egna, egen_kpi, dat = dat, finare = per_id)
      a <- Find(function(x) x$id == o$id, avsnitt)
      till <- if (is.null(a)) list() else avsnittets_kpier(a, vy, dat, per_id)
      alla <- c(egna, till)
      if (!length(alla)) next
      delar[[length(delar) + 1]] <- list(id = o$id, namn = o$namn, analys = oppen_lagestext(o$namn, alla),
                                         kpi_ids = as.list(vapply(alla, function(k) k$id, "")))
      kpier <- c(kpier, alla); nya <- c(nya, till)
    }
    if (!length(kpier)) next
    inledning <- as.list(if (kap$skr) c(SKR_RAM, kap$inledning, OPPEN_TILLAGG, OPPEN_PERIODTEXT, SKR_LASANVISNING)
                         else c(OPPEN_RAM, kap$inledning, OPPEN_PERIODTEXT, SKR_LASANVISNING))
    s <- list(
      id = kap$id, namn = kap$namn, analys = oppen_lagestext(kap$namn, kpier),
      inledning = inledning,
      kallor = oppna_kallor(nya, if (vy == "ar" && !is.null(bas)) bas$kallor else list()),
      leverans = oppna_leverans(if (vy == "ar" && !is.null(bas)) bas$leverans else list()),
      regionnamn = regionnamn,
      kpier = kpier, delar = delar)
    if (vy != "ar") {
      senast <- max(vapply(kpier, function(k) tail(k$tidsserie, 1)[[1]]$period, ""))
      s$period <- list(iso = senast, text = rk_period(as.Date(senast), vy))
    }
    ut[[length(ut) + 1]] <- s
    antal <- function(falt) sum(vapply(kpier, function(k) !is.null(k[[falt]]), TRUE))
    cat(sprintf("  %-8s %-24s %3d indikatorer i %2d avsnitt, %3d nya, %2d med källväljare, %2d med periodval, %2d utan årsvärde\n",
                vy, kap$id, length(kpier), length(delar), length(nya), antal("varianter"), antal("upplosningar"), antal("vy")))
  }
  ut
}
