# ==============================================================================
# 01_import_exploration.R
# ETAPE 1 : IMPORT      -> charger les donnees brutes
# ETAPE 2 : EXPLORATION -> comprendre les donnees avant d'agir
#
# Contexte : donnees de consultations collectees dans plusieurs centres de
# sante au Cameroun. Le fichier est volontairement "sale" (valeurs manquantes,
# doublons, fautes de frappe, categories incoherentes, dates incoherentes,
# valeurs aberrantes). Cette etape ne corrige RIEN : on observe seulement.
# ==============================================================================

source("scripts/00_setup.R")

# ------------------------------------------------------------------------------
# 1. IMPORT
# ------------------------------------------------------------------------------

chemin_brut <- "data/raw/sante_cameroun_raw.csv"

donnees_brutes <- read_csv(
  chemin_brut,
  col_types = cols(.default = col_character()),  # tout en texte au depart :
  na = c("", "NA", "N/A")                          # on ne veut aucune conversion
)                                                   # implicite tant que le nettoyage
                                                     # n'a pas eu lieu.

# ------------------------------------------------------------------------------
# 2. EXPLORATION
# ------------------------------------------------------------------------------

cat("\n================= DIMENSIONS =================\n")
dim(donnees_brutes)
cat(sprintf("Lignes : %s | Colonnes : %s\n", nrow(donnees_brutes), ncol(donnees_brutes)))

cat("\n================= STRUCTURE =================\n")
glimpse(donnees_brutes)

cat("\n================= APERCU =================\n")
print(head(donnees_brutes, 10))

cat("\n================= VALEURS MANQUANTES PAR COLONNE =================\n")
donnees_brutes %>%
  summarise(across(everything(), ~ sum(is.na(.) | . == ""))) %>%
  pivot_longer(everything(), names_to = "colonne", values_to = "nb_manquants") %>%
  mutate(pct_manquants = round(100 * nb_manquants / nrow(donnees_brutes), 1)) %>%
  arrange(desc(nb_manquants)) %>%
  print(n = Inf)

cat("\n================= LIGNES DUPLIQUEES (strictes) =================\n")
cat(sprintf("Doublons exacts : %s\n", sum(duplicated(donnees_brutes))))
cat(sprintf("patient_id dupliques : %s\n", sum(duplicated(donnees_brutes$patient_id))))

cat("\n================= CATEGORIES INCOHERENTES : gender =================\n")
print(sort(table(donnees_brutes$gender, useNA = "ifany"), decreasing = TRUE))

cat("\n================= CATEGORIES INCOHERENTES : region =================\n")
print(sort(table(donnees_brutes$region, useNA = "ifany"), decreasing = TRUE))

cat("\n================= FORMATS DE DATES DIFFERENTS =================\n")
# Deux formats coexistent : AAAA-MM-JJ et JJ/MM/AAAA
donnees_brutes %>%
  mutate(format_detecte = case_when(
    str_detect(consultation_date, "^\\d{4}-\\d{2}-\\d{2}$") ~ "AAAA-MM-JJ",
    str_detect(consultation_date, "^\\d{2}/\\d{2}/\\d{4}$") ~ "JJ/MM/AAAA",
    TRUE ~ "Autre / illisible"
  )) %>%
  count(format_detecte) %>%
  print()

cat("\n================= VALEURS ABERRANTES : age =================\n")
ages <- as.numeric(donnees_brutes$patient_age)
cat(sprintf("Min : %s | Max : %s\n", min(ages, na.rm = TRUE), max(ages, na.rm = TRUE)))
cat("Ages negatifs ou > 110 ans (impossibles) :\n")
print(sort(unique(ages[ages < 0 | ages > 110])))

cat("\n================= VALEURS ABERRANTES : treatment_cost =================\n")
couts <- as.numeric(donnees_brutes$treatment_cost)
cat(sprintf("Min : %s | Max : %s | Mediane : %s\n",
            min(couts, na.rm = TRUE), max(couts, na.rm = TRUE), median(couts, na.rm = TRUE)))
cat(sprintf("Couts negatifs : %s | Couts extremes (> 1000) : %s\n",
            sum(couts < 0, na.rm = TRUE), sum(couts > 1000, na.rm = TRUE)))

cat("\n================= SYNTHESE DES PROBLEMES IDENTIFIES =================\n")
cat("
1. Doublons              : lignes strictement dupliquees + patient_id dupliques
2. Valeurs manquantes    : region, gender, diagnosis, treatment_cost, insurance_status
3. Categories incoherentes :
     - gender : Male/male/M/Masculin ; Female/female/F/Feminin
     - region : variantes majuscules, abreviations (SW, Ctr), fautes (litoral, sud ouest)
4. Dates incoherentes    : melange AAAA-MM-JJ et JJ/MM/AAAA
5. Valeurs aberrantes    : ages negatifs ou > 110 ans ; couts negatifs ou extremes
\n")

message("Exploration terminee. Passer a 02_nettoyage.R")
