# varden-i-siffror-lang.R, råfilerna från Vården i siffror till en lång tabell
#
# Läser data/raw/vis/grupp_*.rds (R/hamta/varden-i-siffror.R) och skriver
#   data/oppen/vis.rds       en rad per mått, enhet och period
#   data/oppen/vis-meta.rds  en rad per mått med namn, riktning, källa och täckning
#
# Regionernas id är Koladas ("0013" Halland, "0000" riket), så att alla källor
# har samma nycklar. Sjukhus och kommuner har Vården i siffrors id som enhet_id
# och Halland som överordnad.

# Körs från projektets rot, som övriga skript
source("R/hamta/varden-i-siffror.R", encoding = "UTF-8")

NIVA <- c("Land" = "riket", "Region" = "region", "Sjukhus" = "sjukhus", "Kommun" = "kommun")
UPPLOSNING <- c("Månad" = "manad", "Kvartal" = "kvartal", "Tertial" = "tertial", "Halvår" = "halvar", "År" = "ar")

las_grupp <- function(fil) {
  d <- readRDS(fil)
  if (!nrow(d)) return(NULL)
  d |>
    filter(organizationType %in% names(NIVA), gender == "Totalt" | is.na(gender), !is.na(value)) |>
    transmute(
      matt = measureId,
      matt_namn = measureName,
      niva = unname(NIVA[organizationType]),
      enhet_id = ifelse(niva == "riket", "0000",
                        ifelse(niva == "region", sprintf("00%s", organizationCode), organizationId)),
      enhet = organizationName,
      period = vis_period(period, periodType),
      upplosning = unname(UPPLOSNING[periodType]),
      varde = as.numeric(value),
      taljare = as.numeric(numerator),
      n = as.numeric(denominator),
      mal = as.numeric(targetValue)
    )
}

filer <- list.files(VIS_MAPP, pattern = "^grupp_", full.names = TRUE)
vis <- bind_rows(lapply(filer, las_grupp)) |> distinct(matt, enhet_id, period, upplosning, .keep_all = TRUE)
cat("rader", nrow(vis), "mått", n_distinct(vis$matt), "\n")
print(count(vis, niva, upplosning))

dir.create("data/oppen", showWarnings = FALSE)
kat <- readRDS("_claude_arbete/oppna-data/api/vis_katalog.rds")
meta <- vis |>
  group_by(matt, upplosning) |>
  summarise(
    namn = first(matt_namn),
    forsta = min(period), senaste = max(period),
    regioner = n_distinct(enhet_id[niva == "region"]),
    regioner_senast = n_distinct(enhet_id[niva == "region" & period == max(period)]),
    riket = any(niva == "riket"),
    sjukhus = n_distinct(enhet_id[niva == "sjukhus"]),
    kommuner = n_distinct(enhet_id[niva == "kommun"]),
    halland_senaste = suppressWarnings(max(period[enhet_id == "0013"])),
    halland = last(varde[enhet_id == "0013"][order(period[enhet_id == "0013"])]),
    halland_n = last(n[enhet_id == "0013"][order(period[enhet_id == "0013"])]),
    riket_varde = last(varde[niva == "riket"][order(period[niva == "riket"])]),
    mal = suppressWarnings(max(mal, na.rm = TRUE)),
    .groups = "drop") |>
  left_join(kat |> select(matt = id, kalla, desiredValue, unit), by = "matt")

# Id i data är measureId; koppla till katalogens id (apiId) även när de skiljer sig
saveRDS(vis |> select(-matt_namn, -mal), "data/oppen/vis.rds")
saveRDS(meta, "data/oppen/vis-meta.rds")
cat("utan katalogpost", sum(is.na(meta$kalla)), "av", nrow(meta), "\n")
ut <- meta |> mutate(across(where(is.numeric), function(v) round(v, 2)))
write.table(ut, "_claude_arbete/oppna-data/api/vis_oversikt_regioner.tsv", sep = "\t", row.names = FALSE, quote = FALSE, fileEncoding = "UTF-8")
cat("klar, MB", round(file.size("data/oppen/vis.rds")/1e6, 1), "\n")
