# ==============================================================================
# 02_nettoyage.R
# ETAPE 3 : DATA CLEANING
# Objectif : NA, doublons, fautes, types, incoherences -> dataset fiable
#
# Chaque probleme identifie en exploration (01_import_exploration.R) est traite
# ici de maniere explicite et documentee. Rien n'est "invente" : les valeurs
# invalides deviennent NA plutot que d'etre imputees arbitrairement, sauf quand
# une information fiable permet une correction certaine (ex : region <- district).
# ==============================================================================

source("scripts/00_setup.R")

donnees_brutes <- read_csv(
  "data/raw/sante_cameroun_raw.csv",
  col_types = cols(.default = col_character()),
  na = c("", "NA", "N/A")
)

n_avant <- nrow(donnees_brutes)

# ------------------------------------------------------------------------------
# 1. Table de correspondance district -> region (officielle, 10 regions du Cameroun)
#    Le district n'a AUCUNE valeur manquante et determine la region de facon
#    unique -> on l'utilise pour a la fois CORRIGER les fautes de frappe/casse
#    et COMBLER les regions manquantes, plutot que de perdre 518 lignes.
# ------------------------------------------------------------------------------

table_district_region <- tribble(
  ~district,      ~region,
  "Bafoussam",    "Ouest",
  "Bamenda",      "Nord-Ouest",
  "Batouri",      "Est",
  "Bertoua",      "Est",
  "Buea",         "Sud-Ouest",
  "Douala I",     "Littoral",
  "Douala II",    "Littoral",
  "Dschang",      "Ouest",
  "Ebolowa",      "Sud",
  "Garoua",       "Nord",
  "Guider",       "Nord",
  "Kousseri",     "Extrême-Nord",
  "Kribi",        "Sud",
  "Kumba",        "Sud-Ouest",
  "Kumbo",        "Nord-Ouest",
  "Limbe",        "Sud-Ouest",
  "Maroua",       "Extrême-Nord",
  "Mbalmayo",     "Centre",
  "Mbouda",       "Ouest",
  "Meiganga",     "Adamaoua",
  "Mokolo",       "Extrême-Nord",
  "Ngaoundéré",   "Adamaoua",
  "Nkongsamba",   "Littoral",
  "Pitoa",        "Nord",
  "Sangmélima",   "Sud",
  "Tibati",       "Adamaoua",
  "Wum",          "Nord-Ouest",
  "Yaoundé I",    "Centre",
  "Yaoundé II",   "Centre",
  "Yokadouma",    "Est"
)

# ------------------------------------------------------------------------------
# 2. Nettoyage colonne par colonne
# ------------------------------------------------------------------------------

donnees_propres <- donnees_brutes %>%
  mutate(across(where(is.character), str_trim)) %>%

  # --- Dates : deux formats coexistent (AAAA-MM-JJ et JJ/MM/AAAA).
  #     case_when() evalue les DEUX parseurs sur TOUTES les lignes (comportement
  #     vectorise normal de dplyr), ce qui declenche des warnings "failed to
  #     parse" sans consequence : seule la branche dont la condition est vraie
  #     est realmente retenue par ligne. On neutralise ces warnings attendus
  #     avec suppressWarnings() plutot que de laisser un faux signal d'alerte. ---
  mutate(
    consultation_date = suppressWarnings(case_when(
      str_detect(consultation_date, "^\\d{4}-\\d{2}-\\d{2}$") ~ ymd(consultation_date),
      str_detect(consultation_date, "^\\d{2}/\\d{2}/\\d{4}$") ~ dmy(consultation_date),
      TRUE ~ as.Date(NA)
    ))
  ) %>%

  # --- Region : corrigee et completee a partir du district (source fiable) ---
  select(-region) %>%
  left_join(table_district_region, by = "district") %>%
  relocate(region, .after = district) %>%

  # --- Genre : variantes -> Homme / Femme / Non renseigne ---
  mutate(
    gender_norm = str_to_lower(gender),
    gender = case_when(
      gender_norm %in% c("male", "m", "masculin")   ~ "Homme",
      gender_norm %in% c("female", "f", "feminin")  ~ "Femme",
      TRUE                                          ~ "Non renseigné"
    )
  ) %>%
  select(-gender_norm) %>%

  # --- Age : valeurs impossibles (negatives ou > 110 ans) -> NA ---
  mutate(
    patient_age = as.numeric(patient_age),
    patient_age = if_else(patient_age < 0 | patient_age > 110, NA_real_, patient_age)
  ) %>%

  # --- Diagnostic : valeur manquante = information non renseignee (pas droppee) ---
  mutate(diagnosis = if_else(is.na(diagnosis) | diagnosis == "", "Non renseigné", diagnosis)) %>%

  # --- Cout du traitement : negatifs impossibles + valeurs sentinelles (9999, 50000)
  #     nettement hors de la distribution reelle (0 - 45 FCAF x1000 environ) -> NA ---
  mutate(
    treatment_cost = as.numeric(treatment_cost),
    treatment_cost = if_else(treatment_cost < 0 | treatment_cost > 200, NA_real_, treatment_cost)
  ) %>%

  # --- Disponibilite medicament : normalisation de casse ---
  mutate(medication_available = str_to_title(medication_available)) %>%

  # --- Type de consultation : normalisation de casse ---
  mutate(consultation_type = str_to_title(consultation_type)) %>%

  # --- Statut d'assurance : normalisation + manquants explicites ---
  mutate(
    insurance_status = str_to_title(insurance_status),
    insurance_status = if_else(is.na(insurance_status) | insurance_status == "", "Non renseigné", insurance_status)
  )

# ------------------------------------------------------------------------------
# 3. Doublons
#    - doublons stricts (toutes colonnes identiques)
#    - doublons "logiques" : meme patient, meme date, meme centre, apparus une
#      seconde fois uniquement a cause d'une variante de casse (ex: Male/male)
#      desormais corrigee ci-dessus -> on ne garde que la 1re occurrence.
# ------------------------------------------------------------------------------

n_doublons_stricts <- sum(duplicated(donnees_propres))

donnees_propres <- donnees_propres %>%
  distinct() %>%
  distinct(patient_id, consultation_date, facility_name, .keep_all = TRUE)

# ------------------------------------------------------------------------------
# 4. Lignes sans region identifiable (district hors table de correspondance)
#    -> tres rare / signal de corruption plus profonde, on les ecarte du jeu
#    d'analyse tout en le documentant.
# ------------------------------------------------------------------------------

n_region_inconnue <- sum(is.na(donnees_propres$region))
donnees_propres <- donnees_propres %>% filter(!is.na(region))

# ------------------------------------------------------------------------------
# 5. Typage final
# ------------------------------------------------------------------------------

donnees_propres <- donnees_propres %>%
  mutate(
    region              = factor(region),
    gender              = factor(gender, levels = c("Homme", "Femme", "Non renseigné")),
    consultation_type   = factor(consultation_type),
    medication_available = factor(medication_available, levels = c("Available", "Stockout")),
    insurance_status    = factor(insurance_status, levels = c("Insured", "Uninsured", "Non renseigné"))
  ) %>%
  arrange(consultation_date)

n_apres <- nrow(donnees_propres)

# ------------------------------------------------------------------------------
# 6. Rapport de nettoyage
# ------------------------------------------------------------------------------

cat("\n================= RAPPORT DE NETTOYAGE =================\n")
cat(sprintf("Lignes avant nettoyage         : %d\n", n_avant))
cat(sprintf("Doublons stricts supprimes      : %d\n", n_doublons_stricts))
cat(sprintf("Doublons logiques (id+date+centre) supprimes : %d\n",
            n_avant - n_doublons_stricts - (nrow(donnees_propres) + n_region_inconnue)))
cat(sprintf("Lignes a region non identifiable supprimees : %d\n", n_region_inconnue))
cat(sprintf("Lignes apres nettoyage          : %d\n", n_apres))
cat(sprintf("Age  -> valeurs invalidees (NA) : %d\n", sum(is.na(donnees_propres$patient_age))))
cat(sprintf("Cout -> valeurs invalidees (NA) : %d\n", sum(is.na(donnees_propres$treatment_cost))))
cat("==========================================================\n")

# ------------------------------------------------------------------------------
# 7. Export
# ------------------------------------------------------------------------------

write_csv(donnees_propres, "data/clean/sante_cameroun_clean.csv")

rapport_txt <- glue::glue(
  "# Rapport de nettoyage - Sante Cameroun\n\n",
  "- Lignes avant nettoyage : {n_avant}\n",
  "- Doublons stricts supprimes : {n_doublons_stricts}\n",
  "- Lignes a region non identifiable supprimees : {n_region_inconnue}\n",
  "- Lignes apres nettoyage : {n_apres}\n",
  "- Taux de conservation : {round(100*n_apres/n_avant,1)}%\n\n",
  "## Corrections appliquees\n",
  "- Region reconstruite/corrigee a partir du district (mapping officiel 10 regions)\n",
  "- Genre standardise (Male/male/M/Masculin -> Homme ; Female/female/F/Feminin -> Femme)\n",
  "- Dates unifiees (AAAA-MM-JJ et JJ/MM/AAAA -> objet Date)\n",
  "- Ages hors intervalle [0, 110] invalidee (NA)\n",
  "- Couts negatifs ou > 200 (valeurs sentinelles 9999 / 50000 / -100) invalidee (NA)\n",
  "- Diagnostic manquant recode en categorie explicite 'Non renseigné'\n",
  "- Statut d'assurance manquant recode en categorie explicite 'Non renseigné'\n",
  "- Doublons stricts et doublons logiques (meme patient/date/centre) supprimes\n"
)
writeLines(rapport_txt, "data/clean/rapport_nettoyage.md")

message("Nettoyage termine -> data/clean/sante_cameroun_clean.csv")
