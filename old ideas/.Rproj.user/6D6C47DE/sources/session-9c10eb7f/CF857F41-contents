# =============================================================================
# K-Nearest Neighbors: "Do leavers look like each other?"
# Data: CaseStudy1-data.csv (870 employees, 140 leavers = 16.1%)
# Goal: sensitivity and specificity both >= 60% under stratified 5-fold CV
# =============================================================================
#
# WHICH HYPOTHESES FIT KNN (and which don't)
# -----------------------------------------------------------------------------
# KNN predicts by similarity: "this person resembles people who left." So it
# fits hypotheses about PROFILES / ARCHETYPES, not single-variable effects.
#
#  K1  Archetype hypothesis: leavers cluster into recognizable profiles
#      (single + entry level + young; overtime + no stock options).
#      -> KNN on the archetype features should beat chance by a wide margin.
#  K2  Compounding hypothesis: risk comes from several factors stacking, so
#      neighbors that match on MANY risk factors should leave more often.
#      -> KNN on the "strain" features (overtime, travel, distance, WLB, single).
#  K3  Early-tenure hypothesis: new hires who share a manager/role situation
#      leave together. -> KNN on tenure features (years at company / with manager).
#  K4  Noise-control hypothesis: pay-rate fields (Daily/Hourly/Monthly Rate) are
#      random. -> Adding them should HURT KNN (distance gets diluted).
#
#  Poor fits (use logistic regression instead): additive, one-factor-at-a-time
#  effects such as raise size, or anything where you need an odds ratio. KNN
#  gives no coefficients, and every extra useless feature dilutes the distance.
#
# HOW IT IS SET UP
# -----------------------------------------------------------------------------
#  * Features are scaled (KNN is distance-based; unscaled MonthlyIncome would
#    swamp everything).
#  * Categoricals become 0/1 dummies. Ordinal ratings stay numeric.
#  * Scaling is learned on the training fold only (no leakage).
#  * Prediction = share of the k neighbors who left; call "Yes" when that share
#    >= the base rate (16.1%). A 0.5 cutoff would almost never flag anyone.
#  * Neighbors are weighted by closeness-free majority (simple, explainable).
# =============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(class)      # knn()
  library(ggplot2)
})

set.seed(123)

# ---- 1. Load and clean -------------------------------------------------------
csv <- if (file.exists("CaseStudy1-data.csv")) "CaseStudy1-data.csv" else
  stop("Put CaseStudy1-data.csv in the working directory.")

raw <- read_csv(csv, show_col_types = FALSE)
df <- raw %>%
  select(-any_of(c("ID", "EmployeeNumber", "EmployeeCount", "Over18", "StandardHours"))) %>%
  mutate(y = as.integer(Attrition == "Yes"))
base_rate <- mean(df$y)

# ---- 2. Derived features (same definitions as the main analysis) -------------
df <- df %>%
  group_by(JobRole, JobLevel) %>%
  mutate(pay_ratio = MonthlyIncome / median(MonthlyIncome)) %>%
  ungroup() %>%
  mutate(
    overtime      = as.integer(OverTime == "Yes"),
    single        = as.integer(MaritalStatus == "Single"),
    no_stock      = as.integer(StockOptionLevel == 0),
    travel_freq   = as.integer(BusinessTravel == "Travel_Frequently"),
    far_commute   = as.integer(DistanceFromHome >= 15),
    low_wlb       = as.integer(WorkLifeBalance <= 1),
    hopper        = as.integer(NumCompaniesWorked >= 4),
    young         = as.integer(Age < 30),
    level1        = as.integer(JobLevel == 1),
    promo_gap     = YearsSinceLastPromotion / (YearsAtCompany + 1),
    strain_count  = overtime + travel_freq + far_commute + low_wlb + single
  )

# ---- 3. Feature sets, one per hypothesis ------------------------------------
feature_sets <- list(
  K1_archetype = c("single", "level1", "young", "overtime", "no_stock"),
  K2_strain    = c("overtime", "travel_freq", "far_commute", "low_wlb", "single"),
  K3_tenure    = c("YearsAtCompany", "YearsWithCurrManager", "YearsInCurrentRole",
                   "TotalWorkingYears", "Age"),
  K1K2_combined = c("single", "level1", "young", "overtime", "no_stock",
                    "travel_freq", "far_commute", "low_wlb", "hopper"),
  # K4: the combined set plus three fields that should be pure noise
  K4_with_noise = c("single", "level1", "young", "overtime", "no_stock",
                    "travel_freq", "far_commute", "low_wlb", "hopper",
                    "DailyRate", "HourlyRate", "MonthlyRate")
)

# ---- 4. Stratified CV helpers -----------------------------------------------
stratified_folds <- function(y, k = 5) {
  fold <- integer(length(y))
  for (cls in unique(y)) {
    idx <- which(y == cls)
    fold[idx] <- sample(rep_len(1:k, length(idx)))
  }
  fold
}

# Scale using training-fold mean/sd only
scale_with <- function(train, test) {
  mu <- colMeans(train); sdv <- apply(train, 2, sd); sdv[sdv == 0] <- 1
  list(train = scale(train, mu, sdv), test = scale(test, mu, sdv))
}

# Out-of-fold probability = share of k neighbors who left
cv_knn_prob <- function(X, y, k, folds, nfold = 5) {
  prob <- numeric(length(y))
  for (f in 1:nfold) {
    tr <- folds != f; te <- !tr
    s <- scale_with(X[tr, , drop = FALSE], X[te, , drop = FALSE])
    fit <- knn(s$train, s$test, cl = factor(y[tr], levels = c(0, 1)), k = k, prob = TRUE)
    p_win <- attr(fit, "prob")                       # share for the winning class
    prob[te] <- ifelse(fit == "1", p_win, 1 - p_win)  # convert to P(leave)
  }
  prob
}

sens_spec <- function(y, pred) {
  c(sens = sum(pred == 1 & y == 1) / sum(y == 1),
    spec = sum(pred == 0 & y == 0) / sum(y == 0))
}

# Repeat CV a few times so results are not a lucky split
run_cv <- function(features, k, reps = 5) {
  X <- as.matrix(df[, features])
  res <- t(sapply(1:reps, function(r) {
    folds <- stratified_folds(df$y)
    p <- cv_knn_prob(X, df$y, k, folds)
    sens_spec(df$y, as.integer(p >= base_rate))
  }))
  colMeans(res)
}

# ---- 5. Tune k for each hypothesis ------------------------------------------
k_grid <- c(5, 9, 15, 25, 35, 51)
results <- list()
for (nm in names(feature_sets)) {
  for (k in k_grid) {
    m <- run_cv(feature_sets[[nm]], k)
    results[[length(results) + 1]] <- data.frame(
      hypothesis = nm, k = k, sens = m["sens"], spec = m["spec"], row.names = NULL)
  }
}
results <- bind_rows(results) %>%
  mutate(both_ok = sens >= 0.60 & spec >= 0.60,
         balanced = (sens + spec) / 2)

cat("\n=== All results (threshold = base rate", round(base_rate, 3), ") ===\n")
print(results %>% mutate(across(c(sens, spec, balanced), ~ round(.x, 3))), row.names = FALSE)

best <- results %>% group_by(hypothesis) %>% slice_max(balanced, n = 1, with_ties = FALSE) %>%
  ungroup() %>% arrange(desc(balanced))
cat("\n=== Best k per hypothesis ===\n")
print(best %>% mutate(across(c(sens, spec, balanced), ~ round(.x, 3))))

# ---- 6. Plot: sensitivity/specificity by hypothesis (best k) -----------------
plot_df <- best %>%
  tidyr::pivot_longer(c(sens, spec), names_to = "metric", values_to = "value") %>%
  mutate(metric = ifelse(metric == "sens", "Sensitivity (leavers caught)",
                         "Specificity (stayers cleared)"),
         label = paste0(round(value * 100), "%"))

p <- ggplot(plot_df, aes(reorder(hypothesis, balanced), value, fill = metric)) +
  geom_col(position = position_dodge(width = 0.8), width = 0.7) +
  geom_label(aes(label = label, group = metric), position = position_dodge(width = 0.8),
             vjust = -0.2, size = 3, fill = "white", label.size = 0,
             label.padding = unit(0.12, "lines"), show.legend = FALSE) +
  geom_hline(yintercept = 0.6, linetype = "dashed") +
  scale_y_continuous(labels = scales::percent, limits = c(0, 1.05),
                     expand = expansion(mult = c(0, 0))) +
  scale_fill_manual(values = c("#4C78A8", "#E45756"), name = NULL) +
  labs(title = "Which hypotheses does KNN support?",
       subtitle = "Stratified 5-fold CV (repeated 5x), best k for each feature set. Dashed line = 60% target on both.",
       x = NULL, y = NULL) +
  theme_minimal() +
  theme(legend.position = "top", plot.subtitle = element_text(size = 8.5, color = "grey30"))
print(p)
ggsave("knn_hypotheses.png", p, width = 9, height = 5, dpi = 150)

# ---- 7. Does k matter? (best hypothesis only) -------------------------------
top <- best$hypothesis[1]
cat("\n=== k sensitivity for", top, "===\n")
print(results %>% filter(hypothesis == top) %>%
        mutate(across(c(sens, spec, balanced), ~ round(.x, 3))))

# ---- 8. Check the noise hypothesis (K4) -------------------------------------
cmp <- results %>%
  filter(hypothesis %in% c("K1K2_combined", "K4_with_noise")) %>%
  group_by(hypothesis) %>% slice_max(balanced, n = 1, with_ties = FALSE)
cat("\n=== Noise check: does adding rate fields hurt? ===\n")
print(cmp %>% mutate(across(c(sens, spec, balanced), ~ round(.x, 3))))