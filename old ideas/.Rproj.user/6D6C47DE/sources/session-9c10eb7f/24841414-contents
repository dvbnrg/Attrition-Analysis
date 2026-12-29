# install.packages(c("readr", "dplyr", "tidyr", "ggplot2", "patchwork", "forcats", "broom", "scales"))
library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(patchwork)
library(forcats)
library(broom)

# ---- Read in data ----
fritolaydf <- read_csv("CaseStudy1-data.csv")

drop_cols <- intersect(c("ID", "EmployeeNumber", "EmployeeCount", "Over18", "StandardHours"),
                       names(fritolaydf))
df <- fritolaydf %>%
  select(-all_of(drop_cols)) %>%
  mutate(Attrition   = factor(Attrition, levels = c("No", "Yes")),
         Attrition01 = as.integer(Attrition == "Yes"))

base_rate <- mean(df$Attrition01)
round(100 * base_rate, 1)  # expect ~16%

# ---- Helpers ----
rate_tbl <- function(data, ...) {
  data %>%
    group_by(...) %>%
    summarise(n = n(), rate = mean(Attrition01), .groups = "drop")
}

# Attrition rate by one variable, optionally split by a second. Dashed line = company base rate.
plot_rate <- function(tbl, x, grp = NULL, title = NULL) {
  dodge <- position_dodge(width = 0.8)
  p <- if (is.null(grp)) {
    ggplot(tbl, aes(x = factor(.data[[x]]), y = rate)) +
      geom_col(fill = "#E45756", width = 0.7, position = dodge)
  } else {
    ggplot(tbl, aes(x = factor(.data[[x]]), y = rate, fill = factor(.data[[grp]]))) +
      geom_col(width = 0.7, position = dodge) +
      scale_fill_brewer(palette = "Set2", name = grp)
  }
  p +
    geom_hline(yintercept = base_rate, linetype = "dashed") +
    geom_text(aes(label = paste0("n=", n)), position = dodge, vjust = -0.3, size = 3) +
    scale_y_continuous(labels = scales::percent, expand = expansion(mult = c(0, 0.15))) +
    labs(x = x, y = "Attrition rate", title = title) +
    theme_minimal()
}

# ---- Derived features ----
df <- df %>%
  group_by(JobRole, JobLevel) %>%
  mutate(pay_ratio = MonthlyIncome / median(MonthlyIncome)) %>%   # pay vs peers in same role + level
  ungroup() %>%
  group_by(PerformanceRating) %>%
  mutate(hike_tier = ifelse(PercentSalaryHike <= median(PercentSalaryHike),
                            "Below-median raise", "Above-median raise")) %>%
  ungroup()

# Pay vs what experience + role + level would predict (negative residual = underpaid for experience)
exp_model <- lm(log(MonthlyIncome) ~ JobLevel + JobRole + TotalWorkingYears, data = df)
df$pay_resid <- resid(exp_model)

df <- df %>%
  mutate(
    low_pay   = ifelse(pay_ratio < 0.85, "Paid <85% of peers", "Paid >=85% of peers"),
    pay_tier  = cut(pay_resid, quantile(pay_resid, 0:4 / 4), include.lowest = TRUE,
                    labels = c("Most underpaid", "Q2", "Q3", "Most overpaid")),
    tenure_bin = cut(YearsAtCompany, c(-1, 1, 2, 4, 6, 9, Inf),
                     labels = c("0-1", "2", "3-4", "5-6", "7-9", "10+")),
    mgr_bin    = cut(YearsWithCurrManager, c(-1, 0, 1, 3, 6, Inf),
                     labels = c("0", "1", "2-3", "4-6", "7+")),
    mgr_new    = YearsWithCurrManager <= 1,
    role_bin   = cut(YearsInCurrentRole, c(-1, 1, 3, 6, Inf),
                     labels = c("0-1", "2-3", "4-6", "7+")),
    promo_gap  = ifelse(YearsSinceLastPromotion >= 3, "3+ yrs since promo", "<3 yrs since promo"),
    stuck      = YearsSinceLastPromotion >= 3 & YearsInCurrentRole >= 4,
    hopper     = ifelse(NumCompaniesWorked >= 4, "4+ prior employers", "<4 prior employers"),
    age_band   = cut(Age, c(0, 29, 39, 49, Inf), labels = c("<30", "30s", "40s", "50+")),
    # Strain index: count of stress factors per person (0-5)
    strain_count = (BusinessTravel == "Travel_Frequently") +
      (OverTime == "Yes") +
      (WorkLifeBalance <= 2) +
      (DistanceFromHome >= 15) +
      (MaritalStatus == "Single")
  )

# ---- H1: Compounding strain (overtime + travel + commute + low WLB + single) ----
# Question: does attrition climb with the NUMBER of strain factors?
t_strain <- rate_tbl(df, strain_count)
t_strain
plot_rate(t_strain, "strain_count", title = "H1: Attrition by number of strain factors")

# Trend test: each extra strain factor multiplies the odds by...
tidy(glm(Attrition01 ~ strain_count, data = df, family = binomial), exponentiate = TRUE)

# ---- H2: Overtime x low pay ----
t_ot_pay <- rate_tbl(df, OverTime, low_pay)
t_ot_pay
plot_rate(t_ot_pay, "OverTime", "low_pay", "H2: Overtime x pay vs peers")

# ---- H3: Underpaid for experience ----
t_resid <- rate_tbl(df, pay_tier)
t_resid
plot_rate(t_resid, "pay_tier", title = "H3: Attrition by pay vs experience-adjusted expectation")

# ---- H4: Low raise despite high performance ----
t_hike <- rate_tbl(df, PerformanceRating, hike_tier)
t_hike
plot_rate(t_hike, "PerformanceRating", "hike_tier", "H4: Performance x raise size")

# ---- H5: Tenure spikes (early fit problem vs stalled mid-career) ----
t_tenure <- rate_tbl(df, tenure_bin)
t_tenure
plot_rate(t_tenure, "tenure_bin", title = "H5: Attrition by years at company")

# ---- H6: New manager effect ----
t_mgr <- rate_tbl(df, mgr_bin)
t_mgr
p6a <- plot_rate(t_mgr, "mgr_bin", title = "H6: Years with current manager")
# Does it matter beyond tenure? Compare new-manager effect within tenure bands
t_mgr_ten <- rate_tbl(df, tenure_bin, mgr_new)
p6b <- plot_rate(t_mgr_ten, "tenure_bin", "mgr_new", "H6b: New manager within tenure bands")
p6a / p6b

# ---- H7: Stuck in role (long time in role + no promotion) ----
t_stuck <- rate_tbl(df, role_bin, promo_gap)
t_stuck
plot_rate(t_stuck, "role_bin", "promo_gap", "H7: Years in role x time since promotion")

# ---- H8: Role-specific drivers (does the overtime effect hold inside each role?) ----
role_ot <- df %>%
  group_by(JobRole) %>%
  summarise(
    n = n(),
    rate_OT   = mean(Attrition01[OverTime == "Yes"]),
    rate_noOT = mean(Attrition01[OverTime == "No"]),
    p_value   = tryCatch(fisher.test(table(OverTime, Attrition))$p.value,
                         error = function(e) NA_real_),
    .groups = "drop"
  ) %>%
  mutate(gap = rate_OT - rate_noOT) %>%
  arrange(desc(gap))
role_ot

# Same idea for pay: does low pay vs peers matter equally in every role?
role_pay <- df %>%
  group_by(JobRole) %>%
  summarise(n = n(),
            rate_low_pay  = mean(Attrition01[pay_ratio < 0.85]),
            rate_fair_pay = mean(Attrition01[pay_ratio >= 0.85]),
            .groups = "drop") %>%
  mutate(gap = rate_low_pay - rate_fair_pay) %>%
  arrange(desc(gap))
role_pay

# ---- H9: Satisfaction mismatch (satisfied people who leave anyway) ----
# If outside pull drives them, they should look underpaid vs peers / experience.
satisfied <- df %>% filter(JobSatisfaction >= 3)
satisfied %>%
  group_by(Attrition) %>%
  summarise(n = n(),
            median_pay_ratio = median(pay_ratio),
            median_income    = median(MonthlyIncome),
            median_hike      = median(PercentSalaryHike),
            median_pay_resid = median(pay_resid),
            .groups = "drop")
wilcox.test(pay_ratio ~ Attrition, data = satisfied)$p.value

# ---- H10: Job-hopper habit (control for age) ----
t_hop <- rate_tbl(df, age_band, hopper)
t_hop
plot_rate(t_hop, "age_band", "hopper", "H10: Age x job-hopping history")

# ---- H11: Training ----
t_train <- rate_tbl(df, TrainingTimesLastYear)
t_train
plot_rate(t_train, "TrainingTimesLastYear", title = "H11: Attrition by training sessions last year")

# ---- Combined model: do the interactions hold up together? ----
fit <- glm(Attrition01 ~ OverTime * low_pay + OverTime * BusinessTravel +
             pay_resid + mgr_new + stuck + hopper + YearsAtCompany + JobLevel,
           data = df, family = binomial)

tidy(fit, exponentiate = TRUE, conf.int = TRUE) %>%
  filter(term != "(Intercept)") %>%
  arrange(p.value)

# ---- Stratified 5-fold CV: sensitivity matters more than accuracy at ~16% attrition ----
set.seed(123)
df$fold <- NA_integer_
for (cls in c(0, 1)) {
  idx <- which(df$Attrition01 == cls)
  df$fold[idx] <- sample(rep(1:5, length.out = length(idx)))
}

cv <- bind_rows(lapply(1:5, function(k) {
  train <- df %>% filter(fold != k)
  test  <- df %>% filter(fold == k)
  m <- glm(formula(fit), data = train, family = binomial)
  pred <- as.integer(predict(m, test, type = "response") >= base_rate)  # threshold = base rate
  tibble(fold = k,
         sensitivity = sum(pred == 1 & test$Attrition01 == 1) / sum(test$Attrition01 == 1),
         specificity = sum(pred == 0 & test$Attrition01 == 0) / sum(test$Attrition01 == 0))
}))
cv
colMeans(cv[, c("sensitivity", "specificity")])