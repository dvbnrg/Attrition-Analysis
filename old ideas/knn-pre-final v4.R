library(tidyverse)
library(caret)

# ---- 1. Load ---------------------------------------------------------------
df <- read_csv("CaseStudy1-data.csv", show_col_types = FALSE) |>
  # Drop these columns since they don't contribute anything to the attrition outcome
  select(-any_of(c("ID", "EmployeeNumber", "EmployeeCount", "Over18", "StandardHours"))) |>
  mutate(Attrition = factor(Attrition, levels = c("Yes", "No")))  # "Yes" first = positive class

base_rate <- mean(df$Attrition == "Yes")

# ---- 2. Features -----------------------------------------------------------
df <- df |>
  group_by(JobRole, JobLevel) |>
  mutate(pay_ratio = MonthlyIncome / median(MonthlyIncome)) |>
  ungroup() |>
  mutate(
    overtime     = OverTime == "Yes",
    single       = MaritalStatus == "Single",
    no_stock     = StockOptionLevel == 0,
    travel_freq  = BusinessTravel == "Travel_Frequently",
    far_commute  = DistanceFromHome >= 15,
    low_wlb      = WorkLifeBalance <= 1,
    hopper       = NumCompaniesWorked >= 4,
    young        = Age < 30,
    level1       = JobLevel == 1,
    promo_gap    = YearsSinceLastPromotion / (YearsAtCompany + 1),
    strain_count = overtime + travel_freq + far_commute + low_wlb + single,
    across(where(is.logical), as.integer)   # flags -> 0/1
  )

# All the variables!!!!
feat <- c("pay_ratio", "overtime", "single", "no_stock", "travel_freq",
          "far_commute", "low_wlb", "hopper", "young", "level1",
          "promo_gap", "strain_count", "Age", "MonthlyIncome",
          "YearsAtCompany", "TotalWorkingYears", "JobSatisfaction",
          "EnvironmentSatisfaction")

finalfeat <- c("overtime", "no_stock", "low_wlb", "young", "level1",
          "Age")

# ---- 3. Split (stratified 70/30) -------------------------------------------
set.seed(42)
idx   <- createDataPartition(df$Attrition, p = 0.7, list = FALSE)
train <- df[idx, ]
test  <- df[-idx, ]

# ---- 4. Train kNN ----------------------------------------------------------
set.seed(42)
knn_fit <- train(
  x          = train[finalfeat], 
  y          = train$Attrition,
  method     = "knn",
  preProcess = c("center", "scale"),
  metric     = "ROC",
  # Keep k odd and low to prevent neighborhood dilution
  tuneGrid   = data.frame(k = seq(3, 15, 2)),
  trControl  = trainControl(
    method          = "cv", 
    number          = 5,
    classProbs      = TRUE, 
    summaryFunction = twoClassSummary,
    savePredictions = "final"
  )
)

library(pROC)

# ---- 5. Determine Cutoff via Training CV Predictions -----------------------
# Pull cross-validated out-of-fold predictions from training
cv_preds <- knn_fit$pred

# Build ROC on CV predictions
roc_train <- roc(
  response  = cv_preds$obs, 
  predictor = cv_preds$Yes, 
  levels    = c("No", "Yes"), 
  direction = "<"
)

# Extract threshold that hits at least 62% sensitivity while maximizing specificity
coords_table <- coords(
  roc_train, 
  x         = "all", 
  ret       = c("threshold", "sensitivity", "specificity"),
  transpose = FALSE
)

optimal_cutoff <- coords_table |>
  filter(sensitivity >= 0.62) |>
  slice_max(specificity, n = 1, with_ties = FALSE) |>
  pull(threshold)

# ---- 6. Apply to Test Set --------------------------------------------------
prob_test <- predict(knn_fit, test[finalfeat], type = "prob")$Yes

pred <- factor(ifelse(prob_test >= optimal_cutoff, "Yes", "No"), levels = c("Yes", "No"))
cm   <- confusionMatrix(pred, test$Attrition, positive = "Yes")

# Verify
cm$byClass["Sensitivity"]
cm$byClass["Specificity"]

# ---- 7. Results table (add NB row later with bind_rows) --------------------
tbl <- metrics(cm, "kNN") |>
  mutate(across(where(is.numeric), ~ round(. * 100, 1)))
tbl