# exportera.R — Exportera bearbetad data till JSON, DELAT per (vy, sektion).
#
# Frontend lazy-laddar bara den aktiva vyns sektioner. Vi skriver därför:
#   app/public/data/index.json          — manifest: vy-metadata + sektionslista
#   app/public/data/{vy}-{sektion}.json  — en sektions fulla innehåll
# (app/public/ serveras av Vite i både dev och build.)
#
# Manifestets sektionsposter bär även en LÄTT SAMMANFATTNING per område
# (antal indikatorer, statusfördelning, antal delar). Startsidan bygger sina
# områdeskort på den, och slipper därmed ladda megabyte av sektionsdata bara
# för att visa en översikt.
source("paket.R")
source("R/gemensam/kontrakt.R")

resultat <- readRDS("data/bearbetad-hos.rds")

# Hård grind: avbryt med exakt sökväg om strukturen bryter kontraktet
# (frontend i app/src/types.ts). Förhindrar tyst trasig JSON.
validera_kontrakt(resultat)

out_dir <- "app/public/data"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Rensa gamla genererade filer så inget inaktuellt blir kvar
gamla <- list.files(out_dir, pattern = "\\.json$", full.names = TRUE)
if (length(gamla) > 0) invisible(file.remove(gamla))

skriv_json <- function(obj, fil) {
  write(
    toJSON(obj, auto_unbox = TRUE, pretty = FALSE, na = "null", force = TRUE),
    file.path(out_dir, fil)
  )
}

# ── Sammanfattning av en sektion, för manifestet ──
# Håll den liten: bara det startsidans områdeskort faktiskt visar.
sammanfatta_sektion <- function(s) {
  # Beskrivande mått (utan_mal) har ingen målriktning och ska inte räknas i
  # statusfördelningen, även om R ger dem status "gron". Öppna mått som har lagts
  # till (tillagg, R/teman/oppen/bygg.R) räknas inte heller: läget ska betyda
  # samma sak oavsett hur många mått kapitlet byggs ut med.
  tillagda <- vapply(s$kpier, function(k) isTRUE(k$tillagg), logical(1))
  rankade <- Filter(function(k) !isTRUE(k$utan_mal), s$kpier[!tillagda])
  status <- vapply(rankade, function(k) k$status, character(1))
  ut <- list(
    id       = s$id,
    namn     = s$namn,
    n_kpier  = length(s$kpier),
    n_delar  = if (is.null(s$delar)) 0L else length(s$delar),
    status   = list(
      gron = sum(status == "gron"),
      gul  = sum(status == "gul"),
      rod  = sum(status == "rod")
    )
  )
  if (any(tillagda)) ut$n_tillagg <- sum(tillagda)
  ut
}

vyer <- c("dag", "vecka", "manad", "kvartal", "ar")
manifest <- list()
n_filer <- 0L

for (vyn in vyer) {
  v <- resultat[[vyn]]
  # Vy-metadata = allt utom sektioner; sektionslista (id+namn+summering).
  # Filer som hör till ett kapitel i en annan vy (hor_till: de öppna måtten per
  # kvartal och månad) är inga egna kapitel och listas inte.
  meta <- v[setdiff(names(v), "sektioner")]
  meta$sektioner <- lapply(Filter(function(s) is.null(s$hor_till), v$sektioner), sammanfatta_sektion)
  manifest[[vyn]] <- meta

  # En fil per sektion. Den beräknade texten som textbanken sparar skrivs inte ut.
  for (s in v$sektioner) {
    s$kpier <- lapply(s$kpier, function(k) { k$analys_beraknad <- NULL; k })
    skriv_json(s, paste0(vyn, "-", s$id, ".json"))
    n_filer <- n_filer + 1L
  }
}

# Kapitlet Tillgänglighet (kontrakt v2) byggs ur sin egen aggregatfil, inte ur
# bearbetad-hos.rds. Det skriver sin sektionsfil och läggs i månadsvyn.
source("R/teman/tillganglighet/bygg.R")
manifest <- tg_exportera(out_dir, manifest)
n_filer <- n_filer + 1L

skriv_json(manifest, "index.json")

cat(sprintf("JSON exporterad till %s: index.json + %d sektionsfiler\n", out_dir, n_filer))
total_kb <- round(sum(file.info(list.files(out_dir, pattern = "\\.json$", full.names = TRUE))$size) / 1024, 1)
cat("Total storlek:", total_kb, "KB\n")
