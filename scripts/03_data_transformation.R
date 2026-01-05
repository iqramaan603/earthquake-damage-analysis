# ============================================================================
# PHASE 1: DATA TRANSFORMATION SCRIPT
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Transform and enrich data with analytical metrics
# Input: Cleaned USGS and EM-DAT datasets
# Output: Transformed datasets with severity categories and analytical metrics
# ============================================================================

# Load Required Libraries
library(dplyr)
library(readr)

cat("\n========================================\n")
cat("PHASE 1: DATA TRANSFORMATION - STARTING\n")
cat("========================================\n\n")

# ============================================================================
# 1. LOAD CLEANED DATA
# ============================================================================
cat("Step 1: Loading cleaned datasets...\n")

usgs_clean <- read_csv("data/processed/usgs_cleaned.csv", show_col_types = FALSE)
emdat_clean <- read_csv("data/processed/emdat_cleaned.csv", show_col_types = FALSE)

cat("✓ USGS cleaned data loaded:", nrow(usgs_clean), "records\n")
cat("✓ EM-DAT cleaned data loaded:", nrow(emdat_clean), "records\n")

# ============================================================================
# 2. SEVERITY CATEGORIZATION FUNCTION
# ============================================================================
# Classify earthquakes based on moment magnitude (Mw)
# Categories based on USGS earthquake severity classification

categorize_severity <- function(magnitude) {
  case_when(
    magnitude >= 8.0 ~ "Catastrophic",  # Great earthquake
    magnitude >= 7.0 ~ "Major",         # Major earthquake
    magnitude >= 6.0 ~ "Moderate",      # Strong earthquake
    TRUE ~ "Minor"                      # Light to moderate
  )
}

# ============================================================================
# 3. TRANSFORM USGS DATA
# ============================================================================
cat("\nStep 2: Transforming USGS Earthquake Data...\n")

usgs_transformed <- usgs_clean %>%
  mutate(
    # Severity classification
    severity = categorize_severity(mag),
    severity = factor(severity, levels = c("Minor", "Moderate", "Major", "Catastrophic")),
    
    # Temporal groupings
    decade = floor(year / 10) * 10,
    
    # Depth categorization (shallow, intermediate, deep)
    depth_category = case_when(
      depth < 70 ~ "Shallow",
      depth < 300 ~ "Intermediate",
      TRUE ~ "Deep"
    ),
    
    # Magnitude bins for analysis
    mag_bin = cut(mag, 
                  breaks = c(0, 4, 5, 6, 7, 8, 10),
                  labels = c("<4.0", "4.0-4.9", "5.0-5.9", "6.0-6.9", "7.0-7.9", "≥8.0"),
                  include.lowest = TRUE)
  )

# Generate severity distribution statistics
usgs_severity_dist <- usgs_transformed %>%
  group_by(severity) %>%
  summarise(
    count = n(),
    percent = round(n() / nrow(usgs_transformed) * 100, 2),
    avg_magnitude = round(mean(mag, na.rm = TRUE), 2),
    avg_depth = round(mean(depth, na.rm = TRUE), 1)
  )

cat("  ✓ Severity distribution:\n")
for(i in 1:nrow(usgs_severity_dist)) {
  cat("    -", usgs_severity_dist$severity[i], ":", 
      usgs_severity_dist$count[i], "events (",
      usgs_severity_dist$percent[i], "%)\n")
}

# ============================================================================
# 4. TRANSFORM EM-DAT DATA
# ============================================================================
cat("\nStep 3: Transforming EM-DAT Damage Data...\n")

emdat_transformed <- emdat_clean %>%
  mutate(
    # Severity classification
    severity = categorize_severity(magnitude),
    severity = factor(severity, levels = c("Minor", "Moderate", "Major", "Catastrophic")),
    
    # Temporal groupings
    decade = floor(year / 10) * 10,
    
    # Analytical metrics
    cost_per_magnitude = total_damage_usd / magnitude,
    
    # Damage per affected person (if affected data available)
    damage_per_affected = ifelse(!is.na(total_affected) & total_affected > 0,
                                  total_damage_usd / total_affected,
                                  NA),
    
    # Log transformation for modeling
    log_damage = log10(total_damage_usd + 1),
    
    # Damage severity categories (based on USD)
    damage_category = case_when(
      total_damage_usd < 1000000 ~ "Low (<$1M)",
      total_damage_usd < 100000000 ~ "Moderate ($1M-$100M)",
      total_damage_usd < 1000000000 ~ "High ($100M-$1B)",
      TRUE ~ "Catastrophic (>$1B)"
    ),
    damage_category = factor(damage_category, 
                            levels = c("Low (<$1M)", "Moderate ($1M-$100M)", 
                                     "High ($100M-$1B)", "Catastrophic (>$1B)"))
  )

# Generate severity and damage statistics
emdat_severity_dist <- emdat_transformed %>%
  group_by(severity) %>%
  summarise(
    count = n(),
    percent = round(n() / nrow(emdat_transformed) * 100, 2),
    avg_damage = round(mean(total_damage_usd, na.rm = TRUE)),
    total_damage = sum(total_damage_usd, na.rm = TRUE)
  )

cat("  ✓ Damage by severity:\n")
for(i in 1:nrow(emdat_severity_dist)) {
  cat("    -", emdat_severity_dist$severity[i], ":", 
      emdat_severity_dist$count[i], "events, Avg damage: $",
      format(emdat_severity_dist$avg_damage[i], big.mark = ",", scientific = FALSE), "\n")
}

# ============================================================================
# 5. SAVE TRANSFORMED DATASETS
# ============================================================================
cat("\nStep 4: Saving transformed datasets...\n")

write_csv(usgs_transformed, "data/processed/usgs_transformed.csv")
write_csv(emdat_transformed, "data/processed/emdat_transformed.csv")

cat("✓ USGS transformed data saved to: data/processed/usgs_transformed.csv\n")
cat("✓ EM-DAT transformed data saved to: data/processed/emdat_transformed.csv\n")

# ============================================================================
# 6. GENERATE TRANSFORMATION SUMMARY
# ============================================================================
cat("\nStep 5: Generating transformation summary...\n")

transformation_summary <- data.frame(
  Dataset = c("USGS Earthquake Catalog", "EM-DAT Disaster Database"),
  Records_Transformed = c(nrow(usgs_transformed), nrow(emdat_transformed)),
  Features_Added = c(
    length(setdiff(names(usgs_transformed), names(usgs_clean))),
    length(setdiff(names(emdat_transformed), names(emdat_clean)))
  ),
  Severity_Categories = c(
    length(unique(usgs_transformed$severity)),
    length(unique(emdat_transformed$severity))
  ),
  Transformation_Date = as.character(Sys.Date())
)

# Save severity distributions and summary
write_csv(usgs_severity_dist, "outputs/03_usgs_severity_distribution.csv")
write_csv(emdat_severity_dist, "outputs/03_emdat_severity_distribution.csv")
write_csv(transformation_summary, "outputs/03_transformation_summary.csv")

cat("✓ Severity distributions saved to outputs/\n")
cat("✓ Transformation summary saved to: outputs/03_transformation_summary.csv\n")

# ============================================================================
# 7. FINAL VALIDATION
# ============================================================================
cat("\nStep 6: Running transformation validation...\n")

validation_checks <- list(
  USGS_severity_assigned = sum(is.na(usgs_transformed$severity)) == 0,
  USGS_decade_assigned = sum(is.na(usgs_transformed$decade)) == 0,
  EMDAT_severity_assigned = sum(is.na(emdat_transformed$severity)) == 0,
  EMDAT_cost_per_mag_calculated = sum(!is.na(emdat_transformed$cost_per_magnitude)) > 0,
  EMDAT_log_damage_calculated = sum(!is.na(emdat_transformed$log_damage)) > 0
)

all_passed <- all(unlist(validation_checks))

for(check_name in names(validation_checks)) {
  status <- ifelse(validation_checks[[check_name]], "✓ PASS", "✗ FAIL")
  cat("  ", status, "-", check_name, "\n")
}

# ============================================================================
# 8. FINAL SUMMARY
# ============================================================================
cat("\n========================================\n")
cat("DATA TRANSFORMATION SUMMARY\n")
cat("========================================\n")
cat("✓ USGS Records Transformed:", nrow(usgs_transformed), "\n")
cat("✓ EM-DAT Records Transformed:", nrow(emdat_transformed), "\n")
cat("✓ Severity Categories Created: 4 (Minor, Moderate, Major, Catastrophic)\n")
cat("✓ Analytical Metrics Added: YES\n")
cat("✓ All Validation Checks:", ifelse(all_passed, "PASSED", "FAILED"), "\n")
cat("\n========================================\n")
cat("PHASE 1 - DATA TRANSFORMATION: COMPLETED\n")
cat("========================================\n\n")