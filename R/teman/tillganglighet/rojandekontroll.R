# rojandekontroll.R — Minsta antal och skydd mot att dolda värden räknas fram.
#
# Körs på TVÅ ställen med samma regler:
#   1. I regionens miljö, direkt efter uttaget ur datalagret och innan filen
#      lämnar miljön: tg_rojandekontroll() döljer celler.
#   2. I rapportens byggsteg: tg_kontrollera_aggregat() stoppar bygget om en fil
#      som kommer in bryter mot reglerna. En fil som har missat kontrollen kan
#      alltså aldrig bli en rapport.
#
# En CELL är värdet för en indikator, en enhet (eller dimensionskategori) och en
# månad. Alla gränser i en cell (30, 60, 90 dagar …) delar nämnaren n och döljs
# tillsammans. Reglerna gäller lika på alla nivåer och i alla dimensioner
# (docs/tillganglighet-kapitel.md, avsnittet Minsta antal):
#
#   R1 Primär        0 < n < MIN_N: cellen visas inte.
#   R2 Komplementär  I varje additiv grupp (en förälder och dess barn på samma
#                    organisationsnivå eller i samma dimension) där föräldern
#                    visas gäller: finns något dolt ska minst TVÅ barn vara dolda,
#                    och det dolda totalt (föräldern minus de synliga barnen) ska
#                    vara minst MIN_N. Annars döljs också det synliga barnet med
#                    minst n, tills villkoret håller. En rest (föräldern minus
#                    alla barn, alltså enheter som inte redovisas) mellan 1 och
#                    MIN_N - 1 räknas som något dolt.
#   R3 Kaskad        En dold enhet vars barn alla syns skulle kunna räknas fram
#                    ur dem. Då döljs också barnet med minst n (R2 tar resten).
#   R4 Noll          n = 0 är inget värde (visas som "–"), inte en dold cell.
#
# Varför ingen avrundning eller brus: verksamheterna behöver exakta tal för sina
# egna enheter, och datan används internt. Varför ingen egen regel för täljaren:
# väntetid är ingen känslig egenskap i sig, och med n >= MIN_N går det inte att
# peka ut en person ur andelen. Det känsliga, att någon står i en viss kö,
# skyddas av R1 och R2.
#
# Tidsdifferenser: varje månad är en egen ögonblicksbild (väntande) eller ett
# eget flöde (genomförda); inga löpande summor publiceras. Kvartal och år får
# därför aldrig räknas fram ur publicerade månader utan tas ut och kontrolleras
# för sig i regionens miljö.

TG_MIN_N <- 10L

TG_ORG_NIVAER <- c("region", "forvaltning", "verksamhet", "kommun", "mottagning", "sjukhus", "vardcentral", "avdelning")

# ── Hjälpare ─────────────────────────────────────────────────────────────────

#' Additiva grupper: varje enhets förälder och nivågrupp ("org" eller dimensionen).
tg_grupper <- function(enheter) {
  enheter |>
    filter(!is.na(parent_id)) |>
    mutate(grupp = if_else(niva %in% TG_ORG_NIVAER, "org", niva)) |>
    select(enhet_id = id, parent_id, grupp)
}

#' Grupperna med synlig förälder och vad som är dolt i dem.
#' `celler`: period, indikator, enhet_id, n (sant n, eller NA om okänt), dold.
grupplage <- function(celler, grupper, min_n) {
  foraldrar <- celler |>
    select(period, indikator, parent_id = enhet_id, n_foralder = n, foralder_dold = dold)
  celler |>
    inner_join(grupper, by = "enhet_id") |>
    inner_join(foraldrar, by = c("period", "indikator", "parent_id")) |>
    filter(!foralder_dold) |>
    group_by(period, indikator, parent_id, grupp) |>
    mutate(k = sum(dold),
           dolt_totalt = first(n_foralder) - sum(n[!dold]),
           rest = first(n_foralder) - sum(n)) |>
    ungroup()
}

#' Döljer celler enligt R1–R4. In: långt format med kolumnerna period,
#' indikator, enhet_id, grans, n, antal. Ut: samma rader med n och antal tomma
#' för dolda celler samt undertryckt (TRUE/FALSE) och orsak.
tg_rojandekontroll <- function(d, enheter, min_n = TG_MIN_N) {
  grupper <- tg_grupper(enheter)
  celler <- d |>
    distinct(period, indikator, enhet_id, n) |>
    mutate(dold = n > 0 & n < min_n, orsak = if_else(dold, "primar", NA_character_))

  dolj <- function(celler, valda) {
    if (!nrow(valda)) return(celler)
    celler |>
      left_join(mutate(distinct(valda), ny = TRUE), by = c("period", "indikator", "enhet_id")) |>
      mutate(orsak = if_else(!dold & !is.na(ny), "komplement", orsak), dold = dold | !is.na(ny)) |>
      select(-ny)
  }

  for (varv in 1:100) {
    fore <- sum(celler$dold)

    # R2: en ny dold medlem per grupp och varv, den synliga med minst n
    r2 <- grupplage(celler, grupper, min_n) |>
      group_by(period, indikator, parent_id, grupp) |>
      filter((first(k) >= 1 | (first(rest) > 0 & first(rest) < min_n)) &
               (first(k) < 2 | first(dolt_totalt) < min_n)) |>
      filter(!dold, n > 0) |>
      slice_min(n, n = 1, with_ties = FALSE) |>
      ungroup() |>
      select(period, indikator, enhet_id)
    celler <- dolj(celler, r2)

    # R3: dold förälder vars barn i en grupp alla syns
    dolda <- celler |> filter(dold) |> select(period, indikator, parent_id = enhet_id)
    r3 <- celler |>
      inner_join(grupper, by = "enhet_id") |>
      inner_join(dolda, by = c("period", "indikator", "parent_id")) |>
      group_by(period, indikator, parent_id, grupp) |>
      filter(!any(dold), n > 0) |>
      slice_min(n, n = 1, with_ties = FALSE) |>
      ungroup() |>
      select(period, indikator, enhet_id)
    celler <- dolj(celler, r3)

    if (sum(celler$dold) == fore) break
  }

  d |>
    left_join(celler |> select(period, indikator, enhet_id, dold, orsak), by = c("period", "indikator", "enhet_id")) |>
    mutate(n = if_else(dold, NA_integer_, n),
           antal = if_else(dold, NA_integer_, antal),
           undertryckt = dold,
           orsak = coalesce(orsak, "")) |>
    select(-dold)
}

# ── Läsning och kontroll av en inkommande fil ────────────────────────────────

TG_KOLUMNER <- c("period", "indikator", "enhet_id", "grans", "n", "antal", "undertryckt", "orsak",
                 "kub_matt_id", "kalla", "uttag", "syntetisk")

#' Läser en aggregatfil med rätt typer.
tg_las_aggregat <- function(fil) {
  readr::read_csv(fil, show_col_types = FALSE, na = c(""),
                  col_types = readr::cols(
                    period = "c", indikator = "c", enhet_id = "c", grans = "c",
                    n = "i", antal = "i", undertryckt = "l", orsak = "c",
                    kub_matt_id = "i", kalla = "c", uttag = "c", syntetisk = "l"))
}

#' Stoppar med en lista över fel om filen bryter mot kontraktet eller reglerna.
#' Kontrollen behöver inte de dolda värdena: allt den prövar går att räkna ur
#' det som syns. Returnerar filen osynligt när allt stämmer.
tg_kontrollera_aggregat <- function(d, enheter, min_n = TG_MIN_N, indikatorer = names(tg_indikatorer)) {
  fel <- character(0)
  saknas <- setdiff(TG_KOLUMNER, names(d))
  if (length(saknas)) stop("Aggregatfilen saknar kolumnerna: ", paste(saknas, collapse = ", "), call. = FALSE)

  okanda_ind <- setdiff(unique(d$indikator), indikatorer)
  if (length(okanda_ind)) fel <- c(fel, paste("Okända indikatorer:", paste(okanda_ind, collapse = ", ")))
  okanda_enh <- setdiff(unique(d$enhet_id), enheter$id)
  if (length(okanda_enh)) fel <- c(fel, paste("Okända enheter:", paste(head(okanda_enh, 10), collapse = ", ")))
  if (any(!grepl("^[0-9]{4}-[0-9]{2}-01$", d$period))) fel <- c(fel, "Perioder ska skrivas ÅÅÅÅ-MM-01")

  dubbel <- d |> count(period, indikator, enhet_id, grans) |> filter(n > 1)
  if (nrow(dubbel)) fel <- c(fel, sprintf("%d rader förekommer mer än en gång (period, indikator, enhet, gräns)", nrow(dubbel)))

  # Dolda celler får inte bära värden, synliga måste ha dem
  if (any(d$undertryckt & (!is.na(d$n) | !is.na(d$antal)))) fel <- c(fel, "Undertryckta rader har kvar värden")
  synlig <- filter(d, !undertryckt)
  if (any(is.na(synlig$n))) fel <- c(fel, "Synliga rader saknar n")
  blandad <- d |> group_by(period, indikator, enhet_id) |> filter(n_distinct(undertryckt) > 1) |> ungroup()
  if (nrow(blandad)) fel <- c(fel, "En cell är dold för vissa gränser men inte för andra")

  # R1: ingen synlig cell under gränsen
  r1 <- synlig |> filter(n > 0, n < min_n) |> distinct(period, indikator, enhet_id)
  if (nrow(r1)) fel <- c(fel, sprintf("R1: %d synliga celler har n under %d (t.ex. %s %s %s)",
                                      nrow(r1), min_n, r1$indikator[1], r1$enhet_id[1], r1$period[1]))

  # Täljaren ryms i nämnaren (utom kvoter, där täljaren är ett annat flöde) och
  # gränserna är kumulativa (inom 30 <= inom 60 <= inom 90)
  andel <- synlig |> filter(grans != "taljare", !is.na(antal))
  if (any(andel$antal > andel$n)) fel <- c(fel, "Täljaren är större än nämnaren i någon cell")
  kum <- synlig |>
    filter(grans %in% c("30", "60", "90")) |>
    select(period, indikator, enhet_id, grans, antal) |>
    pivot_wider(names_from = grans, values_from = antal)
  if (all(c("30", "60", "90") %in% names(kum)) &&
      any(kum$`30` > kum$`60` | kum$`60` > kum$`90`, na.rm = TRUE)) {
    fel <- c(fel, "Andelarna inom 30, 60 och 90 dagar är inte kumulativa i någon cell")
  }

  # R2 och R3, prövade på det som syns
  grupper <- tg_grupper(enheter)
  celler <- d |> distinct(period, indikator, enhet_id, n, dold = undertryckt)
  lage <- grupplage(celler, grupper, min_n) |>
    distinct(period, indikator, parent_id, grupp, k, dolt_totalt)
  r2 <- lage |> filter(k == 1 | (k >= 2 & dolt_totalt < min_n) | (k == 0 & dolt_totalt > 0 & dolt_totalt < min_n))
  if (nrow(r2)) fel <- c(fel, sprintf("R2: %d grupper där ett dolt värde kan räknas fram (t.ex. %s %s, barn till %s)",
                                      nrow(r2), r2$indikator[1], r2$period[1], r2$parent_id[1]))
  r3 <- celler |>
    inner_join(grupper, by = "enhet_id") |>
    inner_join(celler |> filter(dold) |> select(period, indikator, parent_id = enhet_id), by = c("period", "indikator", "parent_id")) |>
    group_by(period, indikator, parent_id, grupp) |>
    filter(!any(dold)) |>
    ungroup()
  if (nrow(r3)) fel <- c(fel, sprintf("R3: dolda enheter vars barn alla syns (t.ex. %s %s %s)",
                                      r3$indikator[1], r3$parent_id[1], r3$period[1]))

  if (length(fel)) stop("Aggregatfilen klarar inte kontrollen:\n- ", paste(fel, collapse = "\n- "), call. = FALSE)
  invisible(d)
}
