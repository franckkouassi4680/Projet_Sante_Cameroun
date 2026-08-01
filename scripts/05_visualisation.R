# ==============================================================================
# 05_visualisation.R
# ETAPE 6 : VISUALISATION
# Objectif : rendre les resultats de l'analyse business lisibles visuellement.
# Charte graphique "sante" coherente (reprise dans le dashboard Shiny) :
#   bleu petrole / sarcelle = identite principale, corail = alerte, gris doux = neutre.
# ==============================================================================

source("scripts/00_setup.R")

donnees <- readRDS("data/clean/sante_cameroun_analyse.rds")
dir.create("figures", showWarnings = FALSE)

# ------------------------------------------------------------------------------
# Palette et theme communs (coherents avec le dashboard)
# ------------------------------------------------------------------------------

couleur_primaire   <- "#0F766E"  # sarcelle profond
couleur_secondaire <- "#2563EB"  # bleu clinique
couleur_alerte     <- "#DC2626"  # rouge alerte (stock, urgence)
couleur_neutre     <- "#64748B"  # gris ardoise
palette_categorielle <- c("#0F766E", "#2563EB", "#0EA5E9", "#7C3AED", "#DC2626",
                           "#D97706", "#059669", "#64748B", "#DB2777")

theme_sante <- function() {
  theme_minimal(base_family = "sans", base_size = 12) +
    theme(
      plot.title       = element_text(face = "bold", size = 15, color = "#0F172A", margin = margin(b = 4)),
      plot.subtitle    = element_text(size = 11, color = "#475569", margin = margin(b = 10)),
      plot.caption     = element_text(size = 8.5, color = "#94A3B8", hjust = 0),
      axis.title       = element_text(color = "#334155", size = 10.5),
      axis.text        = element_text(color = "#475569"),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "#E2E8F0", linewidth = 0.4),
      legend.title     = element_text(color = "#334155", size = 10.5),
      legend.position  = "top",
      strip.text       = element_text(face = "bold", color = "#0F172A")
    )
}

enregistrer <- function(plot, nom, largeur = 8, hauteur = 5) {
  ggsave(file.path("figures", nom), plot, width = largeur, height = hauteur, dpi = 200, bg = "white")
}

# ------------------------------------------------------------------------------
# 1. Consultations par region
# ------------------------------------------------------------------------------
g1 <- donnees %>%
  count(region) %>%
  ggplot(aes(x = fct_reorder(region, n), y = n)) +
  geom_col(fill = couleur_primaire, width = 0.7) +
  coord_flip() +
  labs(title = "Volume de consultations par region",
       subtitle = "Nombre total de consultations enregistrees",
       x = NULL, y = "Nombre de consultations") +
  theme_sante()

enregistrer(g1, "01_consultations_par_region.png")

# ------------------------------------------------------------------------------
# 2. Top diagnostics
# ------------------------------------------------------------------------------
g2 <- donnees %>%
  filter(diagnosis != "Non renseigné") %>%
  count(diagnosis) %>%
  ggplot(aes(x = fct_reorder(diagnosis, n), y = n)) +
  geom_col(fill = couleur_secondaire, width = 0.7) +
  coord_flip() +
  labs(title = "Diagnostics les plus frequents",
       subtitle = "Toutes regions confondues",
       x = NULL, y = "Nombre de cas") +
  theme_sante()

enregistrer(g2, "02_top_diagnostics.png")

# ------------------------------------------------------------------------------
# 3. Taux de rupture de stock par region
# ------------------------------------------------------------------------------
g3 <- donnees %>%
  group_by(region) %>%
  summarise(taux = 100 * mean(est_rupture_stock), .groups = "drop") %>%
  ggplot(aes(x = fct_reorder(region, taux), y = taux)) +
  geom_col(aes(fill = taux), width = 0.7) +
  scale_fill_gradient(low = couleur_primaire, high = couleur_alerte, guide = "none") +
  coord_flip() +
  labs(title = "Taux de rupture de stock de medicaments par region",
       subtitle = "Part des consultations avec medicament indisponible",
       x = NULL, y = "Taux de rupture (%)") +
  theme_sante()

enregistrer(g3, "03_rupture_stock_region.png")

# ------------------------------------------------------------------------------
# 4. Evolution mensuelle des consultations
# ------------------------------------------------------------------------------
g4 <- donnees %>%
  count(annee, mois_num, mois) %>%
  mutate(date_mois = ymd(sprintf("%d-%02d-01", annee, mois_num))) %>%
  ggplot(aes(x = date_mois, y = n)) +
  geom_line(color = couleur_primaire, linewidth = 1.1) +
  geom_point(color = couleur_primaire, size = 2.2) +
  scale_x_date(date_labels = "%b %Y", date_breaks = "1 month") +
  labs(title = "Evolution mensuelle des consultations",
       x = NULL, y = "Nombre de consultations") +
  theme_sante() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))

enregistrer(g4, "04_evolution_mensuelle.png", largeur = 10)

# ------------------------------------------------------------------------------
# 5. Cout du traitement par region (distribution)
# ------------------------------------------------------------------------------
g5 <- donnees %>%
  filter(!is.na(treatment_cost)) %>%
  ggplot(aes(x = fct_reorder(region, treatment_cost, .fun = median), y = treatment_cost)) +
  geom_boxplot(fill = couleur_secondaire, alpha = 0.6, outlier.color = couleur_alerte, outlier.alpha = 0.4) +
  coord_flip() +
  labs(title = "Distribution du cout de traitement par region",
       x = NULL, y = "Cout du traitement") +
  theme_sante()

enregistrer(g5, "05_cout_par_region.png")

# ------------------------------------------------------------------------------
# 6. Repartition des types de consultation
# ------------------------------------------------------------------------------
g6 <- donnees %>%
  count(consultation_type) %>%
  mutate(part = n / sum(n)) %>%
  ggplot(aes(x = "", y = part, fill = consultation_type)) +
  geom_col(width = 1, color = "white") +
  coord_polar(theta = "y") +
  scale_fill_manual(values = palette_categorielle) +
  labs(title = "Repartition des types de consultation", fill = NULL) +
  theme_void(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 15, hjust = 0.5, margin = margin(b = 10)),
        legend.position = "right")

enregistrer(g6, "06_types_consultation.png")

# ------------------------------------------------------------------------------
# 7. Repartition par tranche d'age et genre
# ------------------------------------------------------------------------------
g7 <- donnees %>%
  filter(tranche_age != "Non renseigné", gender != "Non renseigné") %>%
  count(tranche_age, gender) %>%
  ggplot(aes(x = tranche_age, y = n, fill = gender)) +
  geom_col(position = position_dodge(width = 0.7), width = 0.6) +
  scale_fill_manual(values = c("Homme" = couleur_secondaire, "Femme" = "#DB2777")) +
  labs(title = "Repartition des consultations par age et genre",
       x = "Tranche d'age", y = "Nombre de consultations", fill = NULL) +
  theme_sante()

enregistrer(g7, "07_age_genre.png", largeur = 9)

# ------------------------------------------------------------------------------
# 8. Saisonnalite du paludisme
# ------------------------------------------------------------------------------
g8 <- donnees %>%
  filter(diagnosis == "Paludisme") %>%
  count(annee, mois_num, mois) %>%
  mutate(date_mois = ymd(sprintf("%d-%02d-01", annee, mois_num))) %>%
  ggplot(aes(x = date_mois, y = n)) +
  geom_col(fill = couleur_alerte, width = 20) +
  labs(title = "Cas de paludisme par mois",
       subtitle = "Verification de la saisonnalite (pic attendu en saison des pluies)",
       x = NULL, y = "Nombre de cas") +
  theme_sante() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1)) +
  scale_x_date(date_labels = "%b %Y", date_breaks = "1 month")

enregistrer(g8, "08_paludisme_saisonnalite.png", largeur = 10)

message("Visualisation terminee -> figures/ (8 graphiques generes)")
