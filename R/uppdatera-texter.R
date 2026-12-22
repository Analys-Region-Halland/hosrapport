# uppdatera-texter.R: lägg in de skrivna texterna och exportera, utan att räkna om datan
#
# Används när bara texterna i R/teman/oppen/texter/ har ändrats. Räkna om datan
# med R/bearbeta.R, som också läser texterna.

source("paket.R")
source("R/gemensam/textbank.R")

resultat <- readRDS("data/bearbetad-hos.rds")
resultat$ar$sektioner <- textbank_lagg_in(resultat$ar$sektioner)
saveRDS(resultat, "data/bearbetad-hos.rds")
source("R/exportera.R")
