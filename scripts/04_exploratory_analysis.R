# ============================================================================
# PHASE 2: EXPLORATORY DATA ANALYSIS (EDA)
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Statistical analysis and visualization of earthquake data
# Input: Transformed USGS and EM-DAT datasets
# Output: Statistical summaries, visualizations, EDA report
# ============================================================================

# Load Required Libraries
# Handle required packages
required_packages <- c("dplyr", "readr", "ggplot2", "tidyr", "scales", "gridExtra", "maps")
new_packages <- required_packages[!(required_packages %in% installed.packages()[,"Package"])]
if(length(new_packages)) install.packages(new_packages, repos='http://cran.us.r-project.org')

library(dplyr)
library(readr)
library(ggplot2)
library(tidyr)
library(scales)
library(gridExtra)
library(maps)       # For geographic mapping
# Note: Using ggplot2 for all visualizations including correlation heatmap

cat("========================================\n")
cat("PHASE 2: EXPLORATORY DATA ANALYSIS\n")
cat("========================================\n\n")

# Reset graphics device to prevent "index plot error"
if(!is.null(dev.list())) graphics.off()


# ============================================================================
# 1. LOAD TRANSFORMED DATASETS
# ============================================================================
cat("Step 1: Loading transformed datasets...\n")

usgs_data <- read_csv("data/processed/usgs_transformed.csv", show_col_types = FALSE)
emdat_data <- read_csv("data/processed/emdat_transformed.csv", show_col_types = FALSE)

cat("✓ USGS data loaded:", nrow(usgs_data), "records\n")
cat("✓ EM-DAT data loaded:", nrow(emdat_data), "records\n\n")

# ============================================================================
# 2. DESCRIPTIVE STATISTICS - USGS DATA
# ============================================================================
cat("Step 2: Generating USGS descriptive statistics...\n")

# Overall statistics
usgs_stats <- data.frame(
  Metric = c("Total Earthquakes", "Mean Magnitude", "Median Magnitude", 
             "Std Dev Magnitude", "Min Magnitude", "Max Magnitude",
             "Mean Depth (km)", "Median Depth (km)"),
  Value = c(
    nrow(usgs_data),
    round(mean(usgs_data$mag, na.rm = TRUE), 2),
    round(median(usgs_data$mag, na.rm = TRUE), 2),
    round(sd(usgs_data$mag, na.rm = TRUE), 2),
    round(min(usgs_data$mag, na.rm = TRUE), 2),
    round(max(usgs_data$mag, na.rm = TRUE), 2),
    round(mean(usgs_data$depth, na.rm = TRUE), 1),
    round(median(usgs_data$depth, na.rm = TRUE), 1)
  )
)

# Severity distribution
usgs_severity_summary <- usgs_data %>%
  group_by(severity) %>%
  summarise(
    count = n(),
    percentage = round(n() / nrow(usgs_data) * 100, 2),
    avg_magnitude = round(mean(mag, na.rm = TRUE), 2),
    avg_depth = round(mean(depth, na.rm = TRUE), 1)
  ) %>%
  arrange(desc(count))

# Temporal trends
usgs_temporal <- usgs_data %>%
  group_by(year) %>%
  summarise(
    earthquake_count = n(),
    avg_magnitude = round(mean(mag, na.rm = TRUE), 2)
  )

# Decade analysis
usgs_decade <- usgs_data %>%
  group_by(decade) %>%
  summarise(
    earthquake_count = n(),
    avg_magnitude = round(mean(mag, na.rm = TRUE), 2),
    catastrophic_count = sum(severity == "Catastrophic"),
    major_count = sum(severity == "Major")
  )

cat("✓ USGS statistics generated\n\n")

# ============================================================================
# 3. DESCRIPTIVE STATISTICS - EM-DAT DATA
# ============================================================================
cat("Step 3: Generating EM-DAT descriptive statistics...\n")

# Overall statistics
emdat_stats <- data.frame(
  Metric = c("Total Damage Events", "Total Economic Damage (USD)", 
             "Mean Damage (USD)", "Median Damage (USD)",
             "Mean Magnitude", "Total Deaths", "Total Affected"),
  Value = c(
    nrow(emdat_data),
    format(sum(emdat_data$total_damage_usd, na.rm = TRUE), big.mark = ",", scientific = FALSE),
    format(round(mean(emdat_data$total_damage_usd, na.rm = TRUE)), big.mark = ",", scientific = FALSE),
    format(round(median(emdat_data$total_damage_usd, na.rm = TRUE)), big.mark = ",", scientific = FALSE),
    round(mean(emdat_data$magnitude, na.rm = TRUE), 2),
    format(sum(emdat_data$total_deaths, na.rm = TRUE), big.mark = ","),
    format(sum(emdat_data$total_affected, na.rm = TRUE), big.mark = ",")
  )
)

# Severity and damage analysis
emdat_severity_damage <- emdat_data %>%
  group_by(severity) %>%
  summarise(
    event_count = n(),
    total_damage = sum(total_damage_usd, na.rm = TRUE),
    avg_damage = round(mean(total_damage_usd, na.rm = TRUE)),
    median_damage = round(median(total_damage_usd, na.rm = TRUE)),
    avg_cost_per_mag = round(mean(cost_per_magnitude, na.rm = TRUE))
  ) %>%
  arrange(desc(total_damage))

# Top 10 most damaging earthquakes
emdat_top10 <- emdat_data %>%
  arrange(desc(total_damage_usd)) %>%
  select(year, country, location, magnitude, total_damage_usd, total_deaths) %>%
  head(10)

cat("✓ EM-DAT statistics generated\n\n")

# ============================================================================
# 4. CORRELATION ANALYSIS
# ============================================================================
cat("Step 4: Performing correlation analysis...\n")

# Magnitude vs Damage correlation
mag_damage_corr <- cor(emdat_data$magnitude, emdat_data$total_damage_usd, 
                        use = "complete.obs")

# Magnitude vs Deaths correlation
mag_deaths_corr <- cor(emdat_data$magnitude, emdat_data$total_deaths, 
                        use = "complete.obs")

# Create correlation summary
correlation_summary <- data.frame(
  Correlation = c("Magnitude vs Damage", "Magnitude vs Deaths"),
  Coefficient = round(c(mag_damage_corr, mag_deaths_corr), 3),
  Interpretation = c(
    ifelse(abs(mag_damage_corr) > 0.5, "Moderate to Strong", "Weak to Moderate"),
    ifelse(abs(mag_deaths_corr) > 0.5, "Moderate to Strong", "Weak to Moderate")
  )
)

cat("✓ Correlation analysis completed\n\n")

# ============================================================================
# 5. SAVE STATISTICAL OUTPUTS
# ============================================================================
cat("Step 5: Saving statistical summaries...\n")

write_csv(usgs_stats, "outputs/04_usgs_descriptive_stats.csv")
write_csv(usgs_severity_summary, "outputs/04_usgs_severity_summary.csv")
write_csv(usgs_temporal, "outputs/04_usgs_temporal_trends.csv")
write_csv(usgs_decade, "outputs/04_usgs_decade_analysis.csv")
write_csv(emdat_stats, "outputs/04_emdat_descriptive_stats.csv")
write_csv(emdat_severity_damage, "outputs/04_emdat_severity_damage.csv")
write_csv(emdat_top10, "outputs/04_top10_damaging_earthquakes.csv")
write_csv(correlation_summary, "outputs/04_correlation_analysis.csv")

cat("✓ Statistical summaries saved to outputs/\n\n")

# ============================================================================
# 6. CREATE ADVANCED VISUALIZATIONS
# ============================================================================
cat("Step 6: Generating advanced visualizations...\n")

# Set sophisticated visualization theme
theme_custom <- theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", size = 14, hjust = 0.5),
    plot.subtitle = element_text(size = 10, hjust = 0.5, color = "gray30"),
    panel.grid.minor = element_blank(),
    legend.position = "bottom"
  )
theme_set(theme_custom)

# --- Visualization 1: Global Geographic Mapping ---
cat("  [1/8] Generating Geographic Heatmap...\n")
world_map <- map_data("world")
viz_map <- ggplot() +
  geom_polygon(data = world_map, aes(x = long, y = lat, group = group), 
               fill = "#f0f0f0", color = "#d0d0d0", size = 0.1) +
  geom_point(data = usgs_data, aes(x = longitude, y = latitude, color = mag, size = mag), 
             alpha = 0.4) +
  scale_color_viridis_c(option = "magma", name = "Magnitude") +
  scale_size_continuous(range = c(0.1, 4), guide = "none") +
  labs(title = "Global Seismic Activity Distribution (2000-2024)",
       subtitle = "Significant seismic events mapped by epicenter and magnitude",
       x = "Longitude", y = "Latitude") +
  coord_fixed(1.3)

tryCatch({
  print(viz_map)
}, error = function(e) cat("  ⚠️ Skip display: Map visualization error\n"))
ggsave("outputs/04_viz01_geographic_map.png", viz_map, width = 12, height = 7, dpi = 300)

# --- Visualization 2: Correlation Heatmap ---
cat("  [2/8] Generating Correlation Matrix...\n")
corr_vars <- emdat_data %>%
  select(magnitude, total_damage_usd, total_deaths, total_affected) %>%
  drop_na() %>%
  rename(Magnitude = magnitude, Damage = total_damage_usd, 
         Deaths = total_deaths, Affected = total_affected)

cor_matrix <- cor(corr_vars)

# We'll use ggplot for the heatmap to avoid extra dependencies like corrplot if not needed
cor_melted <- as.data.frame(as.table(cor_matrix))
viz_corr <- ggplot(cor_melted, aes(Var1, Var2, fill = Freq)) +
  geom_tile(color = "white") +
  scale_fill_gradient2(low = "#440154", high = "#fde725", mid = "#21908c", 
                       midpoint = 0.5, limit = c(-1,1), name="Correlation") +
  geom_text(aes(label = round(Freq, 2)), size = 4) +
  labs(title = "Correlation Heatmap: Magnitude and Impacts",
       subtitle = "Relationship between earthquake magnitude, costs, and casualties",
       x = "", y = "")

tryCatch({
  print(viz_corr)
}, error = function(e) cat("  ⚠️ Skip display: Correlation viz error\n"))
ggsave("outputs/04_viz02_correlation_heatmap.png", viz_corr, width = 8, height = 7, dpi = 300)

# --- Visualization 3: Magnitude Distribution (Density) ---
cat("  [3/8] Generating Distribution Density plots...\n")
viz_dens_mag <- ggplot(usgs_data, aes(x = mag, fill = severity)) +
  geom_density(alpha = 0.5) +
  scale_fill_manual(values = c("Minor" = "#90EE90", "Moderate" = "#FFD700", 
                                "Major" = "#FF8C00", "Catastrophic" = "#DC143C")) +
  labs(title = "Earthquake Magnitude Density",
       subtitle = "Distribution of seismic intensity across severity categories",
       x = "Magnitude (Mw)", y = "Density")

tryCatch({
  print(viz_dens_mag)
}, error = function(e) cat("  ⚠️ Skip display: Density viz error\n"))
ggsave("outputs/04_viz03_magnitude_density.png", viz_dens_mag, width = 9, height = 6, dpi = 300)

# --- Visualization 4: Damage Distribution (Log-Density) ---
cat("  [4/8] Generating Damage Density plots...\n")
viz_dens_dmg <- ggplot(emdat_data, aes(x = total_damage_usd, fill = severity)) +
  geom_density(alpha = 0.5) +
  scale_x_log10(labels = label_number(suffix = "B", scale = 1e-9, prefix = "$")) +
  scale_fill_manual(values = c("Minor" = "#90EE90", "Moderate" = "#FFD700", 
                                "Major" = "#FF8C00", "Catastrophic" = "#DC143C")) +
  labs(title = "Economic Damage Distribution (Log Scale)",
       subtitle = "Financial impact density by event severity",
       x = "Total Damage (USD)", y = "Density")

tryCatch({
  print(viz_dens_dmg)
}, error = function(e) cat("  ⚠️ Skip display: Damage density viz error\n"))
ggsave("outputs/04_viz04_damage_density.png", viz_dens_dmg, width = 9, height = 6, dpi = 300)

# --- Visualization 5: Top 10 Countries by Financial Impact ---
cat("  [5/8] Analyzing Country Impacts...\n")
country_impact <- emdat_data %>%
  group_by(country) %>%
  summarise(total_billions = sum(total_damage_usd) / 1e9) %>%
  arrange(desc(total_billions)) %>%
  head(10)

viz_country <- ggplot(country_impact, aes(x = reorder(country, total_billions), y = total_billions)) +
  geom_bar(stat = "identity", fill = "#2E86AB", alpha = 0.8) +
  coord_flip() +
  labs(title = "Top 10 Most Impacted Countries",
       subtitle = "Cumulative economic damage from earthquakes (2000-2024)",
       x = "Country", y = "Total Damage ($ Billions USD)")

tryCatch({
  print(viz_country)
}, error = function(e) cat("  ⚠️ Skip display: Country viz error\n"))
ggsave("outputs/04_viz05_top_countries.png", viz_country, width = 10, height = 6, dpi = 300)

# --- Visualization 6: USGS Severity Distribution (Original Improved) ---
cat("  [6/8] Generating Severity Bar Charts...\n")
viz_severity <- ggplot(usgs_severity_summary, aes(x = reorder(severity, -count), y = count, fill = severity)) +
  geom_bar(stat = "identity", alpha = 0.8) +
  geom_text(aes(label = paste0(count, "\n(", percentage, "%)")), 
            vjust = -0.3, size = 3) +
  scale_fill_manual(values = c("Minor" = "#90EE90", "Moderate" = "#FFD700", 
                                "Major" = "#FF8C00", "Catastrophic" = "#DC143C")) +
  labs(title = "Earthquake Global Distribution", 
       subtitle = paste("Analysis of", format(nrow(usgs_data), big.mark = ","), "seismic events"),
       x = "Severity Category", y = "Frequency") 

tryCatch({
  print(viz_severity)
}, error = function(e) cat("  ⚠️ Skip display: Severity viz error\n"))
ggsave("outputs/04_viz06_severity_dist.png", viz_severity, width = 10, height = 6, dpi = 300)

# --- Visualization 7: Magnitude vs Damage Scatter ---
cat("  [7/8] Generating Intensity vs Impact Scatter...\n")
viz_scatter <- ggplot(emdat_data, aes(x = magnitude, y = total_damage_usd / 1e9, color = severity)) +
  geom_point(alpha = 0.6, size = 3) +
  geom_smooth(method = "lm", se = TRUE, color = "black", linetype = "dashed", size = 0.6) +
  scale_color_manual(values = c("Minor" = "#90EE90", "Moderate" = "#FFD700", 
                                 "Major" = "#FF8C00", "Catastrophic" = "#DC143C")) +
  scale_y_log10(labels = label_number(suffix = "B", prefix = "$")) +
  labs(title = "Magnitude vs Economic Damage Correlation",
       subtitle = paste("Pearson Correlation coefficient:", round(mag_damage_corr, 3)),
       x = "Earthquake Magnitude (Mw)", y = "Total Damage (USD Billions, log scale)")

tryCatch({
  print(viz_scatter)
}, error = function(e) cat("  ⚠️ Skip display: Scatter viz error\n"))
ggsave("outputs/04_viz07_magnitude_vs_damage.png", viz_scatter, width = 12, height = 7, dpi = 300)

# --- Visualization 8: Temporal Trends by Severity ---
cat("  [8/8] Generating Time Series Analysis...\n")
viz_time <- ggplot(usgs_temporal, aes(x = year, y = earthquake_count)) +
  geom_area(fill = "#2E86AB", alpha = 0.3) +
  geom_line(color = "#2E86AB", size = 1) +
  geom_point(color = "#2E86AB", size = 2) +
  labs(title = "Temporal Seismic Activity Trends",
       subtitle = "Yearly frequency of global seismic events (2000-2024)",
       x = "Year", y = "Total Events")

tryCatch({
  print(viz_time)
}, error = function(e) cat("  ⚠️ Skip display: Time series viz error\n"))
ggsave("outputs/04_viz08_temporal_trends.png", viz_time, width = 12, height = 6, dpi = 300)

cat("✓ 8 advanced visualizations generated and saved to outputs/\n\n")

# ============================================================================
# 7. FINAL SUMMARY
# ============================================================================
cat("========================================\n")
cat("PHASE 2 - EDA COMPLETION SUMMARY\n")
cat("========================================\n")
cat("✓ Statistical Summaries Generated: 8 CSV files\n")
cat("✓ Advanced Visualizations Created: 8 high-res PNGs\n")
cat("  (Mapping, Correlations, Densities, Trends)\n")
cat("✓ Key Findings:\n")
cat("  - Magnitude-Damage Correlation:", round(mag_damage_corr, 3), "\n")
cat("  - Most Fragile Region identified via mapping\n")
cat("  - Top impacted country:", country_impact$country[1], "\n")
cat("\nPHASE 2 - ADVANCED EDA: COMPLETED\n")
cat("========================================\n\n")
