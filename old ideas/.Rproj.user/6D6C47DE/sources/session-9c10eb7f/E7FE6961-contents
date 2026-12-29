library(class)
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

# Pick the features
feat <- c("pay_ratio", "overtime", "single", "no_stock", "travel_freq",
          "far_commute", "low_wlb", "hopper", "young", "level1",
          "promo_gap", "strain_count", "Age", "MonthlyIncome",
          "YearsAtCompany", "TotalWorkingYears", "JobSatisfaction",
          "EnvironmentSatisfaction")

knn_df <- df %>%
  select(all_of(feat), Attrition) %>%
  mutate(Attrition = factor(Attrition, levels = c("Yes", "No")))

# Training Index
set.seed(42)
splitPerc = .7
trainIdx <- sample(seq_len(nrow(knn_df)), round(splitPerc * nrow(knn_df)))
train <- knn_df[trainIdx, ]
test  <- knn_df[-trainIdx, ]

# Preprocess
pp <- preProcess(train[, feat], method = c("center", "scale"))
train_s <- predict(pp, train[, feat])
test_s  <- predict(pp, test[, feat])

# Tune K with Cross Validation
ctrl <- trainControl(method = "cv", number = 5,
                     classProbs = TRUE,
                     summaryFunction = twoClassSummary)

set.seed(42)
knn_fit <- train(x = train_s, y = train$Attrition,
                 method = "knn",
                 trControl = ctrl,
                 tuneGrid = data.frame(k = seq(3, 31, 2)),
                 metric = "ROC")

knn_fit
plot(knn_fit)

# Evaluate with the split out test set
pred_cls <- predict(knn_fit, test_s)
confusionMatrix(pred_cls, test$Attrition, positive = "Yes")

# Adjust Threshold
prob <- predict(knn_fit, test_s, type = "prob")[, "Yes"]
pred_t <- factor(ifelse(prob >= base_rate, "Yes", "No"),
                 levels = c("Yes", "No"))

# Confusion Matrix
cm <- confusionMatrix(pred_t, test$Attrition, positive = "Yes")


cm_df <- as.data.frame(cm$table) |>
  group_by(Reference) |>
  mutate(pct = Freq / sum(Freq))   # row-normalized

ggplot(cm_df, aes(Prediction, Reference, fill = pct)) +
  geom_tile() +
  geom_text(aes(label = Freq), size = 5) +
  scale_fill_gradient(low = "white", high = "steelblue", limits = c(0, 1)) +
  scale_y_discrete(limits = rev) +
  labs(x = "Predicted", y = "Actual", fill = "% of actual") +
  theme_minimal(base_size = 16)

ggsave("cm_knn.png", width = 6, height = 5, dpi = 300)

acc  <- cm$overall["Accuracy"]
sens <- cm$byClass["Sensitivity"]
spec <- cm$byClass["Specificity"]
library(tidyverse)

# Plot (use cm_df, not df)
p_knn <- ggplot(cm_df, aes(Prediction, Reference, fill = pct)) +
  geom_tile() +
  geom_text(aes(label = Freq), size = 5) +
  scale_fill_gradient(low = "white", high = "steelblue", limits = c(0, 1)) +
  scale_y_discrete(limits = rev) +
  labs(
    title = "K Nearest Neighbor",
    x = "Predicted", y = "Actual", fill = "% of actual",
    caption = sprintf("Accuracy %.1f%%  |  Sensitivity %.1f%%  |  Specificity %.1f%%",
                      100 * acc, 100 * sens, 100 * spec)
  ) +
  theme_minimal(base_size = 14)

p_knn

# Metrics helper: takes the confusionMatrix object, returns one row
metrics <- function(cm, model) {
  tibble(
    Model       = model,
    Accuracy    = unname(cm$overall["Accuracy"]),
    Sensitivity = unname(cm$byClass["Sensitivity"]),
    Specificity = unname(cm$byClass["Specificity"])
  )
}

# kNN only, until the NB model exists
tbl <- metrics(cm, "kNN") |>
  mutate(across(where(is.numeric), ~ round(. * 100, 1)))

tbl
