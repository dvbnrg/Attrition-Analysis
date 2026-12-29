library(e1071)
library(caret)

# Load the data

csv <- "CaseStudy1-data.csv"   # keep this file next to the Rmd

raw <- read_csv(csv, show_col_types = FALSE)
df <- raw %>%
  select(-any_of(c("ID", "EmployeeNumber", "EmployeeCount", "Over18", "StandardHours"))) %>%
  mutate(y = as.integer(Attrition == "Yes"))
base_rate <- mean(df$y)

# Clean the data and load into data frame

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

# Double check the data
glimpse(df)

library(tidyverse)  # you're using read_csv/dplyr, so make sure this is loaded

set.seed(42)

# Pick features: engineered flags + a few raw drivers
features <- c("overtime","single","no_stock","travel_freq","far_commute",
              "low_wlb","hopper","young","level1","strain_count",
              "pay_ratio","promo_gap","Age","MonthlyIncome",
              "JobSatisfaction","YearsAtCompany","JobRole")

model_df <- df %>%
  select(all_of(features), Attrition) %>%
  mutate(
    across(c(overtime,single,no_stock,travel_freq,far_commute,
             low_wlb,hopper,young,level1), as.factor),
    JobRole   = as.factor(JobRole),
    Attrition = factor(Attrition, levels = c("No","Yes"))
  ) %>%
  drop_na()

# Stratified 70/30 split
idx   <- createDataPartition(model_df$Attrition, p = 0.7, list = FALSE)
train <- model_df[idx, ]
test  <- model_df[-idx, ]

# Fit
nb <- naiveBayes(Attrition ~ ., data = train, laplace = 1)

# Predict
prob <- predict(nb, test, type = "raw")[, "Yes"]
pred <- factor(ifelse(prob >= 0.5, "Yes", "No"), levels = c("No","Yes"))

confusionMatrix(pred, test$Attrition, positive = "Yes")

# Match kNN: same threshold and same level order (Yes, No)
pred_nb <- factor(ifelse(prob >= base_rate, "Yes", "No"), levels = c("Yes", "No"))
ref_nb  <- factor(test$Attrition, levels = c("Yes", "No"))

cm_nb <- confusionMatrix(pred_nb, ref_nb, positive = "Yes")

# Reusable plot: takes a confusionMatrix object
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
      caption = sprintf("Accuracy %.1f%%  |  Sensitivity %.1f%%  |  Specificity %.1f%%",
                        100 * cm$overall["Accuracy"],
                        100 * cm$byClass["Sensitivity"],
                        100 * cm$byClass["Specificity"])
    ) +
    theme_minimal(base_size = 14)
}

p_nb <- plot_cm(cm_nb, "Naive Bayes")
p_nb
ggsave("cm_nb.png", p_nb, width = 6, height = 5, dpi = 300)

# Side by side (reuse for kNN: p_knn <- plot_cm(cm, "kNN"))
library(patchwork)
p_knn <- plot_cm(cm, "kNN")
p_knn + p_nb