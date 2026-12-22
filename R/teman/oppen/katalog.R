# katalog.R: de öppna mått som läggs till i Hälso- och sjukvårdsrapporten
#
# De 76 indikatorerna ur Kolada (R/teman/kolada/config.R) är rapportens grund.
# Här står det som läggs till ur Vården i siffror: ett mått per rad, i det
# avsnitt där det ska visas. Alla mått finns för de 21 regionerna och riket.
#
# Ett mått:
#   m(id, api, namn, riktning, enhet, kalla, ...)
#   id        kort id, blir "vis-<id>" i rapporten och i adressen
#   api       måttets apiId i Vården i siffror (räcker med en unik början)
#   namn      namnet i rapporten
#   riktning  "hog" eller "lag" = åt vilket håll det är bättre, "neutral" = volym-
#             eller strukturmått utan målriktning
#   enhet     nyckel i OPPEN_ENHETER
#   kalla     nyckel i källregistret (R/teman/kolada/kallor.R eller kallor.R här)
#   skr       Kolada-id när måttet redan finns i årsvyn. Då visas det bara i
#             månads- och kvartalsvyn.
#   ars_regel hur årsvärdet räknas när källan bara har månader: "medel" eller
#             "december" (se oppna_ar_ur_manader i bygg.R). Utan regel visas
#             måttet inte i årsvyn. Medianer får aldrig en regel.
#   titel     egen beskrivande titel när källans är oklar
#   sos       måttets id i Socialstyrelsens väntetider. I månadsvyn är det då
#             huvudserien, och Vården i siffror ett val i figuren
#   sos_samma TRUE när källorna har samma tal (ingen väljare, den färskaste används)
#   fil       "sos" för mått som bara finns hos Socialstyrelsen
#
#   not       fotnot under figuren
#
# Ett avsnitt har bara id och mått. Namnen och ordningen står i indelning.R, som
# också har rapportens egna avsnitt: har avsnittet indikatorer ur SKR-rapporten
# läggs de tillagda måtten efter dem.

m <- function(id, api, namn, riktning = "hog", enhet = "procent", kalla, ...) {
  c(list(id = id, api = api, namn = namn, riktning = riktning, enhet = enhet, kalla = kalla), list(...))
}
ms <- function(id, sos, namn, riktning = "hog", enhet = "procent", ...) {
  c(list(id = id, api = NA, namn = namn, riktning = riktning, enhet = enhet, kalla = "sos", fil = "sos", sos = sos), list(...))
}
# Resurser och behov (R/hamta/oppen-resurser.R och oppen-behov.R). Namn, enhet,
# riktning och definition står i metadatan; här bara källnyckeln och det som ska
# heta något annat i rapporten.
mr <- function(id, kalla, ...) c(list(id = id, api = NA, enhet = "", riktning = "", kalla = kalla, fil = "res", res = id), list(...))

# ── Enheter ─────────────────────────────────────────────────────────────────
# enhet     fältet i kontraktet (procent, minuter, antal)
# format    hur talet skrivs i appen (TalFormat)
# text      enheten i figurens undertitel
# suffix    enheten efter talet i analystexten
OPPEN_ENHETER <- list(
  procent     = list(enhet = "procent", format = list(enhet = "procent", decimaler = 1, etikett = "%"),     text = "procent", suffix = " procent"),
  minuter     = list(enhet = "minuter", format = list(enhet = "minuter", decimaler = 0, etikett = "min"),   text = "minuter", suffix = " minuter"),
  minuter1    = list(enhet = "minuter", format = list(enhet = "minuter", decimaler = 1, etikett = "min"),   text = "minuter", suffix = " minuter"),
  dagar       = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = "dagar"),   text = "dagar", suffix = " dagar"),
  dagar0      = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 0, etikett = "dagar"),   text = "dagar", suffix = " dagar"),
  ar          = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = "år"),      text = "år", suffix = " år"),
  per1000     = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = ""),        text = "antal per 1 000 invånare", suffix = " per 1 000 invånare"),
  per1000_0   = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 0, etikett = ""),        text = "antal per 1 000 invånare", suffix = " per 1 000 invånare"),
  per1000_2   = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 2, etikett = ""),        text = "antal per 1 000 invånare", suffix = " per 1 000 invånare"),
  per1000fod  = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = ""),        text = "antal per 1 000 födda", suffix = " per 1 000 födda"),
  per100k     = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = ""),        text = "antal per 100 000 invånare", suffix = " per 100 000 invånare"),
  per100k_0   = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 0, etikett = ""),        text = "antal per 100 000 invånare", suffix = " per 100 000 invånare"),
  per100plats = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = ""),        text = "antal per 100 disponibla vårdplatser", suffix = " per 100 disponibla vårdplatser"),
  kronor_inv  = list(enhet = "antal",   format = list(enhet = "kronor", decimaler = 0, etikett = "kr"),     text = "kronor per invånare", suffix = " kronor per invånare"),
  index100    = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = ""),        text = "index 0 till 100", suffix = " av 100"),
  index10     = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = ""),        text = "poäng", suffix = " poäng"),
  index1      = list(enhet = "antal",   format = list(enhet = "kvot", decimaler = 2, etikett = ""),         text = "index 0 till 1", suffix = ""),
  kvot        = list(enhet = "antal",   format = list(enhet = "kvot", decimaler = 2, etikett = ""),         text = "kvot mellan faktiskt och förväntat antal", suffix = ""),
  bmi         = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 1, etikett = ""),        text = "kroppsmasseindex (BMI)", suffix = ""),
  tander      = list(enhet = "antal",   format = list(enhet = "antal", decimaler = 0, etikett = ""),        text = "antal tänder, median", suffix = " tänder")
)

# ── Måtten per kapitel ──────────────────────────────────────────────────────

# Region Stockholms andel köpt vård går från 50,7 till 32,0 procent mellan 2024
# och 2025 (somatik 54,2 till 26,0), och övriga regioner ligger stilla.
KOPT_VARD_NOT <- paste0("Rikets nedgång 2025 beror på Region Stockholm, där andelen köpt vård föll kraftigt. ",
                        "Övriga regioner ligger i stort sett stilla.")

OPPEN_KAPITEL <- list(

  "skr-syn-pa-varden" = list(
    list(id = "syn-vardcentral", matt = list(
      m("vc-helhet", "helhetsupplevelse_av_besok_pa_halsovardcentral", "Helhetsupplevelse av besöket på vårdcentralen", "hog", "index100", "npe"),
      m("vc-tillganglighet", "upplevd_tillganglighet_till_halsovardcentral", "Upplevd tillgänglighet till vårdcentralen", "hog", "index100", "npe"),
      m("vc-kontinuitet", "upplevd_kontinuitet_pa_halso_och_vardcentral", "Upplevd kontinuitet på vårdcentralen", "hog", "index100", "npe"),
      m("vc-bemotande", "upplevt_bemotande_av_lakare_pa_halsovardcentral", "Upplevt bemötande av läkare på vårdcentralen", "hog", "index100", "npe"),
      m("vc-delaktighet", "upplevd_delaktighet_pa_halsovardcentral", "Upplevd delaktighet på vårdcentralen", "hog", "index100", "npe"),
      m("vc-information", "upplevelse_av_information_pa_halsovardcentral", "Upplevelse av information på vårdcentralen", "hog", "index100", "npe"),
      m("vc-behandling", "upplevelse_av_vard_och_behandling_pa_halsovardcentral", "Upplevelse av vård och behandling på vårdcentralen", "hog", "index100", "npe"),
      m("vc-samordning", "upplevelse_av_hur_samordningen_med_annan_vard_och_omsorg_fungerade", "Upplevd samordning med annan vård och omsorg", "hog", "index100", "npe")
    )),
    list(id = "syn-sjukhusmottagning", matt = list(
      m("mott-tillganglighet", "positiv_upplevelse_av_tillganglighet_hos_patienter_som_besokt_en_oppenvardsmottagning_pa_sjukhus", "Tillgänglighet på sjukhusets mottagningar", "hog", "index100", "npe"),
      m("mott-bemotande", "positiv_upplevelse_av_respekt_och_bemotande_efter_att_ha_besokt_en_oppenvardsmottagning_pa_sjukhus", "Respekt och bemötande på sjukhusets mottagningar", "hog", "index100", "npe"),
      m("mott-delaktighet", "positiv_upplevelse_av_delaktighet_hos_patienter_som_besokt_en_oppenvardsmottagning_pa_sjukhus", "Delaktighet på sjukhusets mottagningar", "hog", "index100", "npe"),
      m("mott-information", "positiv_upplevelse_av_information_och_kunskap_efter_att_ha_besokt_en_oppenvardsmottagning_pa_sjukhus", "Information och kunskap på sjukhusets mottagningar", "hog", "index100", "npe"),
      m("mott-kontinuitet", "positiv_upplevelse_av_kontinuitet_och_samordning_efter_besok_vid_en_oppenvardsmottagning_pa_sjukhus", "Kontinuitet och samordning på sjukhusets mottagningar", "hog", "index100", "npe")
    )),
    list(id = "syn-avdelning", matt = list(
      m("avd-tillganglighet", "positiv_upplevelse_av_tillganglighet_hos_patienter_som_varit_inlagd_pa_sjukhus", "Tillgänglighet under sjukhusvistelsen", "hog", "index100", "npe"),
      m("avd-bemotande", "positiv_upplevelse_av_respekt_och_bemotande_hos_patienter_som_varit_inlagd_pa_sjukhus", "Respekt och bemötande under sjukhusvistelsen", "hog", "index100", "npe"),
      m("avd-information", "positiv_upplevelse_av_information_och_kunskap_hos_patienter_som_varit_inlagd_pa_sjukhus", "Information och kunskap under sjukhusvistelsen", "hog", "index100", "npe"),
      m("avd-kontinuitet", "positiv_upplevelse_av_kontinuitet_och_samordning_hos_patienter_som_varit_inlagd_pa_sjukhus", "Kontinuitet och samordning under sjukhusvistelsen", "hog", "index100", "npe")
    )),
    list(id = "syn-akutmottagning", matt = list(
      m("akut-tillganglighet", "positiv_upplevelse_av_tillganglighet_bland_patienter_som_besokt_en_akutmottagning", "Tillgänglighet på akutmottagningen", "hog", "index100", "npe"),
      m("akut-bemotande", "positiv_upplevelse_av_respekt_och_bemotande_hos_patienter_som_besokt_en_akutmottagning", "Respekt och bemötande på akutmottagningen", "hog", "index100", "npe"),
      m("akut-delaktighet", "positiv_upplevelse_av_delaktighet_i_varden_hos_patienter_som_besokt_en_akutmottagning", "Delaktighet på akutmottagningen", "hog", "index100", "npe"),
      m("akut-information", "positiv_upplevelse_av_information_och_kunskap_hos_patienter_som_besokt_en_akutmottagning", "Information och kunskap på akutmottagningen", "hog", "index100", "npe")
    )),
    list(id = "syn-patientupplevelse", matt = list(
      m("psyk-oppen-helhet", "helhetsupplevelse_av_besok_i_vuxenpsykiatri_oppenvard", "Helhetsupplevelse av besök i vuxenpsykiatrins öppenvård", "hog", "index100", "npe"),
      m("psyk-sluten-helhet", "helhetsupplevelse_av_vistelser_i_vuxenpsykiatri_slutenvard", "Helhetsupplevelse av vistelse i vuxenpsykiatrins slutenvård", "hog", "index100", "npe")
    )),
    list(id = "syn-digitalt", matt = list(
      m("e1177-inloggningar", "inloggningar_pa_1177_etjanster", "Inloggningar på 1177:s e-tjänster", "neutral", "per1000_0", "inera",
        titel = "Antal inloggningar på 1177:s e-tjänster per 1 000 invånare"),
      m("e1177-handlaggning", "handlaggningstid_pa_1177_etjanster", "Handläggningstid för ärenden på 1177", "lag", "timmar", "inera",
        titel = "Handläggningstid för ärenden på 1177:s e-tjänster, median"),
      m("e1177-egenprov", "egen_provhantering_via_1177", "Egen provhantering via 1177", "neutral", "per100k", "inera")
    ))
  ),

  "skr-tillganglighet" = list(
    list(id = "tillg-primarvard", matt = list(
      m("telefoni", "tillganglighetsgaranti_telefoni", "Kontakt med primärvården samma dag, telefon", "hog", "procent", "vantetider", skr = "N79179"),
      m("chatt", "tillganglighetsgaranti_chatt_med_fysisk_person", "Kontakt med primärvården samma dag, chatt", "hog", "procent", "vantetider"),
      m("bedomning", "medicinsk_bedomning_inom_tre_dagar_i_primarvard_samtliga_legitimerade", "Medicinsk bedömning inom tre dagar i primärvården", "hog", "procent", "vantetider", skr = "N79173"),
      m("bedomning-lakare", "medicinsk_bedomning_inom_tre_dagar_i_primarvard_genomford_av_lakare", "Medicinsk bedömning inom tre dagar, läkare", "hog", "procent", "vantetider"),
      m("bedomning-sjukskoterska", "medicinsk_bedomning_inom_tre_dagar_i_primarvard_sjukskoterska", "Medicinsk bedömning inom tre dagar, sjuksköterska", "hog", "procent", "vantetider"),
      m("bedomning-fysioterapeut", "medicinsk_bedomning_inom_tre_dagar_i_primarvard_fysioterapeutsjukgymna", "Medicinsk bedömning inom tre dagar, fysioterapeut", "hog", "procent", "vantetider"),
      m("bedomning-arbetsterapeut", "medicinsk_bedomning_inom_tre_dagar_i_primarvard_arbetsterapeut", "Medicinsk bedömning inom tre dagar, arbetsterapeut", "hog", "procent", "vantetider"),
      m("bedomning-psykolog", "medicinsk_bedomning_inom_tre_dagar_i_primarvard_psykolog", "Medicinsk bedömning inom tre dagar, psykolog", "hog", "procent", "vantetider"),
      m("bedomning-kurator", "medicinsk_bedomning_inom_tre_dagar_i_primarvard_kurator", "Medicinsk bedömning inom tre dagar, kurator", "hog", "procent", "vantetider")
    )),
    list(id = "tillg-specialiserad", matt = list(
      m("vantande-besok", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_specialiserad_var", "Väntande högst 90 dagar på första besök", "hog", "procent", "vantetider", skr = "N79221", sos = "vantande-besok-90"),
      m("genomforda-besok", "genomforda_forsta_besok_inom_90_dagar_i_specialiserad_vard", "Genomförda första besök inom 90 dagar", "hog", "procent", "vantetider", skr = "N79222", sos = "genomforda-besok-90"),
      m("vantande-operation", "vantande_90_dagar_eller_kortare_pa_operationatgard_inom_specialiserad_", "Väntande högst 90 dagar på operation eller åtgärd", "hog", "procent", "vantetider", skr = "N79223", sos = "vantande-operation-90"),
      m("genomforda-operation", "genomforda_operationeratgarder_inom_90_dagar_i_specialiserad_vard", "Genomförda operationer och åtgärder inom 90 dagar", "hog", "procent", "vantetider", skr = "N79224", sos = "genomforda-operation-90"),
      ms("lang-vantan-besok", "vantande-besok-lang", "Väntat längre än 180 dagar på första besök", "lag",
         titel = "Andel av de väntande som har väntat längre än 180 dagar på ett första besök i specialiserad vård"),
      ms("lang-vantan-operation", "vantande-operation-lang", "Väntat längre än 180 dagar på operation eller åtgärd", "lag",
         titel = "Andel av de väntande som har väntat längre än 180 dagar på operation eller åtgärd i specialiserad vård")
    )),
    list(id = "tillg-besok-omrade", matt = list(
      m("vb-kirurgi", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_kirurgisk_vard", "Väntande högst 90 dagar på första besök, kirurgisk vård", "hog", "procent", "vantetider"),
      m("vb-medicin", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_medicinsk_vard", "Väntande högst 90 dagar på första besök, medicinsk vård", "hog", "procent", "vantetider"),
      m("vb-ortopedi", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_ortopedisk_vard", "Väntande högst 90 dagar på första besök, ortopedi", "hog", "procent", "vantetider"),
      m("vb-gynekologi", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_gynekologisk_vard", "Väntande högst 90 dagar på första besök, gynekologi", "hog", "procent", "vantetider"),
      m("vb-ogon", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_ogonsjukvard", "Väntande högst 90 dagar på första besök, ögonsjukvård", "hog", "procent", "vantetider"),
      m("vb-hjarta", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_hjartsjukvard", "Väntande högst 90 dagar på första besök, hjärtsjukvård", "hog", "procent", "vantetider"),
      m("vb-lungor", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_lungsjukvard", "Väntande högst 90 dagar på första besök, lungsjukvård", "hog", "procent", "vantetider"),
      m("vb-reuma", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_reumatologisk_var", "Väntande högst 90 dagar på första besök, reumatologi", "hog", "procent", "vantetider")
    )),
    list(id = "tillg-operation-omrade", matt = list(
      m("vo-ortopedi", "vantande_90_dagar_eller_kortare_pa_operationatgard_inom_ortopedisk_var", "Väntande högst 90 dagar på operation, ortopedi", "hog", "procent", "vantetider"),
      m("vo-kirurgi", "vantande_90_dagar_eller_kortare_pa_operationatgard_inom_kirurgisk_vard", "Väntande högst 90 dagar på operation, kirurgi", "hog", "procent", "vantetider"),
      m("vo-gynekologi", "vantande_90_dagar_eller_kortare_pa_operationatgard_inom_gynekologisk_v", "Väntande högst 90 dagar på operation, gynekologi", "hog", "procent", "vantetider"),
      m("vo-urologi", "vantande_90_dagar_eller_kortare_pa_operationatgard_inom_urologisk_vard", "Väntande högst 90 dagar på operation, urologi", "hog", "procent", "vantetider"),
      m("vo-ogon", "vantande_90_dagar_eller_kortare_pa_operationatgard_inom_ogonsjukvard", "Väntande högst 90 dagar på operation, ögonsjukvård", "hog", "procent", "vantetider"),
      m("vo-onh", "vantande_90_dagar_eller_kortare_pa_operationatgard_inom_oronnasahalssj", "Väntande högst 90 dagar på operation, öron, näsa och hals", "hog", "procent", "vantetider"),
      m("vo-hand", "vantande_90_dagar_eller_kortare_pa_operationatgard_inom_handkirurgisk_", "Väntande högst 90 dagar på operation, handkirurgi", "hog", "procent", "vantetider"),
      m("vo-hoft", "vantande_90_dagar_eller_kortare_pa_hoftprotesoperation", "Väntande högst 90 dagar på höftprotes", "hog", "procent", "vantetider"),
      m("vo-kna", "vantande_90_dagar_eller_kortare_pa_knaprotesoperation", "Väntande högst 90 dagar på knäprotes", "hog", "procent", "vantetider"),
      m("vo-starr", "vantande_90_dagar_eller_kortare_pa_grastarrsoperation", "Väntande högst 90 dagar på gråstarrsoperation", "hog", "procent", "vantetider"),
      m("vo-ljumskbrack", "vantande_90_dagar_eller_kortare_pa_ljumskbracksoperation", "Väntande högst 90 dagar på ljumskbråcksoperation", "hog", "procent", "vantetider")
    )),
    list(id = "tillg-psykiatri", matt = list(
      m("vb-psykiatri", "vantande_90_dagar_eller_kortare_pa_forsta_besok_inom_allmanpsykiatrisk", "Väntande högst 90 dagar på första besök, allmänpsykiatri", "hog", "procent", "vantetider"),
      m("gb-psykiatri", "genomforda_forsta_besok_inom_90_dagar_i_allmanpsykiatrisk_vard", "Genomförda första besök inom 90 dagar, allmänpsykiatri", "hog", "procent", "vantetider", skr = "U79049"),
      ms("bup-start", "bup-start-30", "Utredning eller behandling inom 30 dagar i barn- och ungdomspsykiatrin", skr = "U79119",
         titel = "Andel utredningar och behandlingar i barn- och ungdomspsykiatrin som startade inom 30 dagar"),
      ms("bup-besok", "bup-besok-30", "Första besök inom 30 dagar i barn- och ungdomspsykiatrin"),
      ms("bup-utredning", "bup-utredning-30", "Utredning inom 30 dagar i barn- och ungdomspsykiatrin"),
      ms("bup-behandling", "bup-behandling-30", "Behandling inom 30 dagar i barn- och ungdomspsykiatrin")
    )),
    list(id = "tillg-cancer", matt = list(
      m("prostata-besok", "vantetid_till_forsta_besok_vid_misstankt_prostatacancer", "Första besök i tid vid misstänkt prostatacancer", "hog", "procent", "npcr"),
      m("prostata-besked", "vantetid_till_prostatacancerbesked", "Besked i tid vid prostatacancer", "hog", "procent", "npcr"),
      m("brost-ledtid", "tid_fran_valgrundad_misstanke_om_brostcancer_till_primar_behandling", "Behandling i tid vid bröstcancer", "hog", "procent", "nkbc"),
      m("lung-ledtid", "ledtid_fran_remissankomst_till_lakemedelsbehandling_vid_lungcancer", "Läkemedelsbehandling i tid vid lungcancer", "hog", "procent", "nlcr"),
      m("tjocktarm-ledtid", "tid_fran_diagnos_till_behandlingsstart_vid_tjocktarmscancer", "Behandlingsstart i tid vid tjocktarmscancer", "hog", "procent", "scrcr"),
      m("andtarm-ledtid", "tid_fran_diagnos_till_behandlingsstart_vid_andtarmscancer", "Behandlingsstart i tid vid ändtarmscancer", "hog", "procent", "scrcr"),
      m("melanom-besked", "tid_fran_forsta_provtagningsdatum_till_diagnosbesked_vid_malignt_hudme", "Diagnosbesked i tid vid malignt hudmelanom", "hog", "procent", "swemr")
    )),
    list(id = "tillg-akut", matt = list(
      m("akut-lakare-19", "vantetid_till_lakare_pa_akutmottagning_19_ar_och_aldre", "Väntetid till läkare på akutmottagning, 19 år och äldre", "lag", "minuter", "par", sos = "akut-lakare-median", sos_samma = TRUE),
      m("akut-lakare-80", "vantetid_till_lakare_pa_akutmottagning_80_ar_och_aldre", "Väntetid till läkare på akutmottagning, 80 år och äldre", "lag", "minuter", "par", sos = "akut-lakare-median-80", sos_samma = TRUE),
      m("akut-vistelse-19", "total_vistelsetid_pa_akutmottagning_19_ar_och_aldre", "Total vistelsetid på akutmottagning, 19 år och äldre", "lag", "minuter", "par", sos = "akut-vistelse-median", sos_samma = TRUE),
      m("akut-vistelse-80", "total_vistelsetid_pa_akutmottagning_80_ar_och_aldre", "Total vistelsetid på akutmottagning, 80 år och äldre", "lag", "minuter", "par", sos = "akut-vistelse-median-80", sos_samma = TRUE),
      ms("akut-lakare-p90", "akut-lakare-p90", "Väntetid till läkare för dem som väntat längst på akutmottagning", "lag", "minuter",
         titel = "Väntetiden till läkare på akutmottagning som 90 procent av besöken håller sig inom, 19 år och äldre"),
      ms("akut-vistelse-p90", "akut-vistelse-p90", "Vistelsetid för dem som stannat längst på akutmottagning", "lag", "minuter",
         titel = "Den vistelsetid på akutmottagning som 90 procent av besöken håller sig inom, 19 år och äldre"),
      m("akut-besok-19", "besok_pa_akutmottagning_19_ar_och_aldre", "Besök på akutmottagning, 19 år och äldre", "neutral", "per1000", "par"),
      m("ambulans-responstid", "responstid_for_ambulans_vid_prio_1larm", "Responstid för ambulans vid prio 1-larm", "lag", "minuter1", "sosalarm"),
      m("ambulans-larm", "ambulanslarm_per_invanare_prio1larm", "Ambulanslarm med prio 1", "neutral", "per1000", "sosalarm")
    )),
    list(id = "tillg-ovriga", matt = list(
      m("somnapne-diagnos", "vantetid_till_diagnos_obstruktiv_somnapne", "Diagnos i tid vid sömnapné", "hog", "procent", "sesar"),
      m("synrehab", "tillganglighet_till_synrehabiliteringhabilitering_060_dagar", "Synrehabilitering inom 60 dagar", "hog", "procent", "skrs"),
      m("makula-besok", "remiss_till_forsta_besok_vid_makuladegeneration_avser_tid_inom_15_daga", "Första besök inom 15 dagar vid makuladegeneration", "hog", "procent", "makula",
        titel = "Andel patienter med makuladegeneration som fått ett första besök inom 15 dagar från remissen")
    ))
  ),

  "skr-saker-vard" = list(
    list(id = "saker-belastning", matt = list(
      m("overbel-somatik", "overbelaggningar_i_somatisk_slutenvard", "Överbeläggningar i somatisk slutenvård", "lag", "per100plats", "vardplatser", skr = "U70425"),
      m("utlok-somatik", "utlokaliserade_patienter_i_somatisk_slutenvard", "Utlokaliserade patienter i somatisk slutenvård", "lag", "per100plats", "vardplatser", skr = "U79134"),
      m("overbel-psykiatri", "overbelaggningar_i_psykiatrisk_slutenvard", "Överbeläggningar i psykiatrisk slutenvård", "lag", "per100plats", "vardplatser", skr = "U79149"),
      m("utlok-psykiatri", "utlokaliserade_patienter_i_psykiatrisk_slutenvard", "Utlokaliserade patienter i psykiatrisk slutenvård", "lag", "per100plats", "vardplatser")
    )),
    list(id = "saker-lakemedel", matt = list(
      m("lm-tio", "tio_eller_fler_lakemedel_samtidigt_hos_aldre", "Tio eller fler läkemedel samtidigt hos äldre", "lag", "procent", "lakemedelsregistret", skr = "N79175"),
      m("lm-undvik", "aldre_med_lakemedel_som_bor_undvikas", "Äldre med läkemedel som bör undvikas", "lag", "procent", "lakemedelsregistret", ars_regel = "medel"),
      m("lm-antipsykotika", "anvandning_av_antipsykotiska_lakemedel_hos_aldre", "Antipsykotiska läkemedel hos äldre", "lag", "procent", "lakemedelsregistret", ars_regel = "medel"),
      m("lm-nsaid", "anvandning_av_antiinflammatoriska_lakemedel_hos_aldre", "Antiinflammatoriska läkemedel hos äldre", "lag", "procent", "lakemedelsregistret", ars_regel = "medel")
    )),
    list(id = "saker-rutiner", matt = list(
      m("op-checklista", "anvandning_av_whos_checklista_for_saker_operation", "Användning av WHO:s checklista för säker operation", "hog", "procent", "spor", skr = "N79181"),
      m("op-akut-start", "spor_kvalitetsindikator_2_akuta_operationer_med_prioriterad_start_inom", "Akuta operationer som startar inom prioriterad tid", "hog", "procent", "spor"),
      m("op-utan-storning", "spor_kvalitetsindikator_4_elektiva_operationer_utforda_utan_storning", "Planerade operationer utan störning", "hog", "procent", "spor"),
      m("op-smarta", "spor_kvalitetsindikator_6_smarta_nrs_4_vid_ankomst_till_postop_inom_1_", "Låg smärta vid ankomst till uppvakningen", "hog", "procent", "spor"),
      m("op-illamaende", "spor_kvalitetsindikator_7_inget_illamaende_ocheller_krakning_pa_postop", "Inget illamående på uppvakningen", "hog", "procent", "spor")
    )),
    list(id = "saker-intensivvard", matt = list(
      m("iva-dodlighet", "riskjusterad_dodlighet_efter_vard_pa_iva", "Riskjusterad dödlighet efter intensivvård", "lag", "kvot", "sir"),
      m("iva-aterinlaggning", "oplanerad_aterinlaggning_pa_intensivvardsavdelning", "Oplanerad återinläggning på intensivvårdsavdelning", "lag", "procent", "sir"),
      m("iva-resursbrist", "overflyttning_till_annan_intensivvardsavdelning_pa_grund_av_resursbris", "Överflyttning till annan intensivvård på grund av resursbrist", "lag", "procent", "sir"),
      m("iva-beslut", "dokumenterat_beslut_om_livsuppehallande_behandling_och_behandlingsstra", "Dokumenterat beslut om livsuppehållande behandling", "hog", "procent", "sir")
    )),
    list(id = "saker-forlossning", matt = list(
      m("forl-bristning", "bristningar_vid_icke_instrumentell_forlossning", "Allvarliga bristningar vid förlossning utan instrument", "lag", "procent", "graviditetsregistret"),
      m("forl-bristning-instrument", "bristningar_vid_instrumentell_forlossning", "Allvarliga bristningar vid förlossning med instrument", "lag", "procent", "graviditetsregistret"),
      m("forl-blodning", "stor_blodning_vid_vaginal_forlossning", "Stor blödning vid vaginal förlossning", "lag", "procent", "graviditetsregistret"),
      m("forl-blodning-snitt", "stor_blodning_vid_kejsarsnitt", "Stor blödning vid kejsarsnitt", "lag", "procent", "graviditetsregistret"),
      m("forl-eftervard", "eftervardsbesok_pa_barnmorskemottagning", "Eftervårdsbesök på barnmorskemottagning", "hog", "procent", "graviditetsregistret")
    )),
    list(id = "saker-antibiotika", matt = list(
      m("ab-forekomst", "forekomst_av_antibiotikabehandling_i_oppen_vard", "Antibiotikabehandling i öppen vård", "lag", "per1000", "fohm_antibiotika", res_manad = "antibiotika"),
      m("ab-pcv", "penicillin_v_som_andel_av_all_antibiotika", "Penicillin V som andel av all antibiotika", "hog", "procent", "lakemedelsregistret"),
      m("ab-tonsillit", "pvq_infektion_inf17neg_andel_antibiotikabehandlad_tonsillit_med_neg_st", "Antibiotika vid halsfluss trots negativt snabbtest", "lag", "procent", "pvq", ars_regel = "december"),
      m("ab-cystit", "pvq_infektion_inf28_andel_forstahandsantibiotika_vid_akut_cystit_kvinn", "Förstahandsantibiotika vid urinvägsinfektion hos kvinnor", "hog", "procent", "pvq", ars_regel = "december")
    ))
  ),

  "skr-kunskapsbaserad" = list(
    list(id = "kunskap-stroke", matt = list(
      m("stroke-enhet", "strokeenhet_som_forsta_vardenhet_vid_stroke", "Strokeenhet som första vårdenhet vid stroke", "hog", "procent", "riksstroke", skr = "U70495"),
      m("stroke-reperfusion", "reperfusionbehandling_vid_akut_ischemisk_stroke", "Reperfusionsbehandling vid akut ischemisk stroke", "hog", "procent", "riksstroke"),
      m("stroke-svalj", "bedomning_av_svaljformaga_vid_akut_stroke", "Bedömning av sväljförmåga vid akut stroke", "hog", "procent", "riksstroke"),
      m("stroke-uppfoljning", "uppfoljning_tre_manader_efter_stroke", "Uppföljning tre månader efter stroke", "hog", "procent", "riksstroke"),
      m("stroke-behov", "tillgodosedda_behov_av_hjalp_och_stod_efter_stroke", "Tillgodosedda behov av hjälp och stöd efter stroke", "hog", "procent", "riksstroke"),
      m("stroke-rehab", "nojdhet_med_rehabilitering_3_manader_efter_stroke", "Nöjdhet med rehabilitering tre månader efter stroke", "hog", "procent", "riksstroke"),
      m("tia-enhet", "strokeenhet_som_forsta_vardenhet_vid_tia", "Strokeenhet som första vårdenhet vid TIA", "hog", "procent", "riksstroke")
    )),
    list(id = "kunskap-hjarta", matt = list(
      m("hjarta-index", "swedehearts_kvalitetsindex_for_hjartinfarktvard", "Kvalitetsindex för hjärtinfarktvård", "hog", "index10", "swedeheart"),
      m("hjarta-nstemi", "kranskarlsrontgen_inom_1_dag_vid_ickesthojningsinfarkt_nstemi", "Kranskärlsröntgen inom ett dygn vid mindre hjärtinfarkt", "hog", "procent", "swedeheart"),
      m("hjarta-ldl", "maluppfyllelse_for_ldlkolesterol_efter_hjartinfarkt", "Måluppfyllelse för LDL-kolesterol efter hjärtinfarkt", "hog", "procent", "swedeheart", skr = "U70486"),
      m("hjarta-blodtryck", "maluppfyllelse_for_blodtryck_efter_hjartinfarkt", "Måluppfyllelse för blodtryck efter hjärtinfarkt", "hog", "procent", "swedeheart"),
      m("hjarta-traning", "fysiskt_traningsprogram_1113_manader_efter_hjartinfarkt", "Fysiskt träningsprogram efter hjärtinfarkt", "hog", "procent", "swedeheart"),
      m("hjarta-uppfoljning", "deltagande_i_uppfoljning_efter_hjartinfarkt", "Deltagande i uppföljning efter hjärtinfarkt", "hog", "procent", "swedeheart"),
      m("hjartsvikt-kvadrupel", "kvadrupel_lakemedelsbehandling_vid_hjartsvikt_med_nedsatt_vansterkamma", "Fullständig läkemedelsbehandling vid hjärtsvikt", "hog", "procent", "rikssvikt")
    )),
    list(id = "kunskap-diabetes", matt = list(
      m("diab-hba1c", "blodsocker_hba1c_less_52_mmolmol_vid_diabetes_primarvard", "Blodsocker under HbA1c 52 vid diabetes, primärvård", "hog", "procent", "ndr"),
      m("diab-blodfett", "blodfettssankande_behandling_vid_diabetes_primarvard", "Blodfettssänkande behandling vid diabetes, primärvård", "hog", "procent", "ndr"),
      m("diab1-hba1c", "blodsocker_hba1c_less_52_mmolmol_vid_diabetes_typ_1_medicinklinik", "Blodsocker under HbA1c 52 vid diabetes typ 1", "hog", "procent", "ndr"),
      m("diab1-hogt", "blodsocker_hba1c_greater70_mmolmol_vid_diabetes_typ_1_medicinklinik", "Blodsocker över HbA1c 70 vid diabetes typ 1", "lag", "procent", "ndr"),
      m("diab-barn", "blodsocker_hba1c_less_48_mmolmol_hos_barn_och_unga_med_diabetes", "Blodsocker under HbA1c 48 hos barn och unga med diabetes", "hog", "procent", "ndr",
        titel = "Andel barn och unga med diabetes som har HbA1c under 48 mmol/mol")
    )),
    list(id = "kunskap-primarvard", matt = list(
      m("pv-fast-lakare", "pvq_kontinuitet_ko12_andel_patienter_med_en_fast_lakarkontakt", "Patienter med en fast läkarkontakt", "hog", "procent", "pvq", ars_regel = "december"),
      m("pv-kontinuitet", "pvq_kontinuitet_ko05l_kontinuitetsindex_for_alla_patienter_senaste_18_", "Läkarkontinuitet på vårdcentral", "hog", "index1", "pvq", ars_regel = "december"),
      m("pv-kontinuitet-ssk", "pvq_kontinuitet_ko05s_kontinuitetsindex_for_alla_patienter_senaste_18_", "Sjuksköterskekontinuitet på vårdcentral", "hog", "index1", "pvq", ars_regel = "december"),
      m("pv-levnadsvanor", "pvq_levnadsvanor_le01_andel_med_kronisk_sjukdom_dar_levnadsvana_uppmar", "Levnadsvanor uppmärksammade vid kronisk sjukdom", "hog", "procent", "pvq", ars_regel = "december"),
      m("pv-formaksflimmer", "pvq_formaksflimmer_fo02h_andel_patienter_med_formaksflimmer_som_har_be", "Blodförtunnande behandling vid förmaksflimmer", "hog", "procent", "pvq", ars_regel = "december"),
      m("pv-depression", "pvq_depression_dep09_andel_patienter_med_ny_depressionsepisod_som_fatt", "Psykologisk behandling vid ny depression", "hog", "procent", "pvq", ars_regel = "december"),
      m("pv-njurfunktion", "pvq_aldre_ald02_andel_patienter_75_ar_som_har_uppmatt_njurfunktion_av_", "Uppmätt njurfunktion hos patienter 75 år och äldre", "hog", "procent", "pvq", ars_regel = "december")
    )),
    list(id = "kunskap-lungor", matt = list(
      m("kol-spirometri", "spirometri_vid_kol", "Spirometri vid KOL", "hog", "procent", "lvr"),
      m("kol-cat", "bedomning_med_cat_kol", "Symtombedömning med CAT vid KOL", "hog", "procent", "lvr"),
      m("kol-rokning", "rokning_vid_kol", "Rökning vid KOL", "lag", "procent", "lvr"),
      m("astma-kontroll", "kontrollerad_astma_act_20", "Välkontrollerad astma", "hog", "procent", "lvr")
    )),
    list(id = "kunskap-cancer", matt = list(
      m("cancer-mdk-andtarm", "multidisciplinar_konferens_vid_andtarmscancer", "Multidisciplinär konferens vid ändtarmscancer", "hog", "procent", "scrcr"),
      m("cancer-mdk-melanom", "multidisciplinar_konferens_vid_malignt_hudmelanom", "Multidisciplinär konferens vid malignt hudmelanom", "hog", "procent", "swemr"),
      m("cancer-ssk-melanom", "kontaktsjukskoterska_vid_malignt_hudmelanom", "Kontaktsjuksköterska vid malignt hudmelanom", "hog", "procent", "swemr"),
      m("cancer-brostbevarande", "brostbevarande_operation_vid_sma_invasiva_tumorer", "Bröstbevarande operation vid små tumörer", "hog", "procent", "nkbc"),
      m("cancer-tjocktarm-komplikation", "inga_allvarliga_komplikationer_efter_operation_av_tjocktarmscancer", "Inga allvarliga komplikationer efter operation av tjocktarmscancer", "hog", "procent", "scrcr"),
      m("cancer-lung-kurativ", "kurativt_syftande_behandling_vid_lokaliserad_lungcancer", "Botande behandling vid lokaliserad lungcancer", "hog", "procent", "nlcr")
    )),
    list(id = "kunskap-rorelse", matt = list(
      m("hoftfraktur-24", "operation_av_hoftfraktur_inom_24_timmar_efter_rontgen", "Operation av höftfraktur inom 24 timmar", "hog", "procent", "frakturregistret"),
      m("handled-vecka", "operation_inom_en_vecka_vid_handledsfraktur", "Operation av handledsfraktur inom en vecka", "hog", "procent", "frakturregistret"),
      m("hoftprotes-nojd", "nojdhet_efter_hoftprotesoperation_for_hoftledsartros", "Nöjdhet efter höftprotesoperation", "hog", "procent", "ledprotesregistret"),
      m("knaprotes-nojd", "nojdhet_efter_knaprotesoperation_vid_knaartros", "Nöjdhet efter knäprotesoperation", "hog", "procent", "ledprotesregistret"),
      m("hoftprotes-omoperation", "omoperationer_efter_hoftprotesoperation_vid_fraktur", "Omoperation efter höftprotes vid fraktur", "lag", "procent", "ledprotesregistret"),
      m("ljumskbrack-omoperation", "ingen_omoperation_av_ljumskbrack", "Ingen omoperation av ljumskbråck", "hog", "procent", "brackregistret")
    )),
    list(id = "kunskap-demens", matt = list(
      m("demens-utredning", "fullstandig_basal_kognitiv_utredning_vid_nydiagnostiserad_demenssjukdom", "Fullständig basal utredning vid demenssjukdom", "hog", "procent", "svedem"),
      m("demens-tid", "tid_fran_remiss_till_forsta_diagnos_for_demenssjukdom", "Tid från remiss till demensdiagnos", "lag", "dagar0", "svedem"),
      m("demens-lakemedel", "demenslakemedel_vid_nydiagnostiserad_alzheimers_sjukdom", "Demensläkemedel vid Alzheimers sjukdom", "hog", "procent", "svedem"),
      m("demens-antipsykotika", "behandling_med_antipsykotiska_lakemedel_vid_demens", "Antipsykotiska läkemedel vid demens", "lag", "procent", "svedem")
    )),
    list(id = "kunskap-palliativ", matt = list(
      m("palliativ-brytpunkt", "brytpunktssamtal_om_overgang_till_palliativ_vard", "Brytpunktssamtal om övergång till palliativ vård", "hog", "procent", "palliativregistret"),
      m("palliativ-smarta", "smartskattning_under_sista_levnadsveckan", "Smärtskattning under sista levnadsveckan", "hog", "procent", "palliativregistret"),
      m("palliativ-munhalsa", "munhalsobedomning_under_sista_levnadsveckan", "Munhälsobedömning under sista levnadsveckan", "hog", "procent", "palliativregistret"),
      m("palliativ-vardplan", "individuell_vardplan_vid_palliativ_vard", "Individuell vårdplan vid palliativ vård", "hog", "procent", "palliativregistret"),
      m("palliativ-trycksar", "franvaro_av_trycksar_hos_avlidna", "Inga trycksår i livets slutskede", "hog", "procent", "palliativregistret")
    )),
    list(id = "kunskap-kroniska", matt = list(
      m("ra-aktivitet", "lag_sjukdomsaktivitet_vid_etablerad_reumatoid_artrit", "Låg sjukdomsaktivitet vid reumatoid artrit", "hog", "procent", "srq"),
      m("ra-diagnos", "tidig_diagnos_vid_reumatoid_artrit", "Tidig diagnos vid reumatoid artrit", "hog", "procent", "srq"),
      m("ms-lakarbesok", "arligt_lakarbesok_vid_ms", "Årligt läkarbesök vid MS", "hog", "procent", "neuroregister"),
      m("ms-behandling", "sjukdomsmodifierande_behandling_vid_skovvist_forlopande_ms", "Bromsande behandling vid skovvis MS", "hog", "procent", "neuroregister"),
      m("njur-blodtryck", "maluppfyllelse_for_blodtryck_vid_njursjukdom", "Måluppfyllelse för blodtryck vid njursjukdom", "hog", "procent", "njurregistret")
    ))
  ),

  "skr-sjukdomsforekomst" = list(
    # Fler upptäckta fall av bröst- och prostatacancer kan betyda fler undersökta, och
    # diabetesregistret växer när fler registreras. De tre har därför ingen målriktning.
    list(id = "sjukdom-forekomst", matt = list(
      m("fk-brostcancer", "forekomst_av_brostcancer_kvinnor", "Förekomst av bröstcancer hos kvinnor", "neutral", "per100k", "cancerregistret"),
      m("fk-prostatacancer", "forekomst_av_prostatacancer", "Förekomst av prostatacancer", "neutral", "per100k", "cancerregistret"),
      m("fk-diabetes2", "forekomst_av_diabetes_typ_2", "Förekomst av diabetes typ 2", "neutral", "per100k_0", "ndr"),
      m("fk-hoftfraktur", "forekomst_av_hoftfraktur", "Förekomst av höftfraktur", "lag", "per100k", "par")
    )),
    list(id = "sjukdom-primarvard", matt = list(
      m("pv-hypertoni", "pvq_hypertoni_ht01_forekomst_av_diagnos_hypertoni", "Högt blodtryck bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-diabetes2", "pvq_diabetes_di01_forekomst_av_diagnos_diabetes_typ_2", "Diabetes typ 2 bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-depression-fk", "pvq_depression_dep01_forekomst_av_diagnos_depression_pa_vardcentral", "Depression bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-angest", "pvq_angest_an01_forekomst_av_diagnos_angest", "Ångest bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-utmattning", "pvq_stressrelaterad_ohalsa_st02_forekomst_av_diagnos_utmattningssyndro", "Utmattningssyndrom bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-demens", "pvq_demens_dem01_forekomst_av_diagnos_demens_pa_vardcentral", "Demens bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-hjartsvikt", "pvq_hjartsvikt_hj01_forekomst_av_diagnos_hjartsvikt", "Hjärtsvikt bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-kol", "pvq_kol_kol01_forekomst_av_diagnos_kronisk_obstruktiv_lungsjukdom_kol_", "KOL bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-astma", "pvq_astma_as02_forekomst_av_diagnos_astma", "Astma bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december"),
      m("pv-osteoporos", "pvq_osteoporos_os01_forekomst_av_diagnos_osteoporos", "Benskörhet bland vårdcentralernas patienter", "neutral", "procent", "pvq", ars_regel = "december")
    )),
    list(id = "sjukdom-overlevnad", matt = list(
      m("livslangd-kvinnor", "aterstaende_medellivslangd_kvinnor", "Medellivslängd, kvinnor", "hog", "ar", "scb_befolkning"),
      m("livslangd-man", "aterstaende_medellivslangd_man", "Medellivslängd, män", "hog", "ar", "scb_befolkning"),
      m("dod-hjarta", "atgardbar_dodlighet_i_ischemisk_hjartsjukdom", "Åtgärdbar dödlighet i ischemisk hjärtsjukdom", "lag", "per100k", "dor"),
      m("dod-kol", "atgardbar_dodlighet_i_kol", "Åtgärdbar dödlighet i KOL", "lag", "per100k", "dor")
    )),
    list(id = "sjukdom-cancer", matt = list(
      m("dod-cancer", "dodlighet_vid_cancersjukdom", "Dödlighet i cancer", "lag", "per100k", "dor"),
      m("dod-lungcancer", "dodlighet_vid_lungcancer", "Dödlighet i lungcancer", "lag", "per100k", "dor"),
      m("dod-brostcancer", "dodlighet_vid_brostcancer", "Dödlighet i bröstcancer", "lag", "per100k", "dor"),
      m("dod-prostatacancer", "dodlighet_vid_prostatacancer", "Dödlighet i prostatacancer", "lag", "per100k", "dor"),
      m("dod-tjocktarmscancer", "dodlighet_vid_tjocktarmscancer", "Dödlighet i tjocktarmscancer", "lag", "per100k", "dor")
    )),
    list(id = "sjukdom-utfall", matt = list(
      m("aterinskrivning", "oplanerad_aterinskrivning_inom_30_dagar", "Oplanerad återinskrivning inom 30 dagar", "lag", "procent", "vtdb", skr = "U79092"),
      m("paverkbar-65", "vardtillfallen_med_paverkbar_slutenvard_65_ar_och_aldre", "Påverkbar slutenvård, 65 år och äldre", "lag", "per100k_0", "vtdb"),
      m("aterfraktur", "aterfraktur_inom_3_ar_efter_fragilitetsfraktur", "Ny fraktur inom tre år efter benskörhetsfraktur", "lag", "per100k_0", "par")
    )),
    list(id = "sjukdom-graviditet", matt = list(
      m("grav-bmi", "bmi_vid_inskrivning_till_modrahalsovarden", "BMI vid inskrivning till mödrahälsovården", "lag", "bmi", "mfr"),
      m("grav-dodfodda", "dodfodda_barn", "Dödfödda barn", "lag", "per1000fod", "mfr"),
      m("grav-neonatal", "neonatalvard_efter_forlossning", "Neonatalvård efter förlossning", "lag", "procent", "snq")
    ))
  ),

  # Ett eget kapitel, utan indikatorer ur SKR-rapporten
  "befolkningens-halsa" = list(
    list(id = "halsa-levnadsvanor", matt = list(
      mr("bra-halsa", "fohm_enkat"),
      mr("psykiskt-valbefinnande", "fohm_enkat"),
      mr("psykisk-pafrestning", "fohm_enkat"),
      mr("obesitas", "fohm_enkat"),
      mr("rokning-dagligen", "fohm_enkat")
    )),
    list(id = "halsa-sjukfall", matt = list(
      mr("ohalsotal", "forsakringskassan"),
      mr("pagaende-sjukfall", "forsakringskassan")
    )),
    list(id = "halsa-prevention", matt = list(
      mr("mpr-2ar", "fohm_vaccin"),
      mr("mpr-9ar", "fohm_vaccin"),
      mr("influensavaccination-65", "fohm_vaccin"),
      mr("cellprov-tackning", "nkcx"),
      mr("cellprov-deltagande", "nkcx")
    )),
    list(id = "halsa-alder", matt = list(
      mr("andel-65", "scb_befolkning"),
      mr("andel-80", "scb_befolkning"),
      mr("okning-80-5ar", "scb_befolkning"),
      mr("okning-80-10ar", "scb_befolkning")
    )),
    list(id = "halsa-tander", matt = list(
      m("tand-6", "kariesfrihet_hos_6aringar", "Kariesfria 6-åringar", "hog", "procent", "skapa"),
      m("tand-19", "kariesfrihet_approximalt_hos_19aringar", "19-åringar utan karies mellan tänderna", "hog", "procent", "skapa"),
      m("tand-undersokning", "tandundersokning_de_senaste_tva_aren", "Tandundersökning de senaste två åren", "hog", "procent", "tandhalsoregistret"),
      m("tand-aldre", "egna_tander_hos_aldre", "Egna tänder hos äldre", "hog", "tander", "tandhalsoregistret")
    ))
  ),

  "skr-kostnader" = list(
    list(id = "kostnad-niva", matt = list(
      mr("nettokostnad", "rakenskaper"),
      mr("nettokostnad-primarvard", "rakenskaper"),
      mr("nettokostnad-somatik", "rakenskaper"),
      mr("nettokostnad-psykiatri", "rakenskaper"),
      mr("nettokostnad-lakemedel", "rakenskaper"),
      mr("nettokostnad-ambulans", "rakenskaper")
    )),
    list(id = "kostnad-kopt", matt = list(
      mr("kopt-vard", "rakenskaper", not = KOPT_VARD_NOT),
      mr("kopt-vard-primarvard", "rakenskaper"),
      mr("kopt-vard-somatik", "rakenskaper", not = KOPT_VARD_NOT),
      mr("kopt-vard-psykiatri", "rakenskaper"),
      mr("vardcentraler-privata", "skr_verksamhet"),
      mr("lakarbesok-primarvard-privat", "skr_verksamhet", namn = "Läkarbesök i primärvården hos privata vårdgivare")
    )),
    # En kort vårdtid kan betyda god effektivitet eller för tidig utskrivning, så
    # vårdtiderna har ingen målriktning
    list(id = "kostnad-utskrivningsklara", matt = list(
      mr("medelvardtid", "par"),
      m("vardtid-stroke", "medelvardtid_stroke", "Medelvårdtid vid stroke", "neutral", "dagar", "kpp"),
      m("vardtid-hjartsvikt", "medelvardtid_hjartsvikt_och_chock", "Medelvårdtid vid hjärtsvikt", "neutral", "dagar", "kpp"),
      m("vardtid-kol", "medelvardtid_kol", "Medelvårdtid vid KOL", "neutral", "dagar", "kpp"),
      m("vardtid-hoftprotes", "medelvardtid_primara_ledproteser_i_hoft", "Medelvårdtid vid höftprotes", "neutral", "dagar", "kpp"),
      m("utskr-65", "utskrivningsklara_patienter_pa_sjukhus", "Utskrivningsklara patienter på sjukhus, 65 år och äldre", "lag", "vard1000", "utskrivningsklara", skr = "U79135"),
      m("utskr-platser", "vardplatser_belagda_av_utskrivningsklara_patienter", "Vårdplatser belagda av utskrivningsklara patienter", "lag", "procent", "utskrivningsklara", skr = "N79176"),
      m("utskr-dagar", "dagar_i_snitt_som_utskrivningsklar", "Dagar i snitt som utskrivningsklar", "lag", "dagar", "utskrivningsklara"),
      m("utskr-forsta", "patienter_som_skrivs_ut_forsta_dagen_som_utskrivningsklar", "Patienter som skrivs ut första dagen som utskrivningsklara", "hog", "procent", "utskrivningsklara")
    ))
  ),

  # Ett eget kapitel, utan indikatorer ur SKR-rapporten
  "personal-och-vardplatser" = list(
    list(id = "resurs-personal", matt = list(
      mr("arsarbetare-lakare", "skr_personal", namn = "Läkare anställda av regionen"),
      mr("arsarbetare-specialistlakare", "skr_personal", namn = "Specialistläkare anställda av regionen"),
      mr("arsarbetare-sjukskoterskor", "skr_personal", namn = "Sjuksköterskor anställda av regionen"),
      mr("arsarbetare-underskoterskor", "skr_personal", namn = "Undersköterskor och skötare anställda av regionen")
    )),
    list(id = "resurs-arbetsmiljo", matt = list(
      mr("sjukfranvaro", "skr_personal", namn = "Sjukfrånvaro bland regionens anställda"),
      mr("sjukfranvaro-lang", "skr_personal", namn = "Lång sjukfrånvaro bland regionens anställda"),
      mr("personal-avgangna", "skr_personal"),
      mr("hyrpersonal", "skr_hyr", namn = "Kostnad för hyrpersonal")
    )),
    list(id = "resurs-vardplatser", matt = list(
      mr("vardplatser-somatik", "skr_verksamhet"),
      mr("vardplatser-psykiatri", "skr_verksamhet"),
      mr("vardplatser-riktvarde", "sos_riktvarden"),
      mr("belaggning", "par"),
      m("varddagar-somatik", "varddagar_somatisk_vard_per_100_000_invanare", "Vårddagar i somatisk vård", "neutral", "per100k_0", "par"),
      m("varddagar-psykiatri", "varddagar_psykiatrisk_vard_per_100_000_invanare", "Vårddagar i psykiatrisk vård", "neutral", "per100k_0", "par")
    )),
    list(id = "resurs-besok", matt = list(
      mr("lakarbesok", "skr_verksamhet"),
      mr("lakarbesok-primarvard", "skr_verksamhet"),
      mr("ovriga-besok", "skr_verksamhet"),
      mr("videokontakter", "skr_verksamhet"),
      mr("vardcentraler", "skr_verksamhet")
    )),
    list(id = "resurs-operationer", matt = list(
      m("dagkirurgi", "operationer_i_dagkirurgi", "Operationer i dagkirurgi", "neutral", "procent", "par"),
      m("opfrek-hoft", "operationsfrekvens_for_hoftprotes", "Höftprotesoperationer", "neutral", "per100k", "par"),
      m("opfrek-kna", "operationsfrekvens_for_knaprotes", "Knäprotesoperationer", "neutral", "per100k", "par"),
      m("opfrek-starr", "operationsfrekvens_kataraktoperation", "Gråstarrsoperationer", "neutral", "per1000", "kataraktregistret"),
      m("opfrek-galla", "operationsfrekvens_for_borttagande_av_gallblasa", "Borttagande av gallblåsa", "neutral", "per100k", "par"),
      m("opfrek-ljumskbrack", "operationsfrekvens_for_ljumskbrack", "Ljumskbråcksoperationer", "neutral", "per100k", "par"),
      m("opfrek-ballong", "operationsfrekvens_for_ballongvidgning_vid_kranskarlsfortrangning", "Ballongvidgning av kranskärl", "neutral", "per100k", "par")
    ))
  )
)

# Två enheter till, som bara används av ett mått var.
OPPEN_ENHETER$timmar <- list(enhet = "antal", format = list(enhet = "antal", decimaler = 1, etikett = "timmar"), text = "timmar", suffix = " timmar")
OPPEN_ENHETER$vard1000 <- list(enhet = "antal", format = list(enhet = "antal", decimaler = 1, etikett = ""), text = "antal vårddygn per 1 000 invånare", suffix = " vårddygn per 1 000 invånare")

#' Alla mått som en platt lista, med kapitel och avsnitt påsatta.
oppna_matt <- function() {
  ut <- list()
  for (kap in names(OPPEN_KAPITEL)) for (avs in OPPEN_KAPITEL[[kap]]) for (x in avs$matt) {
    ut[[length(ut) + 1]] <- c(x, list(kapitel = kap, avsnitt = avs$id))
  }
  ut
}
