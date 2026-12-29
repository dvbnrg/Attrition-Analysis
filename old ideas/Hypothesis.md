# Employee Attrition Analysis: Working Hypotheses, Feature Engineering & Validation Plan

**Baseline Context:**

* **Sample:** 870 employees (`Attrition = Yes`: 140, `Attrition = No`: 730).
* **Base Rate:** 16.1% attrition.
* **Evaluation Criteria:** Class-imbalanced target; optimize for **Sensitivity** and **Specificity** (target $\ge$ 60% on both using stratified cross-validation), rather than raw accuracy.

---

## 1. Data Cleaning & Feature Hygiene

### Drop Constants & Identifiers Immediately

Zero variance or identifier-only columns that must be purged before statistical testing or model fitting:

* `ID`, `EmployeeNumber` (unique identifiers)
* `EmployeeCount` (constant = 1)
* `Over18` (constant = Y)
* `StandardHours` (constant = 80)

### Known Data Nuances (Suspected Noise)

* `DailyRate`, `HourlyRate`, `MonthlyRate`: In this benchmark dataset, rate fields historically behave as synthetic/uncorrelated noise. Test them to confirm null associations, but do not rely on them. Real compensation signal is concentrated in `MonthlyIncome`.

---

## 2. Prioritized Hypotheses to Test

### Tier 1: Primary Suspects (Top 3 Candidates)

High effect size in exploratory data; likely to dominate multivariate models.

| ID | Hypothesis | Dataset Signal | Statistical Test / EDA |
| --- | --- | --- | --- |
| **H1** | **Overtime accelerates burnout and exits** | 31.7% attrition with `OverTime = Yes` vs. 9.7% with `No` (~3.3x odds). Group counts: 252 vs. 618. | Chi-square test of independence, Odds Ratio, faceted bar charts across `JobRole` & income tiers. |
| **H2** | **Under-compensation relative to role peers drives departures** | Median income for leavers is ~$3.2K vs. ~$5.2K for stayers. 26% attrition at Job Level 1. | Wilcoxon rank-sum test; compare normalized peer pay ratio (`pay_ratio`) within `JobRole` and `JobLevel`. |
| **H3** | **Equity/Stock options create retention ("golden handcuffs")** | Attrition is 25.9% at `StockOptionLevel = 0`, dropping to 4–8% at Levels 1–2. | Chi-square test, Cochran-Armitage trend test; test for confounders with `MaritalStatus`. |

---

### Tier 2: Career Stage, Engagement & Environmental Friction

Meaningful secondary drivers that explain variance after accounting for Tier 1.

| ID | Hypothesis | Dataset Signal | Statistical Test / EDA |
| --- | --- | --- | --- |
| **H4** | **Low job involvement strongly precedes exits** | Monotonic decline: Level 1 (46.8%), Level 2 (19.3%), Level 3 (13.0%), Level 4 (8.6%). | Trend test with confidence intervals; control for role and overtime. |
| **H5** | **Mobility bias among single employees** | Single: 26% attrition; Married: 14%; Divorced: 6%. | Chi-square test; control for `Age` and `StockOptionLevel`. |
| **H6** | **High-churn role hotspots** | Sales Representatives (~45%), HR (~22%), Lab Techs (~20%) vs. Directors (~2%). | Chi-square on `JobRole` with standardized residuals; adjust for base compensation. |
| **H7** | **Early-career vulnerability** | Leavers' median age is 32 vs. 36 for stayers; highest risk in `YearsAtCompany < 3`. | Wilcoxon rank-sum test, density plots of `Age`, `TotalWorkingYears`, and `YearsAtCompany`. |
| **H8** | **Promotion stagnation causes exits** | Extended time without upward mobility relative to tenure increases flight risk. | Wilcoxon test on promotion lag ratio; Kaplan-Meier survival curves. |
| **H9** | **Historical job-hopping habit persists** | High `NumCompaniesWorked` relative to career length predicts shorter current tenure. | Wilcoxon test on historical tenure per employer. |
| **H10** | **Travel load & low work-life balance wear employees down** | Frequent travel = 22% attrition; Work-Life Balance Level 1 = 35% attrition. | Proportions test; evaluate `BusinessTravel` $\times$ `WorkLifeBalance` interaction. |
| **H11** | **Manager instability increases near-term churn** | Short time under current manager (`YearsWithCurrManager < 2`) indicates unstable direct leadership. | Log-rank test / Logistic odds ratio. |
| **H12** | **Commute distance friction** | Long commutes introduce marginal friction, especially when paired with travel/overtime. | Bin `DistanceFromHome` into quantiles; assess interaction with role. |

---

### Tier 3: Known Low-Signal Controls

Test formally, but anticipate little to no independent signal:

* `Gender`, `Education`, `EducationField`, `PerformanceRating`, `TrainingTimesLastYear`, `PercentSalaryHike`, `RelationshipSatisfaction`.

---

## 3. High-Leverage Interaction Effects

Real-world attrition usually compounds across multiple stress vectors:

1. **Burnout Compounder (`OverTime` $\times$ Low `pay_ratio`):** Overworked employees who are also underpaid relative to peers should display the highest attrition velocity.
2. **Engagement Buffer (`OverTime` $\times$ Low `JobSatisfaction`):** Overtime without high engagement/meaning accelerates departures; high satisfaction may temporarily buffer overtime stress.
3. **Flight-Risk Archetype (`Single` $\times$ `JobLevel 1` $\times$ `Age < 30`):** High external mobility, low compensation, no equity lock-in, and few personal ties to the area.
4. **Equity Offset (`OverTime` $\times$ `StockOptionLevel > 0`):** Does equity participation mitigate the negative retention impact of overtime?

---

## 4. Derived Feature Engineering Plan

To prevent multicollinearity (e.g., `JobLevel`, `MonthlyIncome`, and `TotalWorkingYears` are highly correlated) and surface non-linear signals, construct the following features:

```
# Relative compensation
pay_ratio = MonthlyIncome / median(MonthlyIncome by JobRole, JobLevel)
IncomePerLevel = MonthlyIncome / JobLevel
income_per_year_worked = MonthlyIncome / (TotalWorkingYears + 1)

# Career progression & loyalty
promo_gap = YearsSinceLastPromotion / (YearsAtCompany + 1)
TenureRatio = YearsAtCompany / (TotalWorkingYears + 1)
avg_tenure = TotalWorkingYears / (NumCompaniesWorked + 1)
manager_tenure_ratio = YearsWithCurrManager / (YearsAtCompany + 1)

# Composite engagement & stress
TotalSatisfaction = EnvironmentSatisfaction + JobSatisfaction + RelationshipSatisfaction + WorkLifeBalance
burnout_risk_flag = (OverTime == "Yes") & (WorkLifeBalance <= 2 | BusinessTravel == "Travel_Frequently")
high_risk_demographic = (MaritalStatus == "Single") & (JobLevel == 1) & (Age < 30)

```

---

## 5. Selection Protocol: Determining the Final Top Three Drivers

To defend the final 3 primary drivers rigorously, execute this 4-step pipeline:

```
[Univariate Pass] ──> [Collinearity Filter] ──> [Dual-Model Importance] ──> [Sensitivity / Specificity Check]
(p-value + Effect)     (VIF / Pairwise Corr)     (Logistic OR + RF Gini)     (Stratified CV >= 60% on both)

```

1. **Univariate Pass:**
Compute effect sizes (Cohen's $d$, Cramer's $V$, Odds Ratios) alongside p-values ($p < 0.05$). Rank variables by Information Value (IV) / Weight of Evidence (WoE).
2. **Multicollinearity Pruning:**
Check Variance Inflation Factors (VIF). Discard redundant linear variants in favor of normalized ratios (e.g., use `pay_ratio` or `JobLevel`, not raw `MonthlyIncome` + `JobLevel` + `TotalWorkingYears` together).
3. **Dual-Model Cross-Validation:**
* **Logistic Regression:** Evaluate magnitude and significance of standardized odds ratios (adjusted for controls).
* **Random Forest:** Evaluate permutation importance (Mean Decrease in Accuracy) and Gini impurity reduction.
* **Final Selection:** Select the 3 predictors that rank in the top quartile of **both** models and remain statistically significant after controlling for each other.


4. **Baseline Modeling Benchmark:**
Fit baseline models (Logistic Regression, Random Forest, Naive Bayes, KNN) with threshold tuning to guarantee **$\ge$ 60% Sensitivity and $\ge$ 60% Specificity** under 5-fold or 10-fold stratified cross-validation.