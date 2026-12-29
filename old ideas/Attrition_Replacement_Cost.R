# install.packages(c("readr", "dplyr", "tidyr", "ggplot2", "forcats", "scales"))
library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)
library(forcats)

# ======================================================================
# REPLACEMENT COST HYPOTHESES
# HC1: Cost is concentrated in senior levels. Junior roles lose more people,
#      but senior roles cost far more per departure, so "who leaves most" != "who costs most".
# HC2: Total attrition cost is a meaningful % of payroll under every scenario.
# HC3: A few roles/departments drive most of the dollar loss (Pareto).
# HC4: Ranking people by (chance of leaving x cost to replace) gives a better
#      retention list than ranking by chance of leaving alone.
# HC5: Fixing the top driver (overtime) breaks even at a realistic spend per person.
# ======================================================================

# ---- Read in data ----
fritolaydf <- read_csv("CaseStudy1-data.csv")

drop_cols <- intersect(c("EmployeeNumber", "EmployeeCount", "Over18", "StandardHours"),
                       names(fritolaydf))
df <- fritolaydf %>%
  select(-all_of(drop_cols)) %>%
  mutate(Attrition   = factor(Attrition, levels = c("No", "Yes")),
         Attrition01 = as.integer(Attrition == "Yes"),
         annual_salary = MonthlyIncome * 12)

# ---- ASSUMPTIONS (edit these; replacement cost as a multiple of annual salary) ----
# Range given: 50% to 400%. Graded by JobLevel: entry roles at the low end,
# senior/specialized roles at the high end (longer hiring, ramp-up, lost know-how).
scen <- tibble(
  JobLevel = 1:5,
  Low  = c(0.50, 0.50, 0.75, 1.00, 1.50),
  Base = c(0.50, 0.75, 1.25, 2.00, 3.00),
  High = c(1.00, 1.50, 2.50, 3.00, 4.00)
) %>%
  pivot_longer(-JobLevel, names_to = "scenario", values_to = "mult") %>%
  mutate(scenario = factor(scenario, levels = c("Low", "Base", "High")))

d <- df %>%
  inner_join(scen, by = "JobLevel") %>%
  mutate(replace_cost = annual_salary * mult)   # what it WOULD cost if this person left

base <- d %>% filter(scenario == "Base")

# ---- HC1: Who leaves most vs who costs most (Base scenario) ----
by_level <- base %>%
  group_by(JobLevel) %>%
  summarise(n = n(),
            leavers = sum(Attrition01),
            rate = mean(Attrition01),
            avg_cost_per_leaver = mean(replace_cost[Attrition01 == 1]),
            total_cost = sum(replace_cost[Attrition01 == 1]),
            .groups = "drop") %>%
  mutate(share_of_leavers = leavers / sum(leavers),
         share_of_cost    = total_cost / sum(total_cost))
by_level

by_level %>%
  select(JobLevel, share_of_leavers, share_of_cost) %>%
  pivot_longer(-JobLevel, names_to = "measure", values_to = "share") %>%
  ggplot(aes(factor(JobLevel), share, fill = measure)) +
  geom_col(position = "dodge", width = 0.7) +
  scale_y_continuous(labels = scales::percent) +
  scale_fill_manual(values = c(share_of_leavers = "#4C78A8", share_of_cost = "#E45756"),
                    labels = c("Share of cost", "Share of leavers"), name = NULL) +
  labs(x = "JobLevel", y = "Share of total",
       title = "HC1: Who leaves vs who costs") +
  theme_minimal()

# ---- HC2: Total cost under each scenario ----
payroll <- sum(df$annual_salary)
d %>%
  group_by(scenario) %>%
  summarise(leavers = sum(Attrition01),
            total_cost = sum(replace_cost[Attrition01 == 1]),
            avg_cost_per_leaver = mean(replace_cost[Attrition01 == 1]),
            pct_of_payroll = total_cost / payroll,
            .groups = "drop")

# Sampling uncertainty on the Base total (bootstrap)
set.seed(123)
boot <- replicate(1000, {
  s <- base[sample(nrow(base), replace = TRUE), ]
  sum(s$replace_cost[s$Attrition01 == 1])
})
quantile(boot, c(0.05, 0.5, 0.95))

# ---- HC3: Where the dollars go (Pareto by role and department) ----
cost_by <- function(var) {
  base %>%
    group_by(.data[[var]]) %>%
    summarise(n = n(), leavers = sum(Attrition01),
              rate = mean(Attrition01),
              total_cost = sum(replace_cost[Attrition01 == 1]),
              .groups = "drop") %>%
    arrange(desc(total_cost)) %>%
    mutate(cum_share = cumsum(total_cost) / sum(total_cost))
}
role_cost <- cost_by("JobRole")
role_cost
cost_by("Department")

ggplot(role_cost, aes(fct_reorder(JobRole, total_cost), total_cost)) +
  geom_col(fill = "#E45756") +
  coord_flip() +
  scale_y_continuous(labels = scales::dollar) +
  labs(x = NULL, y = "Estimated replacement cost (Base)",
       title = "HC3: Replacement cost by JobRole") +
  theme_minimal()

# ---- HC4: Retention priority = chance of leaving x cost to replace ----
fit_p <- glm(Attrition01 ~ OverTime + JobLevel + log(MonthlyIncome) + YearsAtCompany +
               StockOptionLevel + MaritalStatus + BusinessTravel,
             data = df, family = binomial)

base$p_leave <- predict(fit_p, base, type = "response")   # in-sample; fine for ranking
base$expected_loss <- base$p_leave * base$replace_cost

# Top 20 by expected loss (current employees only, since leavers are already gone)
priority <- base %>%
  filter(Attrition01 == 0) %>%
  arrange(desc(expected_loss)) %>%
  select(any_of(c("ID", "JobRole", "JobLevel", "OverTime", "MonthlyIncome",
                  "YearsAtCompany", "p_leave", "replace_cost", "expected_loss"))) %>%
  slice_head(n = 20)
priority

# How different is this list from ranking by risk alone?
top_risk <- base %>% filter(Attrition01 == 0) %>% arrange(desc(p_leave)) %>% slice_head(n = 20)
top_loss <- base %>% filter(Attrition01 == 0) %>% arrange(desc(expected_loss)) %>% slice_head(n = 20)
length(intersect(top_risk$ID, top_loss$ID))   # overlap out of 20 (needs an ID column)

# ---- HC5: Retention break-even (overtime example) ----
# If we cut overtime-driven departures by X%, what can we spend per overtime employee and break even?
ot <- d %>% filter(OverTime == "Yes")
be <- expand_grid(scen_name = levels(d$scenario), reduction = c(0.10, 0.25, 0.50)) %>%
  rowwise() %>%
  mutate(
    sub = list(ot %>% filter(as.character(scenario) == scen_name)),
    ot_employees = nrow(sub),
    ot_leavers   = sum(sub$Attrition01),
    ot_leaver_cost = sum(sub$replace_cost[sub$Attrition01 == 1]),
    avoided_cost = reduction * ot_leaver_cost,
    breakeven_spend_per_ot_employee = avoided_cost / ot_employees
  ) %>%
  ungroup() %>%
  select(-sub)
be