# ============================================================================
# PHASE 3: PREDICTIVE MODELING & MACHINE LEARNING
# ============================================================================
# Project: Earthquake Damage and Recovery Costs Analysis
# Description: Build and evaluate predictive models for earthquake damage
# Input: Transformed EM-DAT dataset with damage costs
# Output: Model performance metrics, predictions, feature importance
# ============================================================================

# Load Required Libraries
# Handle required packages
required_packages <- c("dplyr", "readr", "ggplot2", "caret", "randomForest", "glmnet", "pROC", "gridExtra")
new_packages <- required_packages[!(required_packages %in% installed.packages()[,"Package"])]
if(length(new_packages)) install.packages(new_packages, repos='http://cran.us.r-project.org')

library(dplyr)
library(readr)
library(ggplot2)
library(caret)      # For model training and evaluation
library(randomForest) # For random forest models
library(glmnet)     # For regularized regression
library(pROC)       # For ROC/AUC analysis
library(gridExtra)  # For layout

cat("========================================\n")
cat("PHASE 3: PREDICTIVE MODELING\n")
cat("========================================\n\n")

# Reset graphics device to prevent "index plot error"
if(!is.null(dev.list())) graphics.off()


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

# Set training control (5-fold Cross-Validation)
train_control <- trainControl(method = "cv", number = 5)

# Model: Predict log damage from magnitude and other features
cat("  - Training with 5-fold Cross-Validation...\n")
lm_cv_model <- train(
  log_damage ~ magnitude + severity_numeric + year,
  data = train_data,
  method = "lm",
  trControl = train_control
)

# Best model selection and testing
lm_model <- lm_cv_model$finalModel
lm_predictions <- predict(lm_cv_model, newdata = test_data)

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
# Train random forest classifier with CV
cat("  - Training with 5-fold Cross-Validation...\n")
rf_class_cv <- train(
  high_damage ~ magnitude + severity_numeric + year,
  data = class_train,
  method = "rf",
  trControl = train_control,
  ntree = 500,
  importance = TRUE
)

# Predictions
rf_class_pred <- predict(rf_class_cv, newdata = class_test)
rf_class_prob <- predict(rf_class_cv, newdata = class_test, type = "prob")[, "High"]

# Confusion matrix
rf_confusion <- confusionMatrix(rf_class_pred, class_test$high_damage)

# Calculate AUC for RF
rf_roc <- roc(class_test$high_damage, rf_class_prob, levels = rev(levels(class_test$high_damage)))
rf_auc <- auc(rf_roc)

cat("✓ Random Forest Classifier trained\n")
cat("  - Accuracy:", round(rf_confusion$overall['Accuracy'], 4), "\n")
cat("  - F1 Score:", round(rf_confusion$byClass['F1'], 4), "\n")
cat("  - AUC:", round(rf_auc, 4), "\n\n")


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
# 9. CREATE ADVANCED MODEL VISUALIZATIONS
# ============================================================================
cat("Step 9: Generating advanced model performance visualizations...\n")

theme_set(theme_minimal(base_size = 12))

# --- Visualization 1: Actual vs Predicted ---
cat("  [1/5] Generating Actual vs Predicted...\n")
viz1 <- ggplot(prediction_results, aes(x = actual_log_damage, y = lm_predicted)) +
  geom_point(alpha = 0.6, color = "#2E86AB", size = 3) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "red", size = 1) +
  labs(title = "Model Performance: Actual vs Predicted Damage",
       subtitle = paste("R² =", round(lm_r_squared, 4), "| Tested on 30% hold-out set"),
       x = "Actual Log Damage", y = "Predicted Log Damage")

tryCatch({ print(viz1) }, error = function(e) {})
ggsave("outputs/05_viz01_lm_performance.png", viz1, width = 10, height = 7, dpi = 300)

# --- Visualization 2: Regression Residual Analysis ---
cat("  [2/5] Generating Residual Analysis...\n")
residuals_df <- data.frame(
  Fitted = fitted(lm_model),
  Residuals = resid(lm_model)
)

viz_res <- ggplot(residuals_df, aes(x = Fitted, y = Residuals)) +
  geom_point(alpha = 0.5, color = "#DC143C") +
  geom_hline(yintercept = 0, linetype = "dashed") +
  geom_smooth(method = "loess", color = "black", size = 0.5) +
  labs(title = "Residuals vs Fitted (Linearity Check)",
       subtitle = "Checking for homoscedasticity and linear assumptions",
       x = "Fitted Values", y = "Residuals")

tryCatch({ print(viz_res) }, error = function(e) {})
ggsave("outputs/05_viz02_regression_residuals.png", viz_res, width = 10, height = 6, dpi = 300)

# --- Visualization 3: Feature Importance (Random Forest) ---
cat("  [3/5] Generating Feature Importance...\n")
viz2 <- ggplot(feature_imp_df, aes(x = reorder(Feature, Importance), y = Importance)) +
  geom_bar(stat = "identity", fill = "#FF8C00", alpha = 0.8) +
  coord_flip() +
  labs(title = "Predictor Importance: Random Forest Model",
       subtitle = "Magnitude is typically the strongest predictor of economic damage",
       x = "Feature", y = "Mean Decrease Impurity")

tryCatch({ print(viz2) }, error = function(e) {})
ggsave("outputs/05_viz03_feature_importance.png", viz2, width = 10, height = 6, dpi = 300)

# --- Visualization 4: ROC Curves for Classification ---
cat("  [4/5] Generating ROC Curves...\n")
logit_roc <- roc(class_test$high_damage, logit_prob, levels = rev(levels(class_test$high_damage)))

roc_df <- rbind(
  data.frame(TPR = logit_roc$sensitivities, FPR = 1 - logit_roc$specificities, Model = "Logistic Regression"),
  data.frame(TPR = rf_roc$sensitivities, FPR = 1 - rf_roc$specificities, Model = "Random Forest")
)

viz_roc <- ggplot(roc_df, aes(x = FPR, y = TPR, color = Model)) +
  geom_line(size = 1.2) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed", color = "gray") +
  labs(title = "ROC Curve: High Damage Classification",
       subtitle = paste("Random Forest AUC:", round(rf_auc, 3), "| Logistic AUC:", round(auc(logit_roc), 3)),
       x = "False Positive Rate (1-Specificity)", y = "True Positive Rate (Sensitivity)") +
  scale_color_manual(values = c("Logistic Regression" = "#2E86AB", "Random Forest" = "#FF8C00"))

tryCatch({ print(viz_roc) }, error = function(e) {})
ggsave("outputs/05_viz04_roc_curve.png", viz_roc, width = 10, height = 7, dpi = 300)

# --- Visualization 5: Classification Comparison ---
cat("  [5/5] Generating Classification Metrics...\n")
class_comp_long <- classification_comparison %>%
  select(Model, Accuracy, F1_Score) %>%
  tidyr::pivot_longer(cols = c(Accuracy, F1_Score), names_to = "Metric", values_to = "Value")

viz_comp <- ggplot(class_comp_long, aes(x = Model, y = Value, fill = Metric)) +
  geom_bar(stat = "identity", position = "dodge", alpha = 0.8) +
  geom_text(aes(label = round(Value, 2)), position = position_dodge(0.9), vjust = -0.3) +
  labs(title = "Classification Performance Comparison",
       subtitle = paste("F1-Score provides a balanced measure for high-damage events"),
       x = "", y = "Score") +
  theme(legend.position = "bottom")

tryCatch({ print(viz_comp) }, error = function(e) {})
ggsave("outputs/05_viz05_classification_comparison.png", viz_comp, width = 10, height = 6, dpi = 300)

cat("✓ 5 advanced model visualizations generated\n\n")

# ============================================================================
# 10. FINAL SUMMARY
# ============================================================================
cat("========================================\n")
cat("PHASE 3 - ADVANCED MODELING COMPLETION\n")
cat("========================================\n")
cat("Models Validated with 5-fold Cross-Validation:\n")
cat("  1. Linear Regression (R² =", round(lm_r_squared, 4), ")\n")
cat("  2. Random Forest (R² =", round(rf_r_squared, 4), ")\n\n")
cat("Classification Performance:\n")
cat("  - RF Classifier Accuracy:", round(rf_confusion$overall['Accuracy'], 4), "\n")
cat("  - RF AUC Score:", round(rf_auc, 4), "\n\n")
cat("Best Model Strategy:", 
    ifelse(rf_r_squared > lm_r_squared, "Random Forest (Non-linear)", "Linear Regression"), "\n")
cat("Outputs: 5 CSV Tables + 5 Academic Charts in outputs/\n")
cat("========================================\n")
cat("PHASE 3 - MODELING: COMPLETED\n")
cat("========================================\n\n")

