# ==============================================================================
# 03_transformation.R
# ETAPE 4 : TRANSFORMATION
# Objectif : creer de nouvelles variables utiles pour repondre aux questions
# metier (etape 5) et alimenter le dashboard (etape 8).
# ==============================================================================

source("scripts/00_setup.R")

donnees <- read_csv(
  "data/clean/sante_cameroun_clean.csv",
  col_types = cols(
    consultation_date = col_date(format = "%Y-%m-%d"),
    patient_age = col_double(),
    treatment_cost = col_double(),
    .default = col_character()
  )
) %>%
  mutate(
    region = factor(region),
    gender = factor(gender, levels = c("Homme", "Femme", "Non renseigné")),
    consultation_type = factor(consultation_type),
    medication_available = factor(medication_available, levels = c("Available", "Stockout")),
    insurance_status = factor(insurance_status, levels = c("Insured", "Uninsured", "Non renseigné"))
  )

noms_mois_fr <- c("Janvier", "Février", "Mars", "Avril", "Mai", "Juin",
                   "Juillet", "Août", "Septembre", "Octobre", "Novembre", "Décembre")
noms_jours_fr <- c("Dimanche", "Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi")

donnees_transformees <- donnees %>%
  mutate(
    # --- Temporel (noms francais codes en dur : evite les problemes de locale
    # systeme, notamment sous Windows, avec month()/wday(..., locale=)) ---
    annee          = year(consultation_date),
    mois_num       = month(consultation_date),
    mois           = factor(noms_mois_fr[mois_num], levels = noms_mois_fr),
    trimestre      = quarter(consultation_date),
    jour_semaine   = factor(noms_jours_fr[wday(consultation_date)], levels = noms_jours_fr),
    saison         = if_else(mois_num %in% 3:10, "Saison des pluies", "Saison sèche"),

    # --- Demographique ---
    tranche_age = case_when(
      is.na(patient_age)         ~ "Non renseigné",
      patient_age < 5             ~ "0-4 ans",
      patient_age < 15            ~ "5-14 ans",
      patient_age < 25            ~ "15-24 ans",
      patient_age < 45            ~ "25-44 ans",
      patient_age < 65            ~ "45-64 ans",
      TRUE                         ~ "65 ans et +"
    ),
    tranche_age = factor(tranche_age, levels = c(
      "0-4 ans", "5-14 ans", "15-24 ans", "25-44 ans", "45-64 ans", "65 ans et +", "Non renseigné"
    )),

    # --- Indicateurs metier (booleens, pratiques pour agregations) ---
    est_rupture_stock = medication_available == "Stockout",
    est_assure         = insurance_status == "Insured",
    est_urgence        = consultation_type == "Emergency",

    # --- Cout ---
    categorie_cout = case_when(
      is.na(treatment_cost)        ~ "Non renseigné",
      treatment_cost < 10           ~ "Faible (< 10)",
      treatment_cost < 20           ~ "Modere (10-20)",
      treatment_cost < 30           ~ "Eleve (20-30)",
      TRUE                           ~ "Tres eleve (>= 30)"
    ),
    categorie_cout = factor(categorie_cout, levels = c(
      "Faible (< 10)", "Modere (10-20)", "Eleve (20-30)", "Tres eleve (>= 30)", "Non renseigné"
    ))
  ) %>%
  relocate(annee, mois, mois_num, trimestre, jour_semaine, saison, .after = consultation_date) %>%
  relocate(tranche_age, .after = patient_age) %>%
  relocate(categorie_cout, .after = treatment_cost)

# ------------------------------------------------------------------------------
# Controle rapide
# ------------------------------------------------------------------------------

cat("\n================= APERCU DES VARIABLES CREEES =================\n")
glimpse(donnees_transformees %>%
          select(annee, mois, saison, tranche_age, est_rupture_stock, est_assure, categorie_cout))

cat("\n================= REPARTITION tranche_age =================\n")
print(table(donnees_transformees$tranche_age))

cat("\n================= REPARTITION saison =================\n")
print(table(donnees_transformees$saison))

# ------------------------------------------------------------------------------
# Export : jeu de donnees pret pour l'analyse (utilise par 04, 05, 06, dashboard)
# ------------------------------------------------------------------------------

write_csv(donnees_transformees, "data/clean/sante_cameroun_analyse.csv")
saveRDS(donnees_transformees, "data/clean/sante_cameroun_analyse.rds")

message("Transformation terminee -> data/clean/sante_cameroun_analyse.csv (+ .rds)")
