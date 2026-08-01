# ==============================================================================
# app.R - Dashboard Sante Publique | Cameroun
# ETAPE 8 : DASHBOARD
#
# Lancer avec :  shiny::runApp("dashboard")   (depuis la racine PROJET_R)
# Necessite que le pipeline (scripts/run_all.R) ait deja ete execute au moins
# une fois, afin que data/clean/sante_cameroun_analyse.rds existe.
# ==============================================================================

library(shiny)
library(bslib)
library(bsicons)
library(plotly)
library(DT)
library(dplyr)
library(tidyr)
library(stringr)
library(lubridate)
library(scales)
library(shinyWidgets)
library(readr)
library(forcats)

# ------------------------------------------------------------------------------
# Chargement des donnees (chemin robuste, que l'app soit lancee depuis la
# racine du projet ou depuis le dossier dashboard/)
# ------------------------------------------------------------------------------

chemins_possibles <- c(
  "data/clean/sante_cameroun_analyse.rds",
  "../data/clean/sante_cameroun_analyse.rds"
)
chemin_donnees <- chemins_possibles[file.exists(chemins_possibles)][1]

if (is.na(chemin_donnees)) {
  stop(
    "Fichier de donnees introuvable. Executez d'abord le pipeline complet :\n",
    "  source('scripts/run_all.R')\n",
    "depuis la racine du projet PROJET_R, puis relancez le dashboard."
  )
}

donnees_brutes <- readRDS(chemin_donnees)

# ------------------------------------------------------------------------------
# Palette & constantes de charte graphique (coherentes avec www/styles.css)
# ------------------------------------------------------------------------------

COULEUR_PRIMAIRE   <- "#0F766E"
COULEUR_PRIMAIRE_2 <- "#14B8A6"
COULEUR_SECONDAIRE <- "#2563EB"
COULEUR_ALERTE     <- "#DC2626"
COULEUR_WARN       <- "#D97706"
COULEUR_NEUTRE     <- "#64748B"
PALETTE_CAT <- c("#0F766E", "#2563EB", "#0EA5E9", "#7C3AED", "#DC2626",
                  "#D97706", "#059669", "#DB2777", "#64748B")

theme_plotly_sante <- function(p, hauteur_legende = TRUE) {
  p %>%
    layout(
      font = list(family = "Inter, Segoe UI, sans-serif", color = "#334155", size = 12.5),
      paper_bgcolor = "rgba(0,0,0,0)",
      plot_bgcolor  = "rgba(0,0,0,0)",
      margin = list(t = 50, r = 20, b = 40, l = 60),
      xaxis = list(gridcolor = "#EEF2F6", zerolinecolor = "#E2E8F0", title = list(font = list(size = 12))),
      yaxis = list(gridcolor = "#EEF2F6", zerolinecolor = "#E2E8F0", title = list(font = list(size = 12))),
      legend = if (hauteur_legende) list(orientation = "h", y = 1.12, x = 0) else list()
    ) %>%
    config(displaylogo = FALSE, modeBarButtonsToRemove = c(
      "lasso2d", "select2d", "autoScale2d", "toggleSpikelines"
    ))
}

format_nombre <- function(x) format(round(x), big.mark = " ", scientific = FALSE)

# ==============================================================================
# UI
# ==============================================================================

theme_sante <- bs_theme(
  version = 5,
  base_font   = font_google("Inter"),
  heading_font = font_google("Inter"),
  bg = "#F5F7FA",
  fg = "#0F172A",
  primary   = COULEUR_PRIMAIRE,
  secondary = COULEUR_SECONDAIRE,
  success   = "#059669",
  info      = "#0EA5E9",
  warning   = COULEUR_WARN,
  danger    = COULEUR_ALERTE,
  "border-radius" = "0.9rem",
  "enable-shadows" = TRUE
)

panneau_filtres <- sidebar(
  title = NULL,
  width = 300,
  open = "desktop",
  div(class = "filtre-titre", "Filtres"),

  dateRangeInput(
    "filtre_dates", "Periode",
    start = min(donnees_brutes$consultation_date),
    end   = max(donnees_brutes$consultation_date),
    min   = min(donnees_brutes$consultation_date),
    max   = max(donnees_brutes$consultation_date),
    language = "fr", separator = " -> "
  ),

  pickerInput(
    "filtre_region", "Region",
    choices = levels(donnees_brutes$region),
    selected = levels(donnees_brutes$region),
    multiple = TRUE,
    options = pickerOptions(actionsBox = TRUE, size = 8, selectedTextFormat = "count > 3",
                             liveSearch = TRUE, title = "Toutes les regions")
  ),

  pickerInput(
    "filtre_genre", "Genre",
    choices = levels(donnees_brutes$gender),
    selected = levels(donnees_brutes$gender),
    multiple = TRUE,
    options = pickerOptions(actionsBox = TRUE, title = "Tous les genres")
  ),

  pickerInput(
    "filtre_type_consult", "Type de consultation",
    choices = levels(donnees_brutes$consultation_type),
    selected = levels(donnees_brutes$consultation_type),
    multiple = TRUE,
    options = pickerOptions(actionsBox = TRUE, title = "Tous les types")
  ),

  pickerInput(
    "filtre_assurance", "Statut d'assurance",
    choices = levels(donnees_brutes$insurance_status),
    selected = levels(donnees_brutes$insurance_status),
    multiple = TRUE,
    options = pickerOptions(actionsBox = TRUE, title = "Tous les statuts")
  ),

  br(),
  actionButton("reinitialiser", "Reinitialiser les filtres",
               icon = bs_icon("arrow-counterclockwise"), class = "btn-outline-secondary btn-sm w-100"),

  hr(),
  div(
    style = "font-size: 0.76rem; color: #94A3B8; line-height: 1.4;",
    "Donnees de consultations - centres de sante, Cameroun.",
    br(), "Source nettoyee via le pipeline R (scripts/02-03)."
  )
)

bandeau <- function(texte) {
  div(class = "bandeau-contexte", texte)
}

ui <- page_navbar(
  title = tagList(bs_icon("heart-pulse-fill"), " Sante Publique - Cameroun"),
  theme = theme_sante,
  sidebar = panneau_filtres,
  fillable = FALSE,
  header = tags$head(tags$link(rel = "stylesheet", type = "text/css", href = "styles.css")),

  # -------------------- ONGLET 1 : VUE D'ENSEMBLE --------------------
  nav_panel(
    title = "Vue d'ensemble", icon = bs_icon("speedometer2"),
    bandeau("Indicateurs cles issus des consultations enregistrees dans les centres de sante, apres nettoyage des donnees (doublons, valeurs manquantes et incoherences corriges)."),
    layout_column_wrap(
      width = "220px", fill = FALSE,
      value_box(title = "Consultations", value = textOutput("kpi_total"),
                 showcase = bs_icon("clipboard2-pulse"), theme = "primary"),
      value_box(title = "Regions couvertes", value = textOutput("kpi_regions"),
                 showcase = bs_icon("geo-alt"), theme = "secondary"),
      value_box(title = "Taux de rupture de stock", value = textOutput("kpi_stockout"),
                 showcase = bs_icon("exclamation-triangle"), theme = "danger"),
      value_box(title = "Patients non assures", value = textOutput("kpi_non_assures"),
                 showcase = bs_icon("shield-exclamation"), theme = "warning"),
      value_box(title = "Cout moyen (unite dataset)", value = textOutput("kpi_cout_moyen"),
                 showcase = bs_icon("cash-coin"), theme = "success")
    ),
    layout_columns(
      col_widths = c(7, 5),
      card(full_screen = TRUE,
           card_header("Evolution mensuelle des consultations"),
           plotlyOutput("graphe_evolution", height = "360px")),
      card(full_screen = TRUE,
           card_header("Types de consultation"),
           plotlyOutput("graphe_donut_type", height = "360px"))
    ),
    layout_columns(
      col_widths = c(6, 6),
      card(full_screen = TRUE,
           card_header("Consultations par region"),
           plotlyOutput("graphe_region_overview", height = "340px")),
      card(full_screen = TRUE,
           card_header("Repartition par age et genre"),
           plotlyOutput("graphe_age_genre", height = "340px"))
    )
  ),

  # -------------------- ONGLET 2 : ANALYSE REGIONALE --------------------
  nav_panel(
    title = "Analyse regionale", icon = bs_icon("map"),
    bandeau("Comparaison de la charge d'activite, du cout de traitement et de la disponibilite des medicaments entre les 10 regions du Cameroun couvertes par le programme."),
    layout_columns(
      col_widths = c(6, 6),
      card(full_screen = TRUE, card_header("Volume de consultations par region"),
           plotlyOutput("graphe_volume_region", height = "380px")),
      card(full_screen = TRUE, card_header("Cout moyen de traitement par region"),
           plotlyOutput("graphe_cout_region", height = "380px"))
    ),
    card(full_screen = TRUE, card_header("Detail par region"),
         DTOutput("table_region", height = "440px", fill = FALSE))
  ),

  # -------------------- ONGLET 3 : DIAGNOSTICS --------------------
  nav_panel(
    title = "Diagnostics", icon = bs_icon("clipboard2-heart"),
    bandeau("Profil epidemiologique : pathologies les plus frequentes, repartition par age et saisonnalite (ex. paludisme, plus frequent en saison des pluies)."),
    layout_columns(
      col_widths = c(6, 6),
      card(full_screen = TRUE, card_header("Diagnostics les plus frequents"),
           plotlyOutput("graphe_top_diagnostics", height = "380px")),
      card(full_screen = TRUE, card_header("Diagnostic dominant par tranche d'age"),
           plotlyOutput("graphe_diag_age", height = "380px"))
    ),
    card(
      full_screen = TRUE,
      card_header(
        div(class = "d-flex justify-content-between align-items-center w-100",
            span("Evolution mensuelle d'un diagnostic"),
            selectInput("diagnostic_choisi", NULL,
                        choices = NULL, width = "260px"))
      ),
      plotlyOutput("graphe_evolution_diagnostic", height = "340px")
    )
  ),

  # -------------------- ONGLET 4 : RESSOURCES & ASSURANCE --------------------
  nav_panel(
    title = "Ressources & Assurance", icon = bs_icon("capsule"),
    bandeau("Suivi des ruptures de stock de medicaments par region/centre, et impact de la couverture d'assurance sur l'acces aux soins et le cout supporte."),
    layout_columns(
      col_widths = c(6, 6),
      card(full_screen = TRUE, card_header("Taux de rupture de stock par region"),
           plotlyOutput("graphe_stockout_region", height = "360px")),
      card(full_screen = TRUE, card_header("Couverture d'assurance"),
           plotlyOutput("graphe_assurance", height = "360px"))
    ),
    card(full_screen = TRUE,
         card_header("Centres de sante les plus touches par les ruptures de stock (min. 20 consultations)"),
         DTOutput("table_stockout_centres", height = "440px", fill = FALSE))
  ),

  # -------------------- ONGLET 5 : DONNEES --------------------
  nav_panel(
    title = "Donnees", icon = bs_icon("table"),
    bandeau("Jeu de donnees nettoye et transforme, filtrable et exportable, pour verification ou analyse complementaire."),
    card(full_screen = TRUE,
         card_header(
           div(class = "d-flex justify-content-between align-items-center w-100",
               span("Consultations (donnees nettoyees)"),
               downloadButton("telecharger_donnees", "Telecharger (CSV)", class = "btn-sm btn-primary"))
         ),
         DTOutput("table_donnees", height = "620px", fill = FALSE))
  ),

  nav_spacer(),
  nav_item(tags$span(class = "navbar-text small", "Analyse Sante - Cameroun")),

  footer = div(class = "pied-de-page",
               "Dashboard realise avec R / Shiny - Donnees de consultations, centres de sante du Cameroun (jeu simule a des fins pedagogiques).")
)

# ==============================================================================
# SERVER
# ==============================================================================

server <- function(input, output, session) {

  updateSelectInput(session, "diagnostic_choisi",
                     choices = sort(setdiff(unique(as.character(donnees_brutes$diagnosis)), "Non renseigné")),
                     selected = "Paludisme")

  observeEvent(input$reinitialiser, {
    updateDateRangeInput(session, "filtre_dates",
                          start = min(donnees_brutes$consultation_date),
                          end   = max(donnees_brutes$consultation_date))
    updatePickerInput(session, "filtre_region", selected = levels(donnees_brutes$region))
    updatePickerInput(session, "filtre_genre", selected = levels(donnees_brutes$gender))
    updatePickerInput(session, "filtre_type_consult", selected = levels(donnees_brutes$consultation_type))
    updatePickerInput(session, "filtre_assurance", selected = levels(donnees_brutes$insurance_status))
  })

  # ---------------------------------------------------------------------------
  # Jeu de donnees filtre (reactif, utilise par tous les onglets)
  # ---------------------------------------------------------------------------
  donnees_filtrees <- reactive({
    req(input$filtre_dates, input$filtre_region, input$filtre_genre,
        input$filtre_type_consult, input$filtre_assurance)

    donnees_brutes %>%
      filter(
        consultation_date >= input$filtre_dates[1],
        consultation_date <= input$filtre_dates[2],
        region %in% input$filtre_region,
        gender %in% input$filtre_genre,
        consultation_type %in% input$filtre_type_consult,
        insurance_status %in% input$filtre_assurance
      )
  })

  donnees_ok <- function() {
    validate(need(nrow(donnees_filtrees()) > 0,
                   "Aucune consultation ne correspond aux filtres selectionnes."))
    donnees_filtrees()
  }

  # ---------------------------------------------------------------------------
  # KPI - Vue d'ensemble
  # ---------------------------------------------------------------------------
  output$kpi_total <- renderText({ format_nombre(nrow(donnees_ok())) })

  output$kpi_regions <- renderText({ as.character(n_distinct(droplevels(donnees_ok()$region))) })

  output$kpi_stockout <- renderText({
    d <- donnees_ok()
    percent(mean(d$est_rupture_stock), accuracy = 0.1)
  })

  output$kpi_non_assures <- renderText({
    d <- donnees_ok()
    percent(mean(d$insurance_status == "Uninsured"), accuracy = 0.1)
  })

  output$kpi_cout_moyen <- renderText({
    d <- donnees_ok()
    val <- mean(d$treatment_cost, na.rm = TRUE)
    if (is.nan(val)) "N/D" else number(val, accuracy = 0.1)
  })

  # ---------------------------------------------------------------------------
  # Vue d'ensemble - graphiques
  # ---------------------------------------------------------------------------
  output$graphe_evolution <- renderPlotly({
    d <- donnees_ok() %>%
      count(annee, mois_num, mois) %>%
      mutate(date_mois = ymd(sprintf("%d-%02d-01", annee, mois_num))) %>%
      arrange(date_mois)

    plot_ly(d, x = ~date_mois, y = ~n, type = "scatter", mode = "lines+markers",
            line = list(color = COULEUR_PRIMAIRE, width = 3),
            marker = list(color = COULEUR_PRIMAIRE, size = 7),
            hovertemplate = "%{x|%B %Y} : %{y} consultations<extra></extra>") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(yaxis = list(title = "Consultations"), xaxis = list(title = ""))
  })

  output$graphe_donut_type <- renderPlotly({
    d <- donnees_ok() %>% count(consultation_type)

    plot_ly(d, labels = ~consultation_type, values = ~n, type = "pie", hole = 0.55,
            marker = list(colors = PALETTE_CAT, line = list(color = "#FFFFFF", width = 2)),
            textinfo = "label+percent", hovertemplate = "%{label} : %{value}<extra></extra>") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(showlegend = TRUE, legend = list(orientation = "v", x = 1, y = 0.5))
  })

  output$graphe_region_overview <- renderPlotly({
    d <- donnees_ok() %>% count(region) %>% arrange(n) %>%
      mutate(region = factor(region, levels = region))

    plot_ly(d, x = ~n, y = ~region, type = "bar", orientation = "h",
            marker = list(color = COULEUR_PRIMAIRE),
            hovertemplate = "%{y} : %{x} consultations<extra></extra>") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(xaxis = list(title = "Consultations"), yaxis = list(title = ""))
  })

  output$graphe_age_genre <- renderPlotly({
    d <- donnees_ok() %>%
      filter(tranche_age != "Non renseigné", gender != "Non renseigné") %>%
      count(tranche_age, gender)

    plot_ly(d, x = ~tranche_age, y = ~n, color = ~gender,
            colors = c("Homme" = COULEUR_SECONDAIRE, "Femme" = "#DB2777"),
            type = "bar",
            hovertemplate = "%{x} - %{fullData.name} : %{y}<extra></extra>") %>%
      theme_plotly_sante() %>%
      layout(barmode = "group", xaxis = list(title = ""), yaxis = list(title = "Consultations"))
  })

  # ---------------------------------------------------------------------------
  # Analyse regionale
  # ---------------------------------------------------------------------------
  synthese_region <- reactive({
    donnees_ok() %>%
      group_by(region) %>%
      summarise(
        consultations = n(),
        cout_moyen = round(mean(treatment_cost, na.rm = TRUE), 2),
        taux_stockout = round(100 * mean(est_rupture_stock), 1),
        taux_non_assures = round(100 * mean(insurance_status == "Uninsured"), 1),
        .groups = "drop"
      ) %>%
      arrange(desc(consultations))
  })

  output$graphe_volume_region <- renderPlotly({
    d <- synthese_region() %>% arrange(consultations) %>%
      mutate(region = factor(region, levels = region))
    plot_ly(d, x = ~consultations, y = ~region, type = "bar", orientation = "h",
            marker = list(color = COULEUR_PRIMAIRE),
            hovertemplate = "%{y} : %{x}<extra></extra>") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(xaxis = list(title = "Consultations"), yaxis = list(title = ""))
  })

  output$graphe_cout_region <- renderPlotly({
    d <- synthese_region() %>% arrange(cout_moyen) %>%
      mutate(region = factor(region, levels = region))
    plot_ly(d, x = ~cout_moyen, y = ~region, type = "bar", orientation = "h",
            marker = list(color = COULEUR_SECONDAIRE),
            hovertemplate = "%{y} : %{x}<extra></extra>") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(xaxis = list(title = "Cout moyen"), yaxis = list(title = ""))
  })

  output$table_region <- renderDT({
    synthese_region() %>%
      rename(
        "Region" = region, "Consultations" = consultations,
        "Cout moyen" = cout_moyen, "Taux de rupture de stock (%)" = taux_stockout,
        "Taux de non-assures (%)" = taux_non_assures
      ) %>%
      datatable(rownames = FALSE, options = list(pageLength = 10, dom = "tip"),
                class = "stripe hover")
  })

  # ---------------------------------------------------------------------------
  # Diagnostics
  # ---------------------------------------------------------------------------
  output$graphe_top_diagnostics <- renderPlotly({
    d <- donnees_ok() %>%
      filter(diagnosis != "Non renseigné") %>%
      count(diagnosis) %>% arrange(n) %>%
      mutate(diagnosis = factor(diagnosis, levels = diagnosis))
    plot_ly(d, x = ~n, y = ~diagnosis, type = "bar", orientation = "h",
            marker = list(color = COULEUR_PRIMAIRE_2),
            hovertemplate = "%{y} : %{x} cas<extra></extra>") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(xaxis = list(title = "Cas"), yaxis = list(title = ""))
  })

  output$graphe_diag_age <- renderPlotly({
    d <- donnees_ok() %>%
      filter(diagnosis != "Non renseigné", tranche_age != "Non renseigné") %>%
      count(tranche_age, diagnosis) %>%
      group_by(tranche_age) %>%
      slice_max(n, n = 1, with_ties = FALSE) %>%
      ungroup()

    plot_ly(d, x = ~tranche_age, y = ~n, type = "bar", color = ~diagnosis,
            colors = PALETTE_CAT,
            hovertemplate = "%{x} : %{fullData.name} (%{y} cas)<extra></extra>") %>%
      theme_plotly_sante() %>%
      layout(xaxis = list(title = ""), yaxis = list(title = "Cas (diagnostic dominant)"))
  })

  output$graphe_evolution_diagnostic <- renderPlotly({
    req(input$diagnostic_choisi)
    d <- donnees_ok() %>%
      filter(diagnosis == input$diagnostic_choisi) %>%
      count(annee, mois_num, mois) %>%
      mutate(date_mois = ymd(sprintf("%d-%02d-01", annee, mois_num))) %>%
      arrange(date_mois)

    validate(need(nrow(d) > 0, "Aucun cas pour ce diagnostic sur la periode filtree."))

    plot_ly(d, x = ~date_mois, y = ~n, type = "bar",
            marker = list(color = COULEUR_ALERTE),
            hovertemplate = "%{x|%B %Y} : %{y} cas<extra></extra>") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(xaxis = list(title = ""), yaxis = list(title = "Cas"))
  })

  # ---------------------------------------------------------------------------
  # Ressources & Assurance
  # ---------------------------------------------------------------------------
  output$graphe_stockout_region <- renderPlotly({
    d <- donnees_ok() %>%
      group_by(region) %>%
      summarise(taux = round(100 * mean(est_rupture_stock), 1), .groups = "drop") %>%
      arrange(taux) %>%
      mutate(region = factor(region, levels = region))

    plot_ly(d, x = ~taux, y = ~region, type = "bar", orientation = "h",
            marker = list(color = ~taux, colorscale = list(c(0, COULEUR_PRIMAIRE), c(1, COULEUR_ALERTE)),
                           showscale = FALSE),
            hovertemplate = "%{y} : %{x}%<extra></extra>") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(xaxis = list(title = "Taux de rupture (%)"), yaxis = list(title = ""))
  })

  output$graphe_assurance <- renderPlotly({
    d <- donnees_ok() %>% count(insurance_status)
    couleurs_assurance <- c("Insured" = COULEUR_PRIMAIRE, "Uninsured" = COULEUR_WARN,
                             "Non renseigné" = COULEUR_NEUTRE)
    plot_ly(d, labels = ~insurance_status, values = ~n, type = "pie", hole = 0.55,
            marker = list(colors = couleurs_assurance[as.character(d$insurance_status)],
                           line = list(color = "#FFFFFF", width = 2)),
            textinfo = "label+percent") %>%
      theme_plotly_sante(hauteur_legende = FALSE) %>%
      layout(showlegend = TRUE, legend = list(orientation = "v", x = 1, y = 0.5))
  })

  output$table_stockout_centres <- renderDT({
    donnees_ok() %>%
      group_by(facility_name, region) %>%
      summarise(consultations = n(), ruptures = sum(est_rupture_stock), .groups = "drop") %>%
      filter(consultations >= 20) %>%
      mutate(taux_rupture_pct = round(100 * ruptures / consultations, 1)) %>%
      arrange(desc(taux_rupture_pct)) %>%
      rename("Centre de sante" = facility_name, "Region" = region,
             "Consultations" = consultations, "Ruptures" = ruptures,
             "Taux de rupture (%)" = taux_rupture_pct) %>%
      datatable(rownames = FALSE, options = list(pageLength = 10, dom = "tip"),
                class = "stripe hover")
  })

  # ---------------------------------------------------------------------------
  # Donnees brutes (nettoyees) - table + export
  # ---------------------------------------------------------------------------
  output$table_donnees <- renderDT({
    donnees_ok() %>%
      select(patient_id, consultation_date, region, district, facility_name,
             patient_age, gender, diagnosis, treatment_cost, medication_available,
             consultation_type, insurance_status) %>%
      datatable(rownames = FALSE, filter = "top",
                options = list(pageLength = 10, scrollX = TRUE, lengthMenu = c(10, 25, 50, 100)),
                class = "stripe hover")
  })

  output$telecharger_donnees <- downloadHandler(
    filename = function() sprintf("sante_cameroun_filtre_%s.csv", Sys.Date()),
    content = function(file) write_csv(donnees_ok(), file)
  )
}

shinyApp(ui, server)
