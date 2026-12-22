# socialstyrelsen-vantetider.R, hämtar Socialstyrelsens öppna väntetids- och
# akutstatistik för de 21 regionerna och riket, månad för månad
#
# Varifrån: statistikdatabaserna på https://sdb.socialstyrelsen.se
#   vantetider-specialiserad-vard, vantetider-primarvard,
#   vantetider-barn-och-ungdomspsykiatrin, if_avt_manad (akutmottagningar)
# Databaserna har inget API. Skriptet skickar samma formulär som webbsidan och
# läser resultattabellen. Källans gräns är 70 000 celler per uttag, därför
# hämtas ett år i taget.
#
# Skriver:
#   data/raw/sos/                             formulär och svar, ett per databas och år
#   data/oppen/sos-vantetider.rds             matt, region_id, period, upplosning, varde, n
#   data/oppen/sos-vantetider-specialitet.rds samma kolumner och omrade, från 2024
#   data/oppen/sos-vantetider-meta.rds        en rad per mått
#
# Kör från projektroten: Rscript R/hamta/socialstyrelsen-vantetider.R
# En avbruten körning fortsätter där den slutade, eftersom sparade svar återanvänds.
# Radera data/raw/sos/ för en ny hämtning. data/raw/ är gitignorerad.
#
# Rader utan värde tas bort. Källan visar dem som "--" (saknas), "X" (skyddat,
# små tal) eller "N" (inget att beräkna på). Områdena summerar därför inte alltid
# till regionens totala antal.
#
# Uppenbara fel i källan, behållna som de är (kontrollerat 2026-12-17):
#   vantande-besok-90      Örebro sep och okt 2026 och Gävleborg dec 2025 är 0 procent.
#                          Örebros nollor drar ned riket.
#   vantande-operation-90  Örebro sep och okt 2026 under 5 procent, Gävleborg dec 2025 är 0.
#   bedomning-3-dagar      Halland dec 2025 och jan 2026, nästan 70 000 kontakter mot
#                          normalt 15 000 till 20 000.

suppressPackageStartupMessages({
  library(httr)
  library(xml2)
  library(rvest)
  library(dplyr)
  library(tidyr)
  library(purrr)
})

stopifnot("Kör från projektroten" = dir.exists("R/hamta"))

SDB       <- "https://sdb.socialstyrelsen.se/"
SOS_AGENT <- user_agent("Mozilla/5.0 (compatible; open-data)")
SOS_RA    <- "data/raw/sos"
SOS_UT    <- "data/oppen"
SOS_PAUS  <- 1
MANADER   <- c("Januari", "Februari", "Mars", "April", "Maj", "Juni", "Juli",
               "Augusti", "September", "Oktober", "November", "December")
MAN       <- as.character(1:12)
SPEC_FRAN <- 2024

dir.create(SOS_RA, recursive = TRUE, showWarnings = FALSE)
dir.create(SOS_UT, recursive = TRUE, showWarnings = FALSE)

# --- 1. Anrop ---------------------------------------------------------------

# Ett anrop med upp till fyra försök. Svaret sparas när kontrollen godkänner det.
sos_anrop <- function(fil, godkand, anrop) {
  fil <- file.path(SOS_RA, fil)
  if (!file.exists(fil)) {
    text <- NULL
    for (forsok in 1:4) {
      Sys.sleep(ifelse(forsok == 1, SOS_PAUS, 10 * forsok))
      text <- tryCatch({
        svar <- anrop()
        if (status_code(svar) != 200) stop("status ", status_code(svar))
        innehall <- content(svar, "text", encoding = "UTF-8")
        if (!godkand(innehall)) stop("oväntat innehåll")
        innehall
      }, error = function(e) {
        cat("  försök", forsok, basename(fil), conditionMessage(e), "\n")
        NULL
      })
      if (!is.null(text)) break
    }
    if (is.null(text)) stop("Misslyckades med ", fil)
    writeBin(charToRaw(enc2utf8(text)), fil)
    cat("  hämtad", basename(fil), "\n")
  }
  read_html(fil, encoding = "UTF-8")
}

# Databasens startsida: dolda fält och valbara alternativ.
sos_formular <- function(databas) {
  dok <- sos_anrop(
    paste0("formular_", databas, ".html"),
    function(text) grepl("resultat.aspx", text, fixed = TRUE),
    function() GET(paste0(SDB, databas, "/"), SOS_AGENT, timeout(90))
  )
  inp  <- html_elements(dok, "input")
  namn <- html_attr(inp, "name")
  falt <- as.list(setNames(coalesce(html_attr(inp, "value"), ""), namn)[!is.na(namn)])
  listor <- html_elements(dok, "select")
  val <- map(listor, function(lista) {
    alternativ <- html_elements(lista, "option")
    tibble(kod = html_attr(alternativ, "value"), text = trimws(html_text(alternativ)))
  })
  etikett <- html_elements(dok, "label.listLabel")
  list(
    databas = databas,
    falt    = falt[!grepl("^RSS", names(falt))],
    val     = setNames(val, html_attr(listor, "name")),
    enheter = tibble(id = html_attr(etikett, "for"), text = trimws(html_text(etikett)))
  )
}

sos_lista <- function(x) paste0(";", x, ";", collapse = "")

# Skickar formuläret. `urval` är valda koder per fält, `fasta` är enskilda fält.
sos_uttag <- function(form, fil, urval, fasta = list()) {
  falt <- form$falt
  for (k in names(urval)) falt[[paste0("v", k)]] <- sos_lista(urval[[k]])
  for (k in names(fasta)) falt[[k]] <- fasta[[k]]
  falt$clientScreenWidth  <- "1200"
  falt$clientScreenHeight <- "900"
  valda <- setNames(as.list(unlist(urval, use.names = FALSE)), rep(names(urval), lengths(urval)))
  dok <- sos_anrop(
    fil,
    function(text) length(html_elements(read_html(text), "table")) >= 2,
    function() {
      POST(paste0(SDB, form$databas, "/resultat.aspx"), body = c(falt, valda), encode = "form",
           SOS_AGENT, add_headers(Referer = paste0(SDB, form$databas, "/")), timeout(180))
    }
  )
  sos_tabell(dok)
}

# --- 2. Läsning av resultattabellen ------------------------------------------

sos_tal <- function(x) {
  suppressWarnings(as.numeric(gsub(",", ".", gsub("[[:space:] ]", "", x), fixed = TRUE)))
}

# Rubriken har en rad för år, en för månad och en för mått. De slås ihop till
# "2026 Oktober Totalt antal" och delas sedan upp i period och mått.
sos_tabell <- function(dok) {
  tabeller <- html_elements(dok, "table")
  d <- as.data.frame(html_table(tabeller[[length(tabeller)]], header = FALSE, convert = FALSE))
  rubrikrad <- which(!is.na(d[[1]]) & d[[1]] != "")[1]
  namn <- map_chr(d[seq_len(rubrikrad), , drop = FALSE], function(z) {
    paste(unique(z[!is.na(z) & z != ""]), collapse = " ")
  })
  d <- d[-seq_len(rubrikrad), , drop = FALSE]
  names(d) <- make.unique(unname(namn))
  ar_manad <- grepl(paste0("^[0-9]{4} (", paste(MANADER, collapse = "|"), ") "), names(d))
  if (!any(ar_manad)) stop("Ingen månadskolumn i svaret. Rubriker: ", paste(namn, collapse = "; "))
  nyckel <- tibble(rubrik = names(d)[ar_manad]) |>
    separate_wider_delim(rubrik, " ", names = c("ar", "manad", "ind"), too_many = "merge", cols_remove = FALSE) |>
    mutate(period = as.Date(sprintf("%s-%02d-01", ar, match(manad, MANADER)))) |>
    select(rubrik, period, ind)
  d |>
    as_tibble() |>
    pivot_longer(all_of(nyckel$rubrik), names_to = "rubrik", values_to = "tal") |>
    left_join(nyckel, by = "rubrik") |>
    mutate(tal = sos_tal(tal)) |>
    select(-rubrik)
}

# Ett mått per kolumn. `koder` är måttens koder i källan med kolumnnamnen som namn.
sos_bred <- function(d, kodlista, koder) {
  text <- kodlista$text[match(koder, kodlista$kod)]
  stopifnot(!anyNA(text), all(d$ind %in% text))
  d |>
    mutate(ind = names(koder)[match(ind, text)]) |>
    pivot_wider(names_from = "ind", values_from = "tal")
}

# Källans regionkod är länskoden, 0 är riket. Koladas kod har fyra siffror.
sos_region <- function(namn, kodlista) {
  kod <- kodlista$kod[match(namn, kodlista$text)]
  if (anyNA(kod)) stop("Okänd region: ", paste(unique(namn[is.na(kod)]), collapse = ", "))
  sprintf("%04d", as.integer(kod))
}

sos_rader <- function(d, matt, varde, n) {
  transmute(d, matt = {{ matt }}, region_id, period, upplosning = "manad", varde = {{ varde }}, n = {{ n }})
}

# --- 3. Specialiserad vård ---------------------------------------------------

cat("Specialiserad vård\n")
sv     <- sos_formular("vantetider-specialiserad-vard")
sv_reg <- sv$val$REGION
sv_ar  <- sv$val$AR_MANAD$kod
sv_ind <- c(inom90 = "InomNittio", andel90 = "InomNittioAndel", inom180 = "InomHundraattio", totalt = "TotaltExklPvv")

spec <- map(sv_ar, function(ar) {
  sos_uttag(
    sv, paste0("specialiserad_", ar, ".html"),
    list(FORDELNING = "ALDKON", ARMANAD_IND = "MANAD", KONTAKTSTATUS = c("SVG", "SVV"), FAS = c("1", "2"),
         AR_MANAD = ar, MANAD = MAN, IND = unname(sv_ind), REGION = sv_reg$kod, KON = "0", AGI = "0"),
    list(OMR_ANTALRADER = nrow(sv_reg))
  ) |>
    sos_bred(sv$val$IND, sv_ind)
}) |>
  bind_rows() |>
  mutate(
    region_id = sos_region(Region, sv_reg),
    bas = paste0(c("Väntande" = "vantande", "Genomförd" = "genomforda")[Status], "-",
                 c("Första besök" = "besok", "Behandling" = "operation")[Fas])
  )

vantande <- filter(spec, Status == "Väntande")
spec_lang <- bind_rows(
  sos_rader(spec, paste0(bas, "-90"), andel90, totalt),
  sos_rader(vantande, paste0(bas, "-antal"), totalt, NA_real_),
  sos_rader(vantande, paste0(bas, "-over-180"), totalt - inom180, totalt)
)

# --- 4. Områden inom specialiserad vård, väntande -------------------------------

# Första besök delas upp på verksamhetsområde (MVO), behandling på specialitet.
sos_omraden <- function(bas, fas, fordelning, falt, kolumn) {
  kodlista <- sv$val[[falt]]
  map(sv_ar[as.integer(sv_ar) >= SPEC_FRAN], function(ar) {
    urval <- list(FORDELNING = fordelning, ARMANAD_IND = "MANAD", KONTAKTSTATUS = "SVV", FAS = fas,
                  AR_MANAD = ar, MANAD = MAN, IND = unname(sv_ind), REGION = sv_reg$kod, SJUKHUS = "0")
    urval[[falt]] <- kodlista$kod
    sos_uttag(sv, paste0("omraden_", bas, "_", ar, ".html"), urval,
              list(OMR_ANTALRADER = nrow(sv_reg) * nrow(kodlista))) |>
      sos_bred(sv$val$IND, sv_ind)
  }) |>
    bind_rows() |>
    mutate(region_id = sos_region(Region, sv_reg), omrade = .data[[kolumn]], bas = bas) |>
    filter(omrade != kodlista$text[kodlista$kod == "0"])
}

cat("Områden\n")
omr <- bind_rows(
  sos_omraden("vantande-besok", "1", "SJHMVO", "MVO", "Verksamhetsområde"),
  sos_omraden("vantande-operation", "2", "SJHSPEC", "SPECIALITET", "Specialitet")
)
omr_lang <- bind_rows(
  mutate(omr, matt = paste0(bas, "-90"), varde = andel90, n = totalt),
  mutate(omr, matt = paste0(bas, "-antal"), varde = totalt, n = NA_real_),
  mutate(omr, matt = paste0(bas, "-over-180"), varde = totalt - inom180, n = totalt)
) |>
  transmute(matt, region_id, omrade, period, upplosning = "manad", varde, n)

# --- 5. Primärvård -------------------------------------------------------------

cat("Primärvård\n")
pv     <- sos_formular("vantetider-primarvard")
pv_reg <- pv$val$REGION
pv_ar  <- pv$val$AR_MANAD$kod
pv_ind <- c(andel = "InomTreAndel", totalt = "TotaltExklPvv")
tel_ind <- c(andel = "BesvaradeAndel", totalt = "TotaltAntal")

bedomning <- map(pv_ar, function(ar) {
  sos_uttag(
    pv, paste0("bedomning_", ar, ".html"),
    list(FORDELNING = "KONALD", ARMANAD_IND = "MANAD", AR_MANAD = ar, MANAD = MAN, IND = unname(pv_ind),
         REGION = pv_reg$kod, KON = "0", AGI = "0"),
    list(OMR_ANTALRADER = nrow(pv_reg))
  ) |>
    sos_bred(pv$val$IND, pv_ind)
}) |>
  bind_rows() |>
  mutate(region_id = sos_region(Region, pv_reg)) |>
  sos_rader("bedomning-3-dagar", andel, totalt)

# Telefon, chatt och båda hämtas. Måttet bygger på telefon, se definitionen nedan.
kontakt <- map(pv_ar, function(ar) {
  sos_uttag(
    pv, paste0("kontakt_", ar, ".html"),
    list(FORDELNING = "TELECHATT", ARMANAD_IND = "MANAD", PVTYP = pv$val$PVTYP$kod, AR_MANAD = ar, MANAD = MAN,
         MATT_TELECHATT = unname(tel_ind), REGION = pv_reg$kod, VARDCENTRAL = "0"),
    list(OMR_ANTALRADER = nrow(pv_reg))
  ) |>
    sos_bred(pv$val$MATT_TELECHATT, tel_ind)
}) |>
  bind_rows() |>
  filter(Typ == "Telefon") |>
  mutate(region_id = sos_region(Region, pv_reg)) |>
  sos_rader("kontakt-samma-dag", andel, totalt)

# --- 6. Barn- och ungdomspsykiatri -----------------------------------------------

cat("Barn- och ungdomspsykiatri\n")
bup     <- sos_formular("vantetider-barn-och-ungdomspsykiatrin")
bup_reg <- bup$val$REGION
bup_ind <- c(andel = "InomTrettioAndel", totalt = "TotaltExklPvv")

bup_lang <- map(bup$val$AR_MANAD$kod, function(ar) {
  sos_uttag(
    bup, paste0("bup_", ar, ".html"),
    list(FORDELNING = "ALDKON", ARMANAD_IND = "MANAD", KONTAKTSTATUS = c("SVG", "SVV"), FAS = c("1", "2", "3"),
         AR_MANAD = ar, MANAD = MAN, IND = unname(bup_ind), REGION = bup_reg$kod, KON = "0", AGI = "0"),
    list(OMR_ANTALRADER = nrow(bup_reg))
  ) |>
    sos_bred(bup$val$IND, bup_ind)
}) |>
  bind_rows() |>
  mutate(
    region_id = sos_region(Region, bup_reg),
    del = c("Första besök" = "besok", "Utredning" = "utredning", "Behandling" = "behandling")[Fas],
    tillagg = ifelse(Status == "Väntande", "-vantande", "")
  ) |>
  sos_rader(paste0("bup-", del, "-30", tillagg), andel, totalt)

# --- 7. Akutmottagningar ---------------------------------------------------------

# Här väljs regioner med kryssrutor i stället för en lista: o_13_1 är region 13,
# o_1301_2 är ett sjukhus. KON 3 är båda könen, AGI 6 är 80+ och 7 är 19+.
cat("Akutmottagningar\n")
ak     <- sos_formular("if_avt_manad")
ak_reg <- ak$enheter |>
  filter(grepl("^o_[0-9]+_1$", id)) |>
  mutate(omr2 = sub("^o_", "", id), kod = sub("_1$", "", omr2))
ak_ind <- c(besok = "1", `lakare-median` = "3", `lakare-p90` = "4", `vistelse-median` = "6", `vistelse-p90` = "7")

akut_lang <- map(ak$val$AR_MANAD$kod, function(ar) {
  sos_uttag(
    ak, paste0("akut_", ar, ".html"),
    list(ARMANAD_IND = "MANKONALD", AR_MANAD = ar, MANAD = MAN, IND = unname(ak_ind), KON = "3", AGI = c("6", "7")),
    list(hvOMR = sos_lista(ak_reg$kod), hvOMR2 = sos_lista(ak_reg$omr2), haOMR = nrow(ak_reg))
  ) |>
    sos_bred(ak$val$IND, ak_ind)
}) |>
  bind_rows() |>
  pivot_longer(all_of(names(ak_ind)[-1]), names_to = "del", values_to = "minuter") |>
  mutate(
    region_id = sos_region(`Region/landsting/akutmottagning`, ak_reg),
    tillagg = ifelse(`Ålder` == "80+", "-80", "")
  ) |>
  sos_rader(paste0("akut-", del, tillagg), minuter, besok)

# --- 8. Beskrivning av måtten -------------------------------------------------------

rad <- function(matt, namn, enhet, riktning, databas, ...) {
  kalla <- c(
    "vantetider-specialiserad-vard" = "statistikdatabasen Väntetider till specialiserad vård",
    "vantetider-primarvard" = "statistikdatabasen Väntetider till primärvård",
    "vantetider-barn-och-ungdomspsykiatrin" = "statistikdatabasen Väntetider till barn- och ungdomspsykiatrin",
    "if_avt_manad" = "statistikdatabasen Akutmottagningar, väntetider och besök"
  )[[databas]]
  tibble(matt, namn, enhet, riktning, definition = paste(...),
         kalla = paste0("Socialstyrelsen, ", kalla), url = paste0(SDB, databas, "/"))
}

PVV   <- "Patienter som själva har valt att vänta längre ingår inte."
RIKET <- "Riket är källans Alla regioner, det vill säga alla de regioner som har rapporterat för aktuellt urval och månad."
# Kvalitetsdeklarationen, avsnitt 5.1 och tabell 4.
BYTE  <- paste("Nio regioner bytte vårdinformationssystem 2024 till 2025, Halland i mars 2025. Uppgifterna efter bytet bör",
               "enligt källan användas med försiktighet.")

rad_spec <- function(matt, namn, enhet, riktning, ...) {
  rad(matt, paste0(namn, ", specialiserad vård"), enhet, riktning, "vantetider-specialiserad-vard", ...,
      "Omfattar alla åldrar och alla yrkeskategorier. Undersökningar, återbesök, akuta kontakter, medicinskt orsakad väntan",
      "och barn- och ungdomspsykiatri ingår inte.", PVV, RIKET, BYTE)
}
rad_bup <- function(matt, namn, ...) {
  rad(matt, paste0(namn, ", barn- och ungdomspsykiatri"), "procent", "hog", "vantetider-barn-och-ungdomspsykiatrin", ...,
      "Gränsen 30 dagar är den förstärkta vårdgarantin.", PVV, RIKET)
}
rad_akut <- function(del, namn, ...) {
  bind_rows(map(c("", "-80"), function(tillagg) {
    alder <- if (tillagg == "-80") "80 år och äldre" else "19 år och äldre"
    rad(paste0("akut-", del, tillagg), paste0(namn, ", ", alder), "minuter", "lag", "if_avt_manad", ...,
        "Besök hos läkare av patienter", alder, "vid sjukhusbundna akutmottagningar med minst två somatiska specialiteter.",
        "Besök där patienten avvikit före läkarbedömning ingår inte.",
        "Visas inte när besöken är färre än 20 eller bortfallet av tidpunkter överstiger 25 procent. n är antal besök.",
        "Riket är källans värde för riket. Uppgifterna från januari 2026 är preliminära.")
  }))
}

VANTAR <- "av dem som väntar vid slutet av månaden"
TTL <- "Antalet minuter mellan patientens ankomst till akuten och läkarbedömningen."
TVT <- "Antalet minuter mellan patientens ankomst till akuten och tidpunkten då patienten lämnar akutmottagningen."
MED <- "Medianen, hälften av besöken hade en kortare tid och hälften en längre."
P90 <- "Den 90:e percentilen, 90 procent av besöken hade en kortare tid och 10 procent en längre."

meta <- bind_rows(
  rad_spec("vantande-besok-90", "Väntande till första besök högst 90 dagar", "procent", "hog",
           "Andel", VANTAR, "på ett första besök som har väntat högst 90 dagar från remissen eller patientens egen kontakt."),
  rad_spec("vantande-operation-90", "Väntande till operation eller åtgärd högst 90 dagar", "procent", "hog",
           "Andel", VANTAR, "på behandling (operation eller åtgärd) som har väntat högst 90 dagar från beslutet om behandling."),
  rad_spec("genomforda-besok-90", "Genomförda första besök inom 90 dagar", "procent", "hog",
           "Andel av månadens första besök som genomfördes inom 90 dagar från remissen eller patientens egen kontakt."),
  rad_spec("genomforda-operation-90", "Genomförda operationer och åtgärder inom 90 dagar", "procent", "hog",
           "Andel av månadens behandlingar (operation eller åtgärd) som startade inom 90 dagar från beslutet om behandling."),
  rad_spec("vantande-besok-antal", "Antal väntande till första besök", "antal", "neutral",
           "Det totala antalet som väntar på ett första besök vid slutet av månaden."),
  rad_spec("vantande-operation-antal", "Antal väntande till operation eller åtgärd", "antal", "neutral",
           "Det totala antalet som väntar på behandling (operation eller åtgärd) vid slutet av månaden."),
  rad_spec("vantande-besok-over-180", "Antal som väntat över 180 dagar på första besök", "antal", "lag",
           "Antal som vid slutet av månaden har väntat mer än 180 dagar på ett första besök.",
           "Beräknat som totalt antal minus antal med väntetid inom 180 dagar. n är totalt antal väntande."),
  rad_spec("vantande-operation-over-180", "Antal som väntat över 180 dagar på operation eller åtgärd", "antal", "lag",
           "Antal som vid slutet av månaden har väntat mer än 180 dagar på behandling (operation eller åtgärd).",
           "Beräknat som totalt antal minus antal med väntetid inom 180 dagar. n är totalt antal väntande."),
  rad("bedomning-3-dagar", "Medicinsk bedömning inom tre dagar i primärvården", "procent", "hog", "vantetider-primarvard",
      "Andel av de vårdkontakter i primärvården som omfattas av vårdgarantin där patienten fått en medicinsk bedömning",
      "av legitimerad hälso- och sjukvårdspersonal inom 3 dagar. Kontakter på andra vårdcentraler än där patienten är listad",
      "ingår inte, ett villkor som gäller sedan juli 2022. Barnavårdscentraler och mödravårdscentraler ingår inte.",
      PVV, RIKET, BYTE),
  rad("kontakt-samma-dag", "Första kontakt med primärvården samma dag, telefon", "procent", "hog", "vantetider-primarvard",
      "Andel av samtalen till vårdcentralen som besvarades samma dag. Omfattar alla inkommande samtal under helgfria vardagar",
      "kl. 08.00 till 17.00. Chatt ingår inte, eftersom många regioner inte rapporterar den. Före juli 2024 har många regioner",
      "bara enstaka månader. Stockholm rapporterar inte.", RIKET),
  rad_bup("bup-besok-30", "Genomförda första besök inom 30 dagar",
          "Andel av månadens första besök som genomfördes inom 30 dagar från remissen eller patientens egen kontakt."),
  rad_bup("bup-utredning-30", "Utredningar påbörjade inom 30 dagar",
          "Andel av månadens utredningar som startade inom 30 dagar från beslutet om utredning."),
  rad_bup("bup-behandling-30", "Behandlingar påbörjade inom 30 dagar",
          "Andel av månadens behandlingar som startade inom 30 dagar från beslutet om behandling."),
  rad_bup("bup-besok-30-vantande", "Väntande till första besök högst 30 dagar",
          "Andel", VANTAR, "på ett första besök som har väntat högst 30 dagar."),
  rad_bup("bup-utredning-30-vantande", "Väntande till utredning högst 30 dagar",
          "Andel", VANTAR, "på en utredning som har väntat högst 30 dagar."),
  rad_bup("bup-behandling-30-vantande", "Väntande till behandling högst 30 dagar",
          "Andel", VANTAR, "på en behandling som har väntat högst 30 dagar."),
  rad_akut("lakare-median", "Tid till läkare på akutmottagning, median", TTL, MED),
  rad_akut("lakare-p90", "Tid till läkare på akutmottagning, 90:e percentilen", TTL, P90),
  rad_akut("vistelse-median", "Total vistelsetid på akutmottagning, median", TVT, MED),
  rad_akut("vistelse-p90", "Total vistelsetid på akutmottagning, 90:e percentilen", TVT, P90)
) |>
  mutate(hamtad = as.Date(max(file.mtime(list.files(SOS_RA, full.names = TRUE)))))

# --- 9. Spara --------------------------------------------------------------------------

ut <- bind_rows(spec_lang, bedomning, kontakt, bup_lang, akut_lang) |>
  filter(!is.na(varde)) |>
  arrange(match(matt, meta$matt), region_id, period)
omr_lang <- omr_lang |>
  filter(!is.na(varde)) |>
  arrange(match(matt, meta$matt), region_id, omrade, period)

stopifnot(
  setequal(ut$matt, meta$matt),
  !anyDuplicated(ut[c("matt", "region_id", "period")]),
  !anyDuplicated(omr_lang[c("matt", "region_id", "omrade", "period")]),
  n_distinct(ut$region_id) == 22
)
saveRDS(ut, file.path(SOS_UT, "sos-vantetider.rds"))
saveRDS(omr_lang, file.path(SOS_UT, "sos-vantetider-specialitet.rds"))
saveRDS(meta, file.path(SOS_UT, "sos-vantetider-meta.rds"))
cat("Klart:", nrow(ut), "rader,", n_distinct(ut$matt), "mått,", nrow(omr_lang), "rader per område\n")
