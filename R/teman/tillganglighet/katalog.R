# katalog.R — Tillgänglighet (intern månadsuppföljning): avsnitt, indikatorer,
# enheter och kopplingen till måtten i datalagrets modell "Tillgänglighet" (KUB).
#
# Kapitlets logik (docs/tillganglighet-kapitel.md):
#   - En indikator är ETT LED I PATIENTENS VÄG SETT UR ETT PERSPEKTIV: väntande
#     vid månadens slut (kön) eller genomförda under månaden (den väntan
#     patienterna faktiskt hade). Perspektiven är olika frågor och får därför
#     var sin indikator, status och rad i Läget i korthet.
#   - Gränserna 30, 60 och 90 dagar är INTE egna indikatorer. De är varianter av
#     samma indikator (fältet `granser`): läsaren väljer gräns ovanför analysen,
#     och analystexten, figuren och statusen följer med. Standard är lagens gräns.
#   - Fördelningen över väntetidsintervall (väntetidsprofilen) är en visning i
#     figuren, inte en indikator.
#   - Organisation är nivåer under regionen (nedborrning), yrkeskategori och fas
#     är dimensioner (egen flik i figuren, ingen nedborrning).
#
# Mått-id:n är D_Mått_ID i KUB_Tillgänlighet_Metrics.xlsx. Månadsuttaget ska
# använda den FRYSTA tabellen (F_VäntetidFryst) där den finns: den dagliga
# tabellen ändras i efterhand när registreringar rättas, den frysta ger samma
# tal som rapporterades den månaden. Mått som bara finns i den dagliga tabellen
# är markerade med kalla = "dag".

# ── Mätperiod ────────────────────────────────────────────────────────────────
# Cosmic infördes 2025-03-29. Data före april 2025 kommer ur ett annat system
# och är inte jämförbar; serien börjar därför i april 2025.
TG_FORSTA_MANAD <- as.Date("2025-04-01")

# ── Avsnitt ──────────────────────────────────────────────────────────────────
# Dekarna beskriver vad avsnittet svarar på (stilguiden 3.4: ingen statusräkning).
tg_avsnitt <- tribble(
  ~id,          ~namn,                                         ~dek,
  "primarvard", "Primärvården",
    "Vårdgarantins tre dagar till medicinsk bedömning, och om de planerade återbesöken blir av i tid.",
  "kon",        "Specialiserad vård: kön vid månadens slut",
    "Hur länge de som fortfarande väntar har väntat. Kön visar vad som kommer och vilka som redan har passerat gränsen.",
  "genomforda", "Specialiserad vård: genomförd vård under månaden",
    "Hur länge de som fick sin vård under månaden hade väntat. Andelen kan sjunka när verksamheten tar hand om dem som väntat längst.",
  "bup",        "Barn- och ungdomspsykiatrin",
    "Den förstärkta vårdgarantin för barn och unga: 30 dagar till första bedömning och 30 dagar till fördjupad utredning eller behandling.",
  "akut",       "Akutmottagningarna",
    "Tiden på akutmottagningen, från ankomst till bedömning och till att besöket avslutas.",
  "kapacitet",  "Kön och kapaciteten",
    "Varför kön växer eller krymper: hur många som tillkommer, hur många som får vård och hur stor del av kön som redan har en tid."
)

# ── Enheter ──────────────────────────────────────────────────────────────────
# Exempelstruktur. Verksamheterna och mottagningarna är generiska namn, inte
# regionens organisationsregister; kommunerna är vårdcentralerna i kommunen
# oavsett driftform. Riktiga enhets-id (HSA eller datalagrets nyckel) ersätter
# dem när uttaget görs. `dimension` = kategorier som summerar till regionen men
# inte är organisation (ingen nedborrning).
tg_enheter <- tribble(
  ~id,                 ~namn,                         ~kortnamn,         ~niva,            ~parent_id, ~ordning,
  "0013",              "Region Halland",              "Halland",         "region",         NA,         0L,
  # Specialiserad vård: verksamheter
  "ortopedi",          "Ortopedi",                    NA,                "verksamhet",     "0013",     NA,
  "kirurgi",           "Kirurgi",                     NA,                "verksamhet",     "0013",     NA,
  "urologi",           "Urologi",                     NA,                "verksamhet",     "0013",     NA,
  "kvinnosjukvard",    "Kvinnosjukvård",              NA,                "verksamhet",     "0013",     NA,
  "ogon",              "Ögonsjukvård",                NA,                "verksamhet",     "0013",     NA,
  "onh",               "Öron-, näs- och halssjukvård", "Öron-näsa-hals", "verksamhet",     "0013",     NA,
  "medicin",           "Internmedicin",               NA,                "verksamhet",     "0013",     NA,
  "hud",               "Hudsjukvård",                 NA,                "verksamhet",     "0013",     NA,
  "vuxenpsykiatri",    "Vuxenpsykiatri",              NA,                "verksamhet",     "0013",     NA,
  "bild",              "Bild- och funktionsmedicin",  "Bild och funktion", "verksamhet",   "0013",     NA,
  "fysiologi",         "Klinisk fysiologi",           NA,                "verksamhet",     "0013",     NA,
  "endoskopi",         "Endoskopi",                   NA,                "verksamhet",     "0013",     NA,
  "ovriga-op",         "Övriga verksamheter",         "Övriga",          "verksamhet",     "0013",     99L,
  # Primärvård: vårdcentralerna per kommun, norr till söder
  "kungsbacka-vc",     "Kungsbacka",                  NA,                "kommun",         "0013",     1L,
  "varberg-vc",        "Varberg",                     NA,                "kommun",         "0013",     2L,
  "falkenberg-vc",     "Falkenberg",                  NA,                "kommun",         "0013",     3L,
  "hylte-vc",          "Hylte",                       NA,                "kommun",         "0013",     4L,
  "halmstad-vc",       "Halmstad",                    NA,                "kommun",         "0013",     5L,
  "laholm-vc",         "Laholm",                      NA,                "kommun",         "0013",     6L,
  # BUP-mottagningar
  "bup-kungsbacka",    "BUP Kungsbacka",              "Kungsbacka",      "mottagning",     "0013",     1L,
  "bup-varberg",       "BUP Varberg",                 "Varberg",         "mottagning",     "0013",     2L,
  "bup-halmstad",      "BUP Halmstad",                "Halmstad",        "mottagning",     "0013",     3L,
  # Akutmottagningar
  "akut-varberg",      "Akutmottagningen Varberg",    "Varberg",         "sjukhus",        "0013",     1L,
  "akut-halmstad",     "Akutmottagningen Halmstad",   "Halmstad",        "sjukhus",        "0013",     2L,
  # Dimension: yrkeskategori (primärvårdens medicinska bedömning)
  "yrke-lakare",       "Läkare",                      NA,                "yrkeskategori",  "0013",     1L,
  "yrke-sjukskoterska","Sjuksköterska",               NA,                "yrkeskategori",  "0013",     2L,
  "yrke-fysioterapeut","Fysioterapeut",               NA,                "yrkeskategori",  "0013",     3L,
  "yrke-psykolog",     "Psykolog",                    NA,                "yrkeskategori",  "0013",     4L,
  "yrke-ovriga",       "Övriga legitimerade",         "Övriga",          "yrkeskategori",  "0013",     5L,
  # Dimension: fas (kön och kapaciteten)
  "fas-forsta",        "Första kontakt",              NA,                "fas",            "0013",     1L,
  "fas-undersokning",  "Undersökning",                NA,                "fas",            "0013",     2L,
  "fas-operation",     "Operation eller åtgärd",      "Operation",       "fas",            "0013",     3L
)

TG_DIMENSIONER <- c("yrkeskategori", "fas")

# Enhetsuppsättningar som indikatorerna delar
TG_SPEC_FORSTA  <- c("ortopedi", "kirurgi", "urologi", "kvinnosjukvard", "ogon", "onh", "medicin", "hud", "vuxenpsykiatri")
TG_SPEC_OP      <- c("ortopedi", "kirurgi", "urologi", "kvinnosjukvard", "ogon", "onh", "ovriga-op")
TG_SPEC_US      <- c("bild", "fysiologi", "endoskopi")
TG_KOMMUNER     <- c("kungsbacka-vc", "varberg-vc", "falkenberg-vc", "hylte-vc", "halmstad-vc", "laholm-vc")
TG_BUP          <- c("bup-kungsbacka", "bup-varberg", "bup-halmstad")
TG_AKUT         <- c("akut-varberg", "akut-halmstad")
TG_YRKEN        <- c("yrke-lakare", "yrke-sjukskoterska", "yrke-fysioterapeut", "yrke-psykolog", "yrke-ovriga")
TG_FASER        <- c("fas-forsta", "fas-undersokning", "fas-operation")

# ── Indikatorer ──────────────────────────────────────────────────────────────
# typ:
#   grans     andel inom en gräns i dagar; `granser` är varianterna, `standard`
#             den som är indikatorns rubrikvärde (lagens gräns)
#   maldatum  andel inom medicinskt måldatum (återbesök)
#   andel     annan andel (akutens timmar, bokade)
#   kvot      täljare genom nämnare i procent (balansmått)
#   antal     antal (köns storlek)
# perspektiv: "vantande" (ögonblicksbild sista dagen i månaden) eller
#   "genomforda" (under månaden). Styr analystextens ordval.
# profil: väntetidsprofilen (0–30, 31–60, 61–90, över 90 dagar) finns som visning.
# mal: EXEMPELMÅL tills regionen beslutat målvärden. Status: I fas vid målet,
#   Bevaka inom `bevaka` procentenheter under, annars Avvikelse. NA = beskrivande.
# kub: D_Mått_ID för nämnare (n) och täljare per gräns, fryst tabell där den finns.
tg_indikatorer <- list(
  # ── Primärvården ──
  list(id = "tg-pv-bedomning", avsnitt = "primarvard", typ = "grans",
       namn = "Medicinsk bedömning inom tre dagar",
       matt_kort = "Andel vårdgarantibesök med medicinsk bedömning inom tre dagar",
       perspektiv = "genomforda", granser = 3L, standard = 3L, mal = 90, bevaka = 5,
       enheter = TG_KOMMUNER, dimension = TG_YRKEN,
       kub = list(n = 693L, inom = list(`3` = 694L), andel = list(`3` = 649L), kalla = "fryst")),
  list(id = "tg-pv-forsta-linjen", avsnitt = "primarvard", typ = "grans",
       namn = "Första linjen för barn och unga: bedömning inom tre dagar",
       matt_kort = "Andel vårdgarantibesök i första linjen för barn och unga med medicinsk bedömning inom tre dagar",
       perspektiv = "genomforda", granser = 3L, standard = 3L, mal = 90, bevaka = 5,
       enheter = character(0), dimension = character(0),
       kub = list(n = 664L, inom = list(`3` = 665L), andel = list(`3` = 634L), kalla = "fryst")),
  list(id = "tg-pv-aterbesok", avsnitt = "primarvard", typ = "maldatum",
       namn = "Återbesök i primärvården inom medicinskt måldatum",
       matt_kort = "Andel genomförda återbesök i primärvården som skedde senast på det medicinska måldatumet",
       perspektiv = "genomforda", mal = 85, bevaka = 5,
       enheter = TG_KOMMUNER, dimension = character(0),
       kub = list(n = 689L, inom = list(maldatum = 691L), andel = list(maldatum = 647L), kalla = "fryst")),

  # ── Kön vid månadens slut ──
  list(id = "tg-vant-forsta", avsnitt = "kon", typ = "grans", profil = TRUE,
       namn = "Väntande till första kontakt",
       matt_kort = "Andel av de väntande till första kontakt i specialiserad vård som väntat högst {g} dagar",
       perspektiv = "vantande", granser = c(30L, 60L, 90L), standard = 90L, mal = 80, bevaka = 5,
       enheter = TG_SPEC_FORSTA, dimension = character(0),
       kub = list(n = 701L, inom = list(`30` = 702L, `60` = 703L, `90` = 704L), over = 705L,
                  andel = list(`30` = 653L, `60` = 654L, `90` = 655L), kalla = "fryst")),
  list(id = "tg-vant-undersokning", avsnitt = "kon", typ = "grans", profil = TRUE,
       namn = "Väntande till undersökning",
       matt_kort = "Andel av de väntande till undersökning som väntat högst {g} dagar",
       perspektiv = "vantande", granser = c(30L, 60L, 90L), standard = 90L, mal = 80, bevaka = 5,
       enheter = TG_SPEC_US, dimension = character(0),
       kub = list(n = 711L, inom = list(`30` = 712L, `60` = 713L, `90` = 714L), over = 715L,
                  andel = list(`30` = 659L, `60` = 660L, `90` = 661L), kalla = "fryst")),
  list(id = "tg-vant-operation", avsnitt = "kon", typ = "grans", profil = TRUE,
       namn = "Väntande till operation eller åtgärd",
       matt_kort = "Andel av de väntande till operation eller åtgärd som väntat högst {g} dagar",
       perspektiv = "vantande", granser = c(30L, 60L, 90L), standard = 90L, mal = 80, bevaka = 5,
       enheter = TG_SPEC_OP, dimension = character(0),
       kub = list(n = 706L, inom = list(`30` = 707L, `60` = 708L, `90` = 709L), over = 710L,
                  andel = list(`30` = 656L, `60` = 657L, `90` = 658L), kalla = "fryst")),
  list(id = "tg-vant-aterbesok", avsnitt = "kon", typ = "maldatum",
       namn = "Väntande till återbesök inom medicinskt måldatum",
       matt_kort = "Andel av de väntande till återbesök i specialiserad vård vars medicinska måldatum inte har passerat",
       perspektiv = "vantande", mal = 80, bevaka = 5,
       enheter = TG_SPEC_FORSTA, dimension = character(0),
       kub = list(n = 716L, inom = list(maldatum = 721L), over = 717L, andel = list(maldatum = 663L), kalla = "fryst")),

  # ── Genomförd vård under månaden ──
  list(id = "tg-genf-forsta", avsnitt = "genomforda", typ = "grans", profil = TRUE,
       namn = "Genomförda första kontakter",
       matt_kort = "Andel av månadens genomförda första kontakter i specialiserad vård där patienten väntat högst {g} dagar",
       perspektiv = "genomforda", granser = c(30L, 60L, 90L), standard = 90L, mal = 80, bevaka = 5,
       enheter = TG_SPEC_FORSTA, dimension = character(0),
       kub = list(n = 672L, inom = list(`30` = 673L, `60` = 674L, `90` = 675L), over = 676L,
                  andel = list(`30` = 638L, `60` = 639L, `90` = 640L), kalla = "fryst")),
  list(id = "tg-genf-undersokning", avsnitt = "genomforda", typ = "grans", profil = TRUE,
       namn = "Genomförda undersökningar",
       matt_kort = "Andel av månadens genomförda undersökningar där patienten väntat högst {g} dagar",
       perspektiv = "genomforda", granser = c(30L, 60L, 90L), standard = 90L, mal = 80, bevaka = 5,
       enheter = TG_SPEC_US, dimension = character(0),
       kub = list(n = 682L, inom = list(`30` = 683L, `60` = 684L, `90` = 685L), over = 686L,
                  andel = list(`30` = 644L, `60` = 645L, `90` = 646L), kalla = "fryst")),
  list(id = "tg-genf-operation", avsnitt = "genomforda", typ = "grans", profil = TRUE,
       namn = "Genomförda operationer och åtgärder",
       matt_kort = "Andel av månadens genomförda operationer och åtgärder där patienten väntat högst {g} dagar",
       perspektiv = "genomforda", granser = c(30L, 60L, 90L), standard = 90L, mal = 80, bevaka = 5,
       enheter = TG_SPEC_OP, dimension = character(0),
       kub = list(n = 677L, inom = list(`30` = 678L, `60` = 679L, `90` = 680L), over = 681L,
                  andel = list(`30` = 641L, `60` = 642L, `90` = 643L), kalla = "fryst")),
  list(id = "tg-genf-aterbesok", avsnitt = "genomforda", typ = "maldatum",
       namn = "Genomförda återbesök inom medicinskt måldatum",
       matt_kort = "Andel av månadens genomförda återbesök i specialiserad vård som skedde senast på det medicinska måldatumet",
       perspektiv = "genomforda", mal = 80, bevaka = 5,
       enheter = TG_SPEC_FORSTA, dimension = character(0),
       kub = list(n = 687L, inom = list(maldatum = 692L), over = 688L, andel = list(maldatum = 648L), kalla = "fryst")),

  # ── BUP ──
  list(id = "tg-bup-vant", avsnitt = "bup", typ = "grans",
       namn = "Väntande inom 30 dagar i barn- och ungdomspsykiatrin",
       matt_kort = "Andel av de väntande till första bedömning eller fördjupad utredning och behandling i BUP som väntat högst 30 dagar",
       perspektiv = "vantande", granser = 30L, standard = 30L, mal = 80, bevaka = 5,
       enheter = TG_BUP, dimension = character(0),
       kub = list(n = 773L, inom = list(`30` = 771L), over = 772L, andel = list(`30` = 774L), kalla = "fryst")),
  list(id = "tg-bup-genf", avsnitt = "bup", typ = "grans",
       namn = "Genomförda inom 30 dagar i barn- och ungdomspsykiatrin",
       matt_kort = "Andel av månadens genomförda första bedömningar och fördjupade utredningar eller behandlingar i BUP där barnet väntat högst 30 dagar",
       perspektiv = "genomforda", granser = 30L, standard = 30L, mal = 80, bevaka = 5,
       enheter = TG_BUP, dimension = character(0),
       kub = list(n = 777L, inom = list(`30` = 775L), over = 776L, andel = list(`30` = 778L), kalla = "fryst")),
  list(id = "tg-bup-balans", avsnitt = "bup", typ = "kvot",
       namn = "Första kontakter i förhållande till nya barn i BUP",
       matt_kort = "Genomförda första kontakter i BUP i procent av antalet barn som tillkommit i kön under månaden",
       perspektiv = "genomforda", mal = 100, bevaka = 5,
       enheter = TG_BUP, dimension = character(0),
       kub = list(n = 1112L, taljare = 1114L, andel = 1113L, kalla = "dag")),

  # ── Akut ──
  list(id = "tg-akut-vistelse", avsnitt = "akut", typ = "andel",
       namn = "Vistelsetid högst fyra timmar på akutmottagningen",
       matt_kort = "Andel av besöken på akutmottagningen som avslutades inom fyra timmar från ankomst",
       perspektiv = "genomforda", mal = 75, bevaka = 5,
       enheter = TG_AKUT, dimension = character(0),
       kub = list(n = 739L, inom = list(`4h` = 740L), andel = list(`4h` = 741L), kalla = "fryst")),
  list(id = "tg-akut-bedomning", avsnitt = "akut", typ = "andel",
       namn = "Bedömning inom en timme på akutmottagningen",
       matt_kort = "Andel av besöken på akutmottagningen där patienten bedömdes av hälso- och sjukvårdspersonal inom en timme från ankomst",
       perspektiv = "genomforda", mal = 80, bevaka = 5,
       enheter = TG_AKUT, dimension = character(0),
       kub = list(n = 742L, inom = list(`1h` = 743L), andel = list(`1h` = 744L), kalla = "fryst")),

  # ── Kön och kapaciteten ──
  list(id = "tg-kon-storlek", avsnitt = "kapacitet", typ = "antal", profil = TRUE,
       namn = "Antal väntande i specialiserad vård",
       matt_kort = "Antal patienter som väntar på första kontakt, undersökning eller operation och åtgärd sista dagen i månaden",
       perspektiv = "vantande", mal = NA,
       enheter = character(0), dimension = TG_FASER,
       kub = list(n = 696L, inom = list(`30` = 697L, `60` = 698L, `90` = 699L), over = 700L, kalla = "fryst")),
  list(id = "tg-kon-balans", avsnitt = "kapacitet", typ = "kvot",
       namn = "Köbalans i specialiserad vård",
       matt_kort = "Genomförda första kontakter, undersökningar och operationer i procent av antalet nya beslut om sådan vård under månaden",
       perspektiv = "genomforda", mal = 100, bevaka = 3,
       enheter = character(0), dimension = TG_FASER,
       kub = list(n = 456L, taljare = 569L, kalla = "dag")),
  list(id = "tg-kon-bokade", avsnitt = "kapacitet", typ = "andel",
       namn = "Väntande som har en bokad tid",
       matt_kort = "Andel av de väntande till första kontakt, undersökning eller operation och åtgärd som har en bokad tid",
       perspektiv = "vantande", mal = NA,
       enheter = character(0), dimension = TG_FASER,
       kub = list(n = 446L, inom = list(bokad = 1023L), andel = list(bokad = 1024L), kalla = "dag"))
)
names(tg_indikatorer) <- vapply(tg_indikatorer, `[[`, character(1), "id")
