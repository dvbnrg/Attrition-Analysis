library(tidyverse)
library(e1071)     # naiveBayes
library(caret)     # createDataPartition, confusionMatrix
library(patchwork) # side-by-side plots

set.seed(42)

# ---- 1. Load and engineer features -------------------------------------

drop_cols <- c("ID", "EmployeeNumber", "EmployeeCount", "Over18", "StandardHours")

df <- read_csv("CaseStudy1-data.csv", show_col_types = FALSE) |>
  select(-any_of(drop_cols)) |>
  group_by(JobRole, JobLevel) |>
  mutate(pay_ratio = MonthlyIncome / median(MonthlyIncome)) |>  # pay vs. peers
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

base_rate <- mean(df$Attrition == "Yes")  # used as the decision threshold
glimpse(df)

# ---- 2. Build the modeling table ---------------------------------------

# flags   <- c("overtime", "single", "no_stock", "travel_freq", "far_commute",
#              "low_wlb", "hopper", "young", "level1")

# flags   <- c("overtime", "no_stock", "low_wlb", "young", "level1", "Age")
# 
# model_df <- df |>
#   select(all_of(c(flags)), JobRole, Attrition) |>
#   mutate(
#     across(all_of(flags), as.factor),
#     JobRole   = as.factor(JobRole),
#     Attrition = factor(Attrition, levels = c("Yes", "No"))  # "Yes" first, same as kNN
#   ) |>
#   drop_na()

# 

binary_flags <- c("overtime", "no_stock", "low_wlb", "young", "level1")
continuous_feats <- c("Age")

model_df <- df |>
  select(all_of(c(binary_flags, continuous_feats)), JobRole, Attrition) |>
  mutate(
    across(all_of(binary_flags), as.factor),
    JobRole   = as.factor(JobRole),
    Attrition = factor(Attrition, levels = c("Yes", "No"))
    # Notice: continuous_feats ('Age') remains integer/numeric
  ) |>
  drop_na()

# ---- 3. Split, fit, predict --------------------------------------------

idx   <- createDataPartition(model_df$Attrition, p = 0.7, list = FALSE)  # stratified
train <- model_df[idx, ]
test  <- model_df[-idx, ]

nb   <- naiveBayes(Attrition ~ ., data = train, laplace = 1)
prob <- predict(nb, test, type = "raw")[, "Yes"]
pred <- factor(ifelse(prob >= base_rate, "Yes", "No"), levels = c("Yes", "No"))

cm_nb <- confusionMatrix(pred, test$Attrition, positive = "Yes")
cm_nb

# ---- 4. Plot ------------------------------------------------------------

plot_cm <- function(cm, title) {
  d <- as.data.frame(cm$table) |>
    group_by(Reference) |>
    mutate(pct = Freq / sum(Freq)) |>
    ungroup()
  
  ggplot(d, aes(Prediction, Reference, fill = pct)) +
    geom_tile() +
    geom_text(aes(label = Freq), size = 5) +
    scale_fill_gradient(low = "white", high = "steelblue", limits = c(0, 1)) +
    scale_y_discrete(limits = rev) +
    labs(
      title = title, x = "Predicted", y = "Actual", fill = "% of actual",
      caption = sprintf(
        "Accuracy %.1f%%  |  Sensitivity %.1f%%  |  Specificity %.1f%%",
        100 * cm$overall["Accuracy"],
        100 * cm$byClass["Sensitivity"],
        100 * cm$byClass["Specificity"]
      )
    ) +
    theme_minimal(base_size = 14)
}

p_nb <- plot_cm(cm_nb, "Naive Bayes")
p_nb
ggsave("cm_nb.png", p_nb, width = 6, height = 5, dpi = 300)

# Side by side with kNN (needs `cm_knn` from your kNN script; it was `cm` before)
# p_knn <- plot_cm(cm_knn, "kNN")
# p_knn + p_nb