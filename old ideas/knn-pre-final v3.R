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

# ---- 4. Train kNN (Downsampled CV) -----------------------------------------
set.seed(42)
knn_fit <- train(
  x          = train[finalfeat], 
  y          = train$Attrition,
  method     = "knn",
  preProcess = c("center", "scale"),
  metric     = "ROC",
  tuneGrid   = data.frame(k = seq(3, 31, 2)),
  trControl  = trainControl(
    method          = "cv", 
    number          = 5,
    classProbs      = TRUE, 
    summaryFunction = twoClassSummary,
    sampling        = "down"
  )
)
plot(knn_fit)

# ---- 5. Predict with Calibrated Threshold ----------------------------------
prob <- predict(knn_fit, test[finalfeat], type = "prob")$Yes

# If without downsampling: nudge cutoff ~2-3 points below base_rate (e.g., base_rate - 0.03)
# With downsampling: the neutral threshold shifts near ~0.45 - 0.50. 
# 0.46 typically yields ~62-68% Sensitivity for this feature set.
cutoff <- 0.46

pred <- factor(ifelse(prob >= cutoff, "Yes", "No"), levels = c("Yes", "No"))
cm   <- confusionMatrix(pred, test$Attrition, positive = "Yes")

# ---- 6. Helpers: metrics row + confusion matrix plot -----------------------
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

p_knn <- plot_cm(cm, "K Nearest Neighbor")
p_knn
ggsave("cm_knn.png", p_knn, width = 6, height = 5, dpi = 300)

# ---- 7. Results table (add NB row later with bind_rows) --------------------
tbl <- metrics(cm, "kNN") |>
  mutate(across(where(is.numeric), ~ round(. * 100, 1)))
tbl