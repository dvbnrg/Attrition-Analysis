# install.packages(c("readr", "dplyr", "tidyr", "ggplot2", "patchwork", "forcats"))
library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(patchwork)
library(forcats)

# ---- Read in data and peek at it ----
fritolaydf <- read_csv("CaseStudy1-data.csv")
glimpse(fritolaydf)

# Drop constants / identifiers (zero signal), keep the rest
drop_cols <- intersect(c("ID", "EmployeeNumber", "EmployeeCount", "Over18"),
                       names(fritolaydf))
df <- fritolaydf %>%
  select(-all_of(drop_cols)) %>%
  mutate(Attrition = factor(Attrition, levels = c("No", "Yes")))

# Base rate sanity check (expect ~16.1%)
df %>% count(Attrition) %>% mutate(pct = round(100 * n / sum(n), 1))

# ---- Helpers ----
cols <- c(No = "#4C78A8", Yes = "#E45756")

# Attrition rate (% Yes) per category, with counts labeled
plot_rate <- function(data, var, title = NULL, flip = FALSE) {
  d <- data %>%
    group_by(.data[[var]]) %>%
    summarise(n = n(), rate = mean(Attrition == "Yes"), .groups = "drop") %>%
    mutate(grp = fct_reorder(as.character(.data[[var]]), rate, .desc = TRUE))
  # keep natural order for ordinal / numeric-coded variables
  if (is.numeric(data[[var]])) d$grp <- factor(d[[var]])
  p <- ggplot(d, aes(grp, rate)) +
    geom_col(fill = cols["Yes"]) +
    geom_hline(yintercept = mean(data$Attrition == "Yes"),
               linetype = "dashed") +
    geom_text(aes(label = paste0(round(rate * 100), "%\n(n=", n, ")")),
              vjust = -0.2, size = 3) +
    scale_y_continuous(labels = scales::percent,
                       expand = expansion(mult = c(0, 0.25))) +
    labs(title = title %||% paste(var, "vs Attrition"),
         x = var, y = "Attrition rate",
         caption = "Dashed line = overall base rate") +
    theme_minimal()
  if (flip) p <- p + coord_flip()
  p
}

# Distribution of a numeric variable split by Attrition (box + violin)
plot_num <- function(data, var, title = NULL) {
  ggplot(data, aes(Attrition, .data[[var]], fill = Attrition)) +
    geom_violin(alpha = 0.4, color = NA) +
    geom_boxplot(width = 0.25, outlier.alpha = 0.3) +
    scale_fill_manual(values = cols) +
    labs(title = title %||% var, x = NULL, y = var) +
    theme_minimal() +
    theme(legend.position = "none")
}

# Many numeric variables at once, faceted
plot_num_facets <- function(data, vars, title) {
  data %>%
    select(Attrition, all_of(vars)) %>%
    pivot_longer(-Attrition, names_to = "variable", values_to = "value") %>%
    ggplot(aes(Attrition, value, fill = Attrition)) +
    geom_boxplot(outlier.alpha = 0.3) +
    scale_fill_manual(values = cols) +
    facet_wrap(~variable, scales = "free_y") +
    labs(title = title, x = NULL, y = NULL) +
    theme_minimal() +
    theme(legend.position = "none")
}

# Many ordinal (1-4) variables: attrition rate by level, faceted
plot_rate_facets <- function(data, vars, title) {
  data %>%
    select(Attrition, all_of(vars)) %>%
    pivot_longer(-Attrition, names_to = "variable", values_to = "level") %>%
    group_by(variable, level) %>%
    summarise(rate = mean(Attrition == "Yes"), n = n(), .groups = "drop") %>%
    ggplot(aes(factor(level), rate)) +
    geom_col(fill = cols["Yes"]) +
    geom_text(aes(label = paste0(round(rate * 100), "%")), vjust = -0.3, size = 3) +
    scale_y_continuous(labels = scales::percent,
                       expand = expansion(mult = c(0, 0.2))) +
    facet_wrap(~variable) +
    labs(title = title, x = "Level", y = "Attrition rate") +
    theme_minimal()
}

# Chi-square + Cramer's V for a categorical predictor
chi_test <- function(data, var) {
  tab <- table(data[[var]], data$Attrition)
  ct <- suppressWarnings(chisq.test(tab))
  v <- sqrt(unname(ct$statistic) / (sum(tab) * (min(dim(tab)) - 1)))
  tibble(variable = var, p_value = ct$p.value, cramers_v = round(v, 3))
}

# ---- Plots ----

# Department vs Attrition
plot_rate(df, "Department")

# Age vs Attrition
plot_num(df, "Age")
ggplot(df, aes(Age, fill = Attrition)) +
  geom_density(alpha = 0.5) +
  scale_fill_manual(values = cols) +
  labs(title = "Age density by Attrition") +
  theme_minimal()

# Education vs Attrition
plot_rate(df, "Education")

# Education Field vs Attrition
plot_rate(df, "EducationField", flip = TRUE)

# Percent Salary Hike vs Attrition
plot_num(df, "PercentSalaryHike")

# Standard Hours vs Attrition
# StandardHours is constant (80) -> zero variance, nothing to plot.
n_distinct(df$StandardHours)  # expect 1; skip it in models

# Stock Option Level + Percent Salary Hike + Monthly Income vs Attrition
p_stock  <- plot_rate(df, "StockOptionLevel")
p_hike   <- plot_num(df, "PercentSalaryHike")
p_income <- plot_num(df, "MonthlyIncome")
p_stock | (p_hike / p_income)

# Stock options x income: does equity hold back lower earners?
df %>%
  mutate(income_tier = ntile(MonthlyIncome, 3),
         income_tier = factor(income_tier, labels = c("Low", "Mid", "High")),
         StockOptionLevel = factor(StockOptionLevel)) %>%
  group_by(income_tier, StockOptionLevel) %>%
  summarise(rate = mean(Attrition == "Yes"), n = n(), .groups = "drop") %>%
  ggplot(aes(StockOptionLevel, rate, fill = income_tier)) +
  geom_col(position = "dodge") +
  scale_y_continuous(labels = scales::percent) +
  labs(title = "Attrition by stock option level and income tier",
       y = "Attrition rate", fill = "Income tier") +
  theme_minimal()

# WorkLife Balance vs Attrition
plot_rate(df, "WorkLifeBalance")

# Overtime vs Attrition
plot_rate(df, "OverTime")

# MonthlyIncome, HourlyRate, DailyRate, MonthlyRate, PercentSalaryHike vs Attrition
# (expect only MonthlyIncome to show separation; the rates are likely noise)
plot_num_facets(df,
                c("MonthlyIncome", "HourlyRate", "DailyRate",
                  "MonthlyRate", "PercentSalaryHike"),
                "Pay fields vs Attrition")

# JobSatisfaction, EnvironmentSatisfaction, RelationshipSatisfaction, WorkLifeBalance
plot_rate_facets(df,
                 c("JobSatisfaction", "EnvironmentSatisfaction",
                   "RelationshipSatisfaction", "WorkLifeBalance"),
                 "Satisfaction scores vs Attrition")

# TotalWorkingYears, YearsAtCompany, YearsInCurrentRole,
# YearsSinceLastPromotion, YearsWithCurrManager vs Attrition
plot_num_facets(df,
                c("TotalWorkingYears", "YearsAtCompany", "YearsInCurrentRole",
                  "YearsSinceLastPromotion", "YearsWithCurrManager"),
                "Tenure variables vs Attrition")

# JobRole, Department, and JobLevel vs Attrition
p_role  <- plot_rate(df, "JobRole", flip = TRUE)
p_dept  <- plot_rate(df, "Department")
p_level <- plot_rate(df, "JobLevel")
p_role | (p_dept / p_level)

# DistanceFromHome vs Attrition
plot_num(df, "DistanceFromHome")
df %>%
  mutate(dist_bin = cut(DistanceFromHome, c(0, 5, 10, 20, Inf),
                        labels = c("1-5", "6-10", "11-20", "21+"))) %>%
  plot_rate("dist_bin", "Distance from home (binned) vs Attrition")

# Years Since Last Promotion vs Attrition
plot_num(df, "YearsSinceLastPromotion")
df %>%
  mutate(promo_bin = cut(YearsSinceLastPromotion, c(-1, 0, 2, 5, Inf),
                         labels = c("0", "1-2", "3-5", "6+"))) %>%
  plot_rate("promo_bin", "Years since last promotion (binned) vs Attrition")

# ---- Quick significance scan for the categorical predictors ----
cat_vars <- c("Department", "EducationField", "Education", "WorkLifeBalance",
              "OverTime", "StockOptionLevel", "JobRole", "JobLevel",
              "JobSatisfaction", "EnvironmentSatisfaction",
              "RelationshipSatisfaction", "MaritalStatus", "BusinessTravel")
cat_vars <- intersect(cat_vars, names(df))
bind_rows(lapply(cat_vars, function(v) chi_test(df, v))) %>%
  arrange(p_value)

# Numeric predictors: Wilcoxon + median by group
num_vars <- c("Age", "MonthlyIncome", "HourlyRate", "DailyRate", "MonthlyRate",
              "PercentSalaryHike", "DistanceFromHome", "TotalWorkingYears",
              "YearsAtCompany", "YearsInCurrentRole",
              "YearsSinceLastPromotion", "YearsWithCurrManager")
bind_rows(lapply(num_vars, function(v) {
  tibble(variable = v,
         median_no  = median(df[[v]][df$Attrition == "No"]),
         median_yes = median(df[[v]][df$Attrition == "Yes"]),
         p_value = wilcox.test(df[[v]] ~ df$Attrition)$p.value)
})) %>% arrange(p_value)