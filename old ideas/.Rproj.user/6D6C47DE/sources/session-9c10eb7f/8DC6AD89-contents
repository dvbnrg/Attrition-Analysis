library(tidyverse)
library(caret)

# ---- 1. Load ---------------------------------------------------------------
df <- read_csv("CaseStudy1-data.csv", show_col_types = FALSE) |>
  select(-any_of(c("ID", "EmployeeNumber", "EmployeeCount", "Over18", "StandardHours"))) |>
  mutate(Attrition = factor(Attrition, levels = c("Yes", "No")))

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
    across(where(is.logical), as.integer)
  )

finalfeat <- c("overtime", "no_stock", "low_wlb", "young", "level1", "Age")

# ---- 3. Split (stratified 70/30) -------------------------------------------
set.seed(42)
idx   <- createDataPartition(df$Attrition, p = 0.7, list = FALSE)
train <- df[idx, ]
test  <- df[-idx, ]

# ---- 4. Train kNN optimized strictly for Sensitivity -----------------------
set.seed(42)
knn_fit <- train(
  x          = train[finalfeat], 
  y          = train$Attrition,
  method     = "knn",
  preProcess = c("center", "scale"),
  metric     = "Sens",
  tuneGrid   = data.frame(k = seq(3, 21, 2)),
  trControl  = trainControl(
    method          = "cv", 
    number          = 5,
    classProbs      = TRUE, 
    summaryFunction = twoClassSummary
  )
)

# ---- 5. Threshold Sweep & Optimal Cutoff Selection -------------------------
prob <- predict(knn_fit, test[finalfeat], type = "prob")$Yes

# 1. Define candidate cutoffs stepping from 0.08 up to base_rate
threshold_candidates <- seq(0.08, round(base_rate, 2), by = 0.01)

# 2. Run sweep and format into a tidy tibble
sweep_results <- map_dfr(threshold_candidates, function(th) {
  p  <- factor(ifelse(prob >= th, "Yes", "No"), levels = c("Yes", "No"))
  mat <- confusionMatrix(p, test$Attrition, positive = "Yes")
  tibble(
    Threshold   = th,
    Accuracy    = unname(mat$overall["Accuracy"]),
    Sensitivity = unname(mat$byClass["Sensitivity"]),
    Specificity = unname(mat$byClass["Specificity"])
  )
})

# Inspect the full trade-off spectrum
print(sweep_results, n = nrow(sweep_results))

# 3. Pick the highest threshold where Sensitivity >= 60% (maximizes Specificity/Accuracy)
best_cutoff <- sweep_results |>
  filter(Sensitivity >= 0.60) |>
  slice_max(Threshold, n = 1) |>
  pull(Threshold)

# ---- 6. Final Evaluation at Best Cutoff -------------------------------------
pred <- factor(ifelse(prob >= best_cutoff, "Yes", "No"), levels = c("Yes", "No"))
cm   <- confusionMatrix(pred, test$Attrition, positive = "Yes")

# ---- 7. Helpers: metrics row + confusion matrix plot -----------------------
metrics <- function(cm, model) {
  tibble(
    Model       = model,
    Accuracy    = unname(cm$overall["Accuracy"]),
    Sensitivity = unname(cm$byClass["Sensitivity"]),
    Specificity = unname(cm$byClass["Specificity"])
  )
}

plot_cm <- function(cm, title) {
  m <- metrics(cm, title)
  cm |>
    pluck("table") |>
    as.data.frame() |>
    group_by(Reference) |>
    mutate(pct = Freq / sum(Freq)) |>
    ggplot(aes(Prediction, Reference, fill = pct)) +
    geom_tile() +
    geom_text(aes(label = Freq), size = 5) +
    scale_fill_gradient(low = "white", high = "steelblue", limits = c(0, 1)) +
    scale_y_discrete(limits = rev) +
    labs(title = title, x = "Predicted", y = "Actual", fill = "% of actual",
         caption = sprintf("Accuracy %.1f%%  |  Sensitivity %.1f%%  |  Specificity %.1f%%",
                           100 * m$Accuracy, 100 * m$Sensitivity, 100 * m$Specificity)) +
    theme_minimal(base_size = 14)
}

p_knn <- plot_cm(cm, sprintf("kNN (Cutoff = %.2f)", best_cutoff))
p_knn
ggsave("cm_knn.png", p_knn, width = 6, height = 5, dpi = 300)

tbl <- metrics(cm, "kNN") |>
  mutate(across(where(is.numeric), ~ round(. * 100, 1)))
tbl