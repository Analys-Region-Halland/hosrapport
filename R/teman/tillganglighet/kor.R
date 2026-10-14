# kor.R — Bygger kapitlet Tillgänglighet fristående, utan resten av pipelinen.
# Skriver app/public/data/manad-tillganglighet.json och lägger kapitlet i
# index.json på plats. Hela pipelinen (R/exportera.R) gör samma sak.
#
#   Rscript R/teman/tillganglighet/kor.R
#
# Riktigt uttag: sätt TILLGANGLIGHET_AGGREGAT till filens sökväg först.

source("paket.R")
source("R/teman/tillganglighet/bygg.R")
tg_exportera()
