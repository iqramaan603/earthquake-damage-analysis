# ============================================================================
# PHASE 2: EXPLORATORY DATA ANALYSIS (EDA)
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Statistical analysis and visualization of earthquake data
# Input: Transformed USGS and EM-DAT datasets
# Output: Statistical summaries, visualizations, EDA report
# ============================================================================

# Load Required Libraries
library(dplyr)
library(readr)
library(ggplot2)
library(tidyr)
library(scales)
library(gridExtra)

cat("\n========================================\n")
cat("PHASE 2: EXPLORATORY DATA ANALYSIS\n")
cat("========================================\n\n")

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
# 6. CREATE VISUALIZATIONS
# ============================================================================
cat("Step 6: Generating visualizations...\n")

# Set visualization theme
theme_set(theme_minimal(base_size = 12))

# --- Visualization 1: USGS Severity Distribution ---
viz1 <- ggplot(usgs_severity_summary, aes(x = reorder(severity, -count), y = count, fill = severity)) +
  geom_bar(stat = "identity", alpha = 0.8) +
  geom_text(aes(label = paste0(count, "\n(", percentage, "%)")), 
            vjust = -0.5, size = 3.5) +
  scale_fill_manual(values = c("Minor" = "#90EE90", "Moderate" = "#FFD700", 
                                "Major" = "#FF8C00", "Catastrophic" = "#DC143C")) +
  labs(title = "USGS Earthquake Distribution by Severity (2000-2024)",
       subtitle = paste("Total:", format(nrow(usgs_data), big.mark = ","), "earthquakes"),
       x = "Severity Category", y = "Number of Earthquakes") +
  theme(legend.position = "none", plot.title = element_text(face = "bold"))

ggsave("outputs/04_viz_usgs_severity_distribution.png", viz1, width = 10, height = 6, dpi = 300)

# --- Visualization 2: Temporal Trends ---
viz2 <- ggplot(usgs_temporal, aes(x = year)) +
  geom_line(aes(y = earthquake_count, color = "Earthquake Count"), size = 1) +
  geom_point(aes(y = earthquake_count, color = "Earthquake Count"), size = 2) +
  scale_color_manual(values = c("Earthquake Count" = "#2E86AB")) +
  labs(title = "Global Earthquake Frequency Over Time (2000-2024)",
       x = "Year", y = "Number of Earthquakes", color = "") +
  theme(legend.position = "bottom", plot.title = element_text(face = "bold"))

ggsave("outputs/04_viz_temporal_trends.png", viz2, width = 12, height = 6, dpi = 300)

# --- Visualization 3: EM-DAT Damage by Severity ---
viz3 <- ggplot(emdat_severity_damage, aes(x = reorder(severity, -total_damage), 
                                           y = total_damage / 1e9, fill = severity)) +
  geom_bar(stat = "identity", alpha = 0.8) +
  geom_text(aes(label = paste0("$", round(total_damage/1e9, 1), "B")), 
            vjust = -0.5, size = 3.5) +
  scale_fill_manual(values = c("Minor" = "#90EE90", "Moderate" = "#FFD700", 
                                "Major" = "#FF8C00", "Catastrophic" = "#DC143C")) +
  labs(title = "Total Economic Damage by Earthquake Severity (2000-2024)",
       subtitle = paste("Total Damage:", format(sum(emdat_data$total_damage_usd)/1e9, digits = 3), "Billion USD"),
       x = "Severity Category", y = "Total Damage (Billion USD)") +
  theme(legend.position = "none", plot.title = element_text(face = "bold"))

ggsave("outputs/04_viz_damage_by_severity.png", viz3, width = 10, height = 6, dpi = 300)

# --- Visualization 4: Magnitude vs Damage Scatter Plot ---
viz4 <- ggplot(emdat_data, aes(x = magnitude, y = total_damage_usd / 1e9, color = severity)) +
  geom_point(alpha = 0.6, size = 3) +
  geom_smooth(method = "lm", se = TRUE, color = "black", linetype = "dashed", size = 0.8) +
  scale_color_manual(values = c("Minor" = "#90EE90", "Moderate" = "#FFD700", 
                                 "Major" = "#FF8C00", "Catastrophic" = "#DC143C")) +
  scale_y_log10(labels = dollar_format(prefix = "$", suffix = "B")) +
  labs(title = "Magnitude vs Economic Damage (Log Scale)",
       subtitle = paste("Correlation:", round(mag_damage_corr, 3)),
       x = "Earthquake Magnitude (Mw)", y = "Total Damage (Billion USD, log scale)",
       color = "Severity") +
  theme(legend.position = "right", plot.title = element_text(face = "bold"))

ggsave("outputs/04_viz_magnitude_vs_damage.png", viz4, width = 12, height = 7, dpi = 300)

# --- Visualization 5: Decade Analysis ---
viz5 <- ggplot(usgs_decade, aes(x = factor(decade))) +
  geom_bar(aes(y = earthquake_count, fill = "Total Earthquakes"), 
           stat = "identity", alpha = 0.7) +
  geom_line(aes(y = catastrophic_count * 50, group = 1, color = "Catastrophic (≥8.0)"), 
            size = 1.2) +
  geom_point(aes(y = catastrophic_count * 50, color = "Catastrophic (≥8.0)"), 
             size = 3) +
  scale_y_continuous(sec.axis = sec_axis(~./50, name = "Catastrophic Earthquakes")) +
  scale_fill_manual(values = c("Total Earthquakes" = "#6BAED6")) +
  scale_color_manual(values = c("Catastrophic (≥8.0)" = "#DC143C")) +
  labs(title = "Earthquake Trends by Decade (2000-2024)",
       x = "Decade", y = "Total Earthquakes", fill = "", color = "") +
  theme(legend.position = "bottom", plot.title = element_text(face = "bold"))

ggsave("outputs/04_viz_decade_trends.png", viz5, width = 12, height = 6, dpi = 300)

cat("✓ 5 visualizations generated and saved\n\n")

# ============================================================================
# 7. FINAL SUMMARY
# ============================================================================
cat("========================================\n")
cat("PHASE 2 - EDA COMPLETION SUMMARY\n")
cat("========================================\n")
cat("✓ Statistical Summaries: 8 CSV files\n")
cat("✓ Visualizations: 5 PNG files\n")
cat("✓ Key Finding: Magnitude-Damage correlation =", round(mag_damage_corr, 3), "\n")
cat("✓ Top Damaging Event:", emdat_top10$country[1], "(",emdat_top10$year[1],")\n")
cat("\nOutputs saved in: outputs/\n")
cat("========================================\n")
cat("PHASE 2 - EDA: COMPLETED\n")
cat("========================================\n\n")
