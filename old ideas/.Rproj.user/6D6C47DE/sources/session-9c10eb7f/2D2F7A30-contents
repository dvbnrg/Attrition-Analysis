library(tidyverse)
library(caret)     # createDataPartition, train, confusionMatrix
library(e1071)     # naiveBayes
library(patchwork) # side-by-side plots

# ---- 1. Load & engineer features ---------------------------------------

drop_cols <- c("ID", "EmployeeNumber", "EmployeeCount", "Over18", "StandardHours")

df <- read_csv("CaseStudy1-data.csv", show_col_types = FALSE) |>
  select(-any_of(drop_cols)) |>
  group_by(JobRole, JobLevel) |>
  mutate(pay_ratio = MonthlyIncome / median(MonthlyIncome)) |>
  ungroup() |>
  mutate(
    overtime     = as.integer(OverTime == "Yes"),
    single       = as.integer(MaritalStatus == "Single"),
    no_stock     = as.integer(StockOptionLevel == 0),
    travel_freq  = as.integer(BusinessTravel == "Travel_Frequently"),
    far_commute  = as.integer(DistanceFromHome >= 15),
    low_wlb      = as.integer(WorkLifeBalance <= 1),
    hopper       = as.integer(NumCompaniesWorked >= 4),
    young        = as.integer(Age < 30),
    level1       = as.integer(JobLevel == 1),
    promo_gap    = YearsSinceLastPromotion / (YearsAtCompany + 1),
    strain_count = overtime + travel_freq + far_commute + low_wlb + single
  )

base_rate <- mean(df$Attrition == "Yes")

# ---- 2. Modeling table (shared by both models) -------------------------

binary_flags     <- c("overtime", "no_stock", "low_wlb", "young", "level1")
continuous_feats <- c("Age")
knn_feats        <- c(binary_flags, continuous_feats)

model_df <- df |>
  select(all_of(knn_feats), JobRole, Attrition) |>
  mutate(
    JobRole   = as.factor(JobRole),
    Attrition = factor(Attrition, levels = c("Yes", "No"))
  ) |>
  drop_na()

# ---- 3. One stratified 70/30 split for both models ---------------------

set.seed(42)
idx   <- createDataPartition(model_df$Attrition, p = 0.7, list = FALSE)
train <- model_df[idx, ]
test  <- model_df[-idx, ]

# NB wants categorical flags as factors; kNN wants them numeric (for scaling)
nb_prep <- function(d) mutate(d, across(all_of(binary_flags), ~ factor(.x, levels = 0:1)))

# ---- 4. Fit models -----------------------------------------------------

# kNN: tuned for Sensitivity, numeric features only
set.seed(42)
knn_fit <- train(
  x          = train[knn_feats],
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

# Naive Bayes: factor flags + Age + JobRole
nb_fit <- naiveBayes(Attrition ~ ., data = nb_prep(train), laplace = 1)

probs <- list(
  kNN           = predict(knn_fit, test[knn_feats], type = "prob")$Yes,
  `Naive Bayes` = predict(nb_fit, nb_prep(test), type = "raw")[, "Yes"]
)

# ---- 5. Helpers --------------------------------------------------------

classify <- function(prob, th) {
  factor(ifelse(prob >= th, "Yes", "No"), levels = c("Yes", "No"))
}

metrics <- function(cm, model) {
  tibble(
    Model       = model,
    Accuracy    = unname(cm$overall["Accuracy"]),
    Sensitivity = unname(cm$byClass["Sensitivity"]),
    Specificity = unname(cm$byClass["Specificity"])
  )
}

sweep <- function(prob, model, ths = seq(0.05, round(base_rate, 2), by = 0.01)) {
  map_dfr(ths, \(th) {
    confusionMatrix(classify(prob, th), test$Attrition, positive = "Yes") |>
      metrics(model) |>
      mutate(Threshold = th, .after = Model)
  })
}

# Highest threshold that keeps Sensitivity >= target (maximizes Specificity)
pick_cutoff <- function(sw, min_sens = 0.60) {
  ok <- filter(sw, Sensitivity >= min_sens)
  if (nrow(ok) == 0) {
    warning(sprintf("%s: no threshold reaches %.0f%% sensitivity; using lowest",
                    sw$Model[1], 100 * min_sens))
    return(min(sw$Threshold))
  }
  max(ok$Threshold)
}

plot_cm <- function(cm, title) {
  m <- metrics(cm, title)
  as.data.frame(cm$table) |>
    group_by(Reference) |>
    mutate(pct = Freq / sum(Freq)) |>
    ungroup() |>
    ggplot(aes(Prediction, Reference, fill = pct)) +
    geom_tile() +
    geom_text(aes(label = Freq), size = 5) +
    scale_fill_gradient(low = "white", high = "steelblue", limits = c(0, 1)) +
    scale_y_discrete(limits = rev) +
    labs(
      title = title, x = "Predicted", y = "Actual", fill = "% of actual",
      caption = sprintf("Accuracy %.1f%%  |  Sensitivity %.1f%%  |  Specificity %.1f%%",
                        100 * m$Accuracy, 100 * m$Sensitivity, 100 * m$Specificity)
    ) +
    theme_minimal(base_size = 14)
}

# ---- 6. Threshold sweep & cutoff selection -----------------------------

sweeps  <- imap(probs, sweep)
walk(sweeps, \(s) print(s, n = Inf))

cutoffs <- map_dbl(sweeps, pick_cutoff)

# ---- 7. Final evaluation -----------------------------------------------

cms <- imap(probs, \(p, m) {
  confusionMatrix(classify(p, cutoffs[[m]]), test$Attrition, positive = "Yes")
})

comparison <- imap_dfr(cms, metrics) |>
  mutate(Cutoff = unname(cutoffs[Model]), .after = Model) |>
  mutate(across(c(Accuracy, Sensitivity, Specificity), ~ round(.x * 100, 1)))
comparison

# ---- 8. Plots ----------------------------------------------------------

plots <- imap(cms, \(cm, m) plot_cm(cm, sprintf("%s (Cutoff = %.2f)", m, cutoffs[[m]])))

ggsave("cm_knn.png", plots$kNN,           width = 6, height = 5, dpi = 300)
ggsave("cm_nb.png",  plots$`Naive Bayes`, width = 6, height = 5, dpi = 300)

p_both <- plots$kNN + plots$`Naive Bayes`
p_both
ggsave("cm_comparison.png", p_both, width = 12, height = 5, dpi = 300)