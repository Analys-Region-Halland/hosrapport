# godkann-texter.R: pröva de skrivna texterna mot datan och lås dem
#
# Läser texterna i R/teman/oppen/texter/ och datan i data/bearbetad-hos.rds.
#   1. Varje tal i en analys måste gå att hitta i måttets egen data: Hallands
#      värden, riket, de andra regionerna, platser, antalet regioner, antalet fall,
#      sjukhusen och kommunerna, eller en skillnad mellan två sådana värden.
#   2. Ord som stilguiden inte vill ha och tankstreck stoppas.
#   3. Går allt igenom skrivs avtrycken (textbank.R), och då visas texterna i rapporten.
#
# Kontrollen hittar talen, inte tolkningen: att "Halland" och "riket" inte har bytts
# och att riktningen stämmer måste den som skriver själv läsa igenom.
#
# Kör: Rscript R/teman/oppen/godkann-texter.R, och sedan R/uppdatera-texter.R

source("R/gemensam/textbank.R")

resultat <- readRDS("data/bearbetad-hos.rds")
bank <- textbank_las()
kpier <- list()
for (s in resultat$ar$sektioner) if (!is.null(s$delar)) for (k in s$kpier) kpier[[k$id]] <- k

fel <- character()
lagg <- function(var, ...) fel <<- c(fel, paste0(var, ": ", ...))

# Räkneord som får stå utan stöd i datan: definitionernas egna gränser och tal i
# måttens namn läses ur beskrivningen och noterna, resten är små antal i löptext
# och skalan i "81 av 100".
FRIA_TAL <- c(1, 2, 3, 100)

# "4 855", "76,3" och "2 till 4" till tal
textens_tal <- function(t) {
  t <- gsub(intToUtf8(160), " ", t, fixed = TRUE)
  t <- gsub("(?<=[0-9]) (?=[0-9]{3}([^0-9]|$))", "", t, perl = TRUE)
  hittade <- regmatches(t, gregexpr("[0-9]+(,[0-9]+)?", t))[[1]]
  data.frame(text = hittade, varde = as.numeric(sub(",", ".", hittade, fixed = TRUE)),
             dec = ifelse(grepl(",", hittade, fixed = TRUE), nchar(sub("^[0-9]+,", "", hittade)), 0))
}

# Alla tal som måttet kan ge stöd för
stod <- function(k) {
  d <- textbank_data(k); j <- length(d$perioder)
  ar <- as.integer(substr(d$perioder, 1, 4))
  under <- unlist(lapply(k$under$serier, function(v) lapply(v, function(z) if (is.null(z)) NA else z)))
  # Av de andra regionerna får bara den främsta, de tre främsta, den mittersta och
  # den sista nämnas. Skillnader räknas mellan Hallands egna värden, mellan rikets,
  # och mellan Halland och riket eller de fyra lägena. Allt annat är fel tal.
  sista <- sort(d$ovriga[!is.na(d$ovriga[, j]), j], decreasing = !isTRUE(k$inverterad))
  m <- length(sista)
  lagen <- c(sista[c(1, 2, 3, m)], median(sista))
  egna_diff <- function(v) as.vector(outer(v, v, "-"))
  skill <- c(egna_diff(d$halland), egna_diff(d$riket), d$halland - d$riket, d$halland[j] - lagen, sista[1] - sista[m])
  kvot <- c(100*(d$halland[j]/d$halland - 1), 100*(d$halland[j]/d$riket[j] - 1), 100*(d$riket[j]/d$riket - 1))
  n <- unlist(lapply(k$tidsserie, function(x) x$n))
  egna <- textens_tal(paste(c(k$beskrivning, k$namn, k$enhet, k$enhetstext, unlist(lapply(k$noter, function(x) x$text))), collapse = " "))$varde
  list(tal = abs(c(d$halland, d$riket, under, lagen, skill, kvot, n)),
       hela = c(textbank_platser(k, d), k$rank, k$rank_av, m + 1, ar, egna, FRIA_TAL))
}

FEL_ORD <- c("oroande", "alarmerande", "glädjande", "imponerande", "anmärkningsvärt", "värt att notera", "det är viktigt att",
             "paradigm", "emellertid", "föreligger", "ger vid handen", "utfall på", "målsättning", "red flag", "måttet visar", "figuren visar",
             "diagrammet", "hastighet av", "helt klart", "tydligen")
TANKSTRECK <- c(intToUtf8(0x2014), intToUtf8(0x2013))

prova_text <- function(var, text) {
  l <- tolower(text)
  for (o in FEL_ORD) if (grepl(o, l, fixed = TRUE)) lagg(var, "ordet \"", o, "\"")
  for (s in TANKSTRECK) if (grepl(s, text, fixed = TRUE)) lagg(var, "tankstreck")
  if (grepl("%", text, fixed = TRUE)) lagg(var, "skriv ut procent")
  if (grepl("[0-9][.][0-9]", text)) lagg(var, "decimalpunkt")
  if (!grepl("[.]$", text)) lagg(var, "saknar punkt på slutet")
  if (grepl("  ", text, fixed = TRUE)) lagg(var, "dubbla blanksteg")
}

prova_tal <- function(var, text, ids) {
  s <- lapply(ids, function(id) stod(kpier[[id]]))
  tal <- unlist(lapply(s, `[[`, "tal")); hela <- unlist(lapply(s, `[[`, "hela"))
  tal <- tal[is.finite(tal)]
  t <- textens_tal(text)
  for (i in seq_len(nrow(t))) {
    ok <- any(abs(round(tal, t$dec[i]) - t$varde[i]) < 1e-6) || any(abs(tal - t$varde[i]) <= 0.5*10^(-t$dec[i]) + 1e-6) ||
      t$varde[i] %in% hela
    if (!ok) lagg(var, "talet ", t$text[i], " finns inte i datan")
  }
}

for (id in names(bank$kpi)) {
  k <- kpier[[id]]
  if (is.null(k)) { lagg(id, "måttet finns inte i rapporten"); next }
  text <- bank$kpi[[id]]
  prova_text(id, text)
  prova_tal(id, text, id)
  antal <- length(gregexpr("[.!?]( |$)", text)[[1]])
  if (antal > 5 || nchar(text) > 700) lagg(id, antal, " meningar och ", nchar(text), " tecken")
  # Platsen som nämns för det senaste året ska vara den som figuren visar
  if (!is.null(k$rank) && k$rank != tail(textbank_platser(k), 1))
    cat("OBS ", id, ": figuren visar plats ", k$rank, " men de avrundade värdena ger ", tail(textbank_platser(k), 1), "\n", sep = "")
}

avsnitt <- list(); kapitel <- list()
for (s in resultat$ar$sektioner) if (!is.null(s$delar)) {
  kapitel[[s$id]] <- vapply(s$kpier, function(k) k$id, "")
  for (d in s$delar) avsnitt[[d$id]] <- unlist(d$kpi_ids)
}
for (id in names(bank$avsnitt)) {
  if (is.null(avsnitt[[id]])) { lagg(id, "avsnittet finns inte"); next }
  prova_text(id, bank$avsnitt[[id]]); prova_tal(id, bank$avsnitt[[id]], avsnitt[[id]])
  if (nchar(bank$avsnitt[[id]]) > 420) lagg(id, "inledningen är ", nchar(bank$avsnitt[[id]]), " tecken")
}
for (id in names(bank$punkter)) {
  if (length(bank$punkter[[id]]) > 6) lagg(id, "fler än sex punkter")
  for (p in bank$punkter[[id]]) {
    if (!(p$kpi_id %in% kapitel[[id]])) { lagg(id, "punkten pekar på ", p$kpi_id, " som inte finns i kapitlet"); next }
    prova_text(paste(id, p$kpi_id), p$text)
    # Kontraktet: en punkt är en mening
    if (length(gregexpr("[.!?]( |$)", p$text)[[1]]) != 1) lagg(paste(id, p$kpi_id), "punkten ska vara en mening")
    # En punkt kan jämföra flera mått i kapitlet, men talen ska finnas i något av dem
    prova_tal(paste(id, p$kpi_id), p$text, kapitel[[id]])
  }
}

saknas <- setdiff(names(kpier), names(bank$kpi))
cat(length(bank$kpi), "analyser,", length(bank$avsnitt), "inledningar,", sum(lengths(bank$punkter)), "punkter.",
    length(saknas), "mått saknar text.\n")
utan_dek <- setdiff(names(avsnitt), names(bank$avsnitt))
if (length(utan_dek)) cat("Avsnitt utan inledning:", paste(utan_dek, collapse = ", "), "\n")

if (length(fel)) {
  cat("\n", length(fel), " saker att rätta, inga avtryck skrevs:\n", paste0("  ", fel, collapse = "\n"), "\n", sep = "")
} else {
  ids <- intersect(names(kpier), names(bank$kpi))
  ut <- data.frame(id = ids, avtryck = vapply(ids, function(id) textbank_avtryck(kpier[[id]]), ""))
  utils::write.csv(ut, TEXTBANK_AVTRYCK, row.names = FALSE, fileEncoding = "UTF-8")
  cat("Alla tal stämmer med datan. Avtryck skrivna för", nrow(ut), "mått.\n")
}
