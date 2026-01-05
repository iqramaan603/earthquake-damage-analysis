# ============================================================================
# PHASE 3: PREDICTIVE MODELING & MACHINE LEARNING
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Build and evaluate predictive models for earthquake damage
# Input: Transformed EM-DAT dataset with damage costs
# Output: Model performance metrics, predictions, feature importance
# ============================================================================

# Load Required Libraries
library(dplyr)
library(readr)
library(ggplot2)
library(caret)      # For model training and evaluation
library(randomForest) # For random forest models
library(glmnet)     # For regularized regression

cat("\n========================================\n")
cat("PHASE 3: PREDICTIVE MODELING\n")
cat("========================================\n\n")

# Set seed for reproducibility
set.seed(2026)

# ============================================================================
# 1. LOAD AND PREPARE DATA
# ============================================================================
cat("Step 1: Loading and preparing modeling dataset...\n")

emdat_data <- read_csv("data/processed/emdat_transformed.csv", show_col_types = FALSE)

# Prepare modeling dataset - remove rows with missing crucial values
modeling_data <- emdat_data %>%
  filter(
    !is.na(magnitude),
    !is.na(total_damage_usd),
    !is.na(log_damage)
  ) %>%
  mutate(
    # Convert severity to numeric for some models
    severity_numeric = case_when(
      severity == "Minor" ~ 1,
      severity == "Moderate" ~ 2,
      severity == "Major" ~ 3,
      severity == "Catastrophic" ~ 4
    ),
    # Binary classification: High damage (>$100M) vs Low damage
    high_damage = ifelse(total_damage_usd > 100000000, "High", "Low"),
    high_damage = factor(high_damage, levels = c("Low", "High"))
  )

cat("✓ Modeling dataset prepared:", nrow(modeling_data), "records\n")
cat("  - High damage events:", sum(modeling_data$high_damage == "High"), "\n")
cat("  - Low damage events:", sum(modeling_data$high_damage == "Low"), "\n\n")

# ============================================================================
# 2. TRAIN-TEST SPLIT
# ============================================================================
cat("Step 2: Splitting data into training and testing sets...\n")

# Create 70-30 train-test split
train_index <- createDataPartition(modeling_data$log_damage, p = 0.7, list = FALSE)
train_data <- modeling_data[train_index, ]
test_data <- modeling_data[-train_index, ]

cat("✓ Training set:", nrow(train_data), "records\n")
cat("✓ Testing set:", nrow(test_data), "records\n\n")

# ============================================================================
# 3. MODEL 1: LINEAR REGRESSION FOR DAMAGE PREDICTION
# ============================================================================
cat("Step 3: Building Linear Regression model for damage prediction...\n")

# Model: Predict log damage from magnitude and other features
lm_model <- lm(log_damage ~ magnitude + severity_numeric + year, data = train_data)

# Predictions on test set
lm_predictions <- predict(lm_model, newdata = test_data)

# Calculate performance metrics
lm_rmse <- sqrt(mean((lm_predictions - test_data$log_damage)^2))
lm_mae <- mean(abs(lm_predictions - test_data$log_damage))
lm_r_squared <- summary(lm_model)$r.squared

cat("✓ Linear Regression Model trained\n")
cat("  - R-squared:", round(lm_r_squared, 4), "\n")
cat("  - RMSE:", round(lm_rmse, 4), "\n")
cat("  - MAE:", round(lm_mae, 4), "\n\n")

# ============================================================================
# 4. MODEL 2: RANDOM FOREST FOR DAMAGE PREDICTION
# ============================================================================
cat("Step 4: Building Random Forest model for damage prediction...\n")

# Prepare features for random forest
rf_train <- train_data %>%
  select(magnitude, severity_numeric, year, log_damage) %>%
  filter(complete.cases(.))

rf_test <- test_data %>%
  select(magnitude, severity_numeric, year, log_damage) %>%
  filter(complete.cases(.))

# Train random forest
rf_model <- randomForest(
  log_damage ~ magnitude + severity_numeric + year,
  data = rf_train,
  ntree = 500,
  importance = TRUE
)

# Predictions
rf_predictions <- predict(rf_model, newdata = rf_test)

# Calculate performance metrics
rf_rmse <- sqrt(mean((rf_predictions - rf_test$log_damage)^2))
rf_mae <- mean(abs(rf_predictions - rf_test$log_damage))
rf_r_squared <- cor(rf_predictions, rf_test$log_damage)^2

cat("✓ Random Forest Model trained\n")
cat("  - R-squared:", round(rf_r_squared, 4), "\n")
cat("  - RMSE:", round(rf_rmse, 4), "\n")
cat("  - MAE:", round(rf_mae, 4), "\n\n")

# Feature importance
feature_importance <- importance(rf_model)
feature_imp_df <- data.frame(
  Feature = rownames(feature_importance),
  Importance = feature_importance[, 1]
) %>%
  arrange(desc(Importance))

# ============================================================================
# 5. MODEL 3: LOGISTIC REGRESSION FOR HIGH DAMAGE CLASSIFICATION
# ============================================================================
cat("Step 5: Building Logistic Regression for damage classification...\n")

# Prepare classification dataset
class_train <- train_data %>%
  select(magnitude, severity_numeric, year, high_damage) %>%
  filter(complete.cases(.))

class_test <- test_data %>%
  select(magnitude, severity_numeric, year, high_damage) %>%
  filter(complete.cases(.))

# Train logistic regression
logit_model <- glm(
  high_damage ~ magnitude + severity_numeric + year,
  data = class_train,
  family = binomial(link = "logit")
)

# Predictions
logit_prob <- predict(logit_model, newdata = class_test, type = "response")
logit_pred <- ifelse(logit_prob > 0.5, "High", "Low")
logit_pred <- factor(logit_pred, levels = c("Low", "High"))

# Confusion matrix
confusion_mat <- confusionMatrix(logit_pred, class_test$high_damage)

cat("✓ Logistic Regression Model trained\n")
cat("  - Accuracy:", round(confusion_mat$overall['Accuracy'], 4), "\n")
cat("  - Precision:", round(confusion_mat$byClass['Precision'], 4), "\n")
cat("  - Recall:", round(confusion_mat$byClass['Recall'], 4), "\n\n")

# ============================================================================
# 6. MODEL 4: RANDOM FOREST CLASSIFIER
# ============================================================================
cat("Step 6: Building Random Forest classifier...\n")

# Train random forest classifier
rf_class_model <- randomForest(
  high_damage ~ magnitude + severity_numeric + year,
  data = class_train,
  ntree = 500,
  importance = TRUE
)

# Predictions
rf_class_pred <- predict(rf_class_model, newdata = class_test)

# Confusion matrix
rf_confusion <- confusionMatrix(rf_class_pred, class_test$high_damage)

cat("✓ Random Forest Classifier trained\n")
cat("  - Accuracy:", round(rf_confusion$overall['Accuracy'], 4), "\n")
cat("  - Precision:", round(rf_confusion$byClass['Precision'], 4), "\n")
cat("  - Recall:", round(rf_confusion$byClass['Recall'], 4), "\n\n")

# ============================================================================
# 7. MODEL COMPARISON & EVALUATION
# ============================================================================
cat("Step 7: Comparing model performance...\n")

# Regression models comparison
regression_comparison <- data.frame(
  Model = c("Linear Regression", "Random Forest Regression"),
  R_Squared = c(round(lm_r_squared, 4), round(rf_r_squared, 4)),
  RMSE = c(round(lm_rmse, 4), round(rf_rmse, 4)),
  MAE = c(round(lm_mae, 4), round(rf_mae, 4))
)

# Classification models comparison
classification_comparison <- data.frame(
  Model = c("Logistic Regression", "Random Forest Classifier"),
  Accuracy = c(
    round(confusion_mat$overall['Accuracy'], 4),
    round(rf_confusion$overall['Accuracy'], 4)
  ),
  Precision = c(
    round(confusion_mat$byClass['Precision'], 4),
    round(rf_confusion$byClass['Precision'], 4)
  ),
  Recall = c(
    round(confusion_mat$byClass['Recall'], 4),
    round(rf_confusion$byClass['Recall'], 4)
  ),
  F1_Score = c(
    round(confusion_mat$byClass['F1'], 4),
    round(rf_confusion$byClass['F1'], 4)
  )
)

# ============================================================================
# 8. SAVE MODEL RESULTS
# ============================================================================
cat("Step 8: Saving model results and predictions...\n")

# Save model comparison tables
write_csv(regression_comparison, "outputs/05_regression_model_comparison.csv")
write_csv(classification_comparison, "outputs/05_classification_model_comparison.csv")
write_csv(feature_imp_df, "outputs/05_feature_importance.csv")

# Save predictions for analysis
prediction_results <- data.frame(
  actual_log_damage = test_data$log_damage[1:length(lm_predictions)],
  lm_predicted = lm_predictions,
  rf_predicted = rf_predictions[1:length(lm_predictions)],
  actual_damage_usd = test_data$total_damage_usd[1:length(lm_predictions)],
  magnitude = test_data$magnitude[1:length(lm_predictions)]
)

write_csv(prediction_results, "outputs/05_damage_predictions.csv")

# Save classification results
classification_results <- data.frame(
  actual_class = class_test$high_damage,
  logit_predicted = logit_pred,
  rf_predicted = rf_class_pred,
  logit_probability = logit_prob,
  magnitude = class_test$magnitude
)

write_csv(classification_results, "outputs/05_classification_predictions.csv")

cat("✓ Model results saved to outputs/\n\n")

# ============================================================================
# 9. CREATE MODEL VISUALIZATIONS
# ============================================================================
cat("Step 9: Generating model performance visualizations...\n")

theme_set(theme_minimal(base_size = 12))

# --- Visualization 1: Actual vs Predicted (Linear Regression) ---
viz1 <- ggplot(prediction_results, aes(x = actual_log_damage, y = lm_predicted)) +
  geom_point(alpha = 0.6, color = "#2E86AB", size = 3) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "red", size = 1) +
  labs(title = "Linear Regression: Actual vs Predicted Damage (Log Scale)",
       subtitle = paste("R² =", round(lm_r_squared, 4), "| RMSE =", round(lm_rmse, 4)),
       x = "Actual Log Damage", y = "Predicted Log Damage") +
  theme(plot.title = element_text(face = "bold"))

ggsave("outputs/05_viz_lm_actual_vs_predicted.png", viz1, width = 10, height = 7, dpi = 300)

# --- Visualization 2: Feature Importance ---
viz2 <- ggplot(feature_imp_df, aes(x = reorder(Feature, Importance), y = Importance)) +
  geom_bar(stat = "identity", fill = "#FF8C00", alpha = 0.8) +
  coord_flip() +
  labs(title = "Feature Importance in Random Forest Model",
       subtitle = "Higher values indicate greater predictive power",
       x = "Feature", y = "Importance Score") +
  theme(plot.title = element_text(face = "bold"))

ggsave("outputs/05_viz_feature_importance.png", viz2, width = 10, height = 6, dpi = 300)

# --- Visualization 3: Classification Confusion Matrix ---
confusion_df <- as.data.frame(rf_confusion$table)
viz3 <- ggplot(confusion_df, aes(x = Reference, y = Prediction, fill = Freq)) +
  geom_tile(color = "white") +
  geom_text(aes(label = Freq), size = 8, fontface = "bold") +
  scale_fill_gradient(low = "#FFFFFF", high = "#2E86AB") +
  labs(title = "Random Forest Classifier - Confusion Matrix",
       subtitle = paste("Accuracy:", round(rf_confusion$overall['Accuracy'], 4)),
       x = "Actual Class", y = "Predicted Class") +
  theme(plot.title = element_text(face = "bold"), legend.position = "right")

ggsave("outputs/05_viz_confusion_matrix.png", viz3, width = 8, height = 6, dpi = 300)

# --- Visualization 4: Model Comparison ---
reg_comp_long <- regression_comparison %>%
  select(Model, R_Squared, RMSE) %>%
  tidyr::pivot_longer(cols = c(R_Squared, RMSE), names_to = "Metric", values_to = "Value")

viz4 <- ggplot(reg_comp_long, aes(x = Model, y = Value, fill = Metric)) +
  geom_bar(stat = "identity", position = "dodge", alpha = 0.8) +
  facet_wrap(~Metric, scales = "free_y") +
  scale_fill_manual(values = c("R_Squared" = "#2E86AB", "RMSE" = "#DC143C")) +
  labs(title = "Regression Models Performance Comparison",
       x = "", y = "Metric Value") +
  theme(plot.title = element_text(face = "bold"), legend.position = "none",
        axis.text.x = element_text(angle = 15, hjust = 1))

ggsave("outputs/05_viz_model_comparison.png", viz4, width = 12, height = 6, dpi = 300)

cat("✓ 4 model visualizations generated\n\n")

# ============================================================================
# 10. FINAL SUMMARY
# ============================================================================
cat("========================================\n")
cat("PHASE 3 - MODELING COMPLETION SUMMARY\n")
cat("========================================\n")
cat("Models Trained:\n")
cat("  1. Linear Regression (R² =", round(lm_r_squared, 4), ")\n")
cat("  2. Random Forest Regression (R² =", round(rf_r_squared, 4), ")\n")
cat("  3. Logistic Regression (Acc =", round(confusion_mat$overall['Accuracy'], 4), ")\n")
cat("  4. RF Classifier (Acc =", round(rf_confusion$overall['Accuracy'], 4), ")\n\n")
cat("Best Regression Model:", 
    ifelse(rf_r_squared > lm_r_squared, "Random Forest", "Linear Regression"), "\n")
cat("Best Classification Model:", 
    ifelse(rf_confusion$overall['Accuracy'] > confusion_mat$overall['Accuracy'], 
           "Random Forest", "Logistic Regression"), "\n\n")
cat("Outputs: 5 CSV files + 4 visualizations\n")
cat("========================================\n")
cat("PHASE 3 - MODELING: COMPLETED\n")
cat("========================================\n\n")
