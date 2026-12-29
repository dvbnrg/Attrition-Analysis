# Hypothesis to Test For

Start with hypotheses about workload, engagement, compensation, and career stage—not all 35 predictors equally. I inspected your CSV: it contains 870 employees, including 140 with `Attrition = Yes`, giving a baseline attrition rate of 16.1%. The comparisons below are calculated from your actual dataset. [ppl-ai-file-upload.s3.amazonaws](https://ppl-ai-file-upload.s3.amazonaws.com/web/direct-files/attachments/20102721/55ddb8ed-050a-4d2c-ad98-3e282bfdb1e8/CaseStudy1-data.csv)

The goal at this stage is to identify promising **associations**, not declare the final three drivers or establish causation.

## 1. Hypotheses worth testing first

| Priority | Hypothesis | Initial evidence in your dataset | EDA to conduct |
|---|---|---|---|
| 1 | Employees who work overtime have higher attrition. | Attrition is 31.7% with overtime versus 9.7% without—about 3.3 times as high. Group sizes: 252 and 618.  [ppl-ai-file-upload.s3.amazonaws](https://ppl-ai-file-upload.s3.amazonaws.com/web/direct-files/attachments/20102721/55ddb8ed-050a-4d2c-ad98-3e282bfdb1e8/CaseStudy1-data.csv) | Plot attrition rates by `OverTime`; then repeat within `JobRole`, `JobLevel`, and income bands to see whether the relationship persists. |
| 2 | Lower job involvement is associated with higher attrition. | Attrition declines across involvement levels: 46.8%, 19.3%, 13.0%, and 8.6% for levels 1–4. Level 1 has only 47 employees, so show uncertainty.  [ppl-ai-file-upload.s3.amazonaws](https://ppl-ai-file-upload.s3.amazonaws.com/web/direct-files/attachments/20102721/55ddb8ed-050a-4d2c-ad98-3e282bfdb1e8/CaseStudy1-data.csv) | Plot rates by involvement level with confidence intervals. Compare involvement within overtime groups and job roles. |
| 3 | Stock-option level is associated with retention, but not necessarily monotonically. | Attrition is 25.9%,

------------------------------

I took a quick look first so these hypotheses come from the data, not guesses. The dataset has 870 employees and 16.1% of them left. That's a class imbalance you'll need to handle when modeling: use stratified cross-validation and look at sensitivity and specificity, not just accuracy.

## Drop first
`EmployeeCount`, `Over18` and `StandardHours` have the same value in every row, so they carry no information. `ID` and `EmployeeNumber` are just identifiers.

## Hypotheses, ranked by early signal

| # | Hypothesis | Early evidence | EDA to run |
|---|---|---|---|
| H1 | **Overtime drives burnout and quitting** | 32% of overtime workers left vs 10% of the rest | Bar chart, chi-square test, odds ratio |
| H2 | **Low pay and junior job level push people out** | Leavers' median income is about $3.2K/month vs $5.2K for stayers; 26% attrition at Job Level 1 | Boxplots, Wilcoxon test; check pay within each job level |
| H3 | **Stock options keep people (the "golden handcuffs" effect)** | 26% attrition at level 0, 4–8% at levels 1–2 | Bar chart, chi-square; check how it interacts with marital status |
| H4 | **Low job involvement predicts leaving** | 47% attrition at level 1 vs 9% at level 4 | Trend test across the ordered levels |
| H5 | **Single employees are more mobile** | Single 26%, Married 14%, Divorced 6% | Chi-square; control for age |
| H6 | **Some roles churn a lot more** | Sales Rep 45%, HR 22%, Lab Tech 20%; Directors about 2% | Attrition by role, adjusted for pay |
| H7 | **Early-career and younger employees leave more** | Leavers' median age is 32 vs 36 | Density plots of Age, TotalWorkingYears and YearsAtCompany |
| H8 | **Frequent travel and poor work-life balance wear people down** | Frequent travelers 22%; work-life balance level 1 at 35% | Bar charts; overtime × travel interaction |
| H9 | **A bad environment or stalled growth causes exits** | Environment satisfaction level 1 at 24% | YearsSinceLastPromotion, YearsWithCurrManager, satisfaction scores |
| H10 | **Long commutes increase attrition** | Weak so far | Bin distance into groups and compare |

## Derived features to test
- **IncomePerLevel** = MonthlyIncome / JobLevel: is someone underpaid for their level?
- **TenureRatio** = YearsAtCompany / TotalWorkingYears: how loyal they've been.
- **AvgYearsPerCompany** = TotalWorkingYears / (NumCompaniesWorked + 1): a job-hopper signal.
- **PromotionStagnation** = YearsSinceLastPromotion / YearsAtCompany
- **TotalSatisfaction** = sum of the Environment, Job, Relationship and Work-Life Balance scores.
- **Burnout flag** = OverTime and (WorkLifeBalance ≤ 2 or Travel_Frequently)

## Suggested workflow
1. Run a univariate pass: attrition rate for every categorical variable, and stayer-vs-leaver boxplots for every numeric one.
2. Check correlations. JobLevel, MonthlyIncome and TotalWorkingYears are highly collinear, so keep one of them or use IncomePerLevel instead.
3. Rank variables by information value or chi-square, then confirm with logistic regression (odds ratios) and random-forest importance. Naive Bayes and KNN fit your course material.
4. Validate the top three across models.

My early bet for the top three is **OverTime, MonthlyIncome/JobLevel and StockOptionLevel**, with JobInvolvement and MaritalStatus close behind. Stock options and marital status may overlap: in this dataset, single employees often have stock level 0. Check that before you finalize.

I can write the R or Python EDA code for any of these next.

-------------------------------

# Attrition hypotheses

Think of it as a lab with 870 researchers and about 1 in 6 walking out the door. Where would you look first?

## Top suspects (most likely your top three)
1. **OverTime = Yes** drives attrition. Burnout is the cheapest explanation, and in this kind of data overtime workers typically leave at 2-3x the rate.
2. **Low pay relative to peers** drives attrition. Raw MonthlyIncome is misleading, so use a derived feature, income vs. the median for the same JobRole and JobLevel. A junior lab tech at $2.5K is normal, but a senior one at $2.5K is a flight risk.
3. **Low job level or short tenure** drives attrition. Early-career people (JobLevel 1, under 3 years at the company) leave most. They have the least invested and the most options.

## Strong secondary hypotheses
- **Stagnation:** high YearsSinceLastPromotion relative to YearsAtCompany pushes people out. Derive `promo_gap = YearsSinceLastPromotion / (YearsAtCompany + 1)`.
- **Job hopper pattern:** high NumCompaniesWorked with low YearsAtCompany predicts leaving. Derive `avg_tenure = TotalWorkingYears / (NumCompaniesWorked + 1)`.
- **Stock options matter:** StockOptionLevel 0 means less reason to stay, especially mid-level.
- **Commute and travel:** high DistanceFromHome combined with frequent BusinessTravel adds friction.
- **Single employees** leave more than married ones, since they are more mobile.
- **Manager stability:** low YearsWithCurrManager means a recent manager change, which is a risk.
- **Role hotspots:** Sales Representative and Lab Technician likely have outsized attrition.

## Likely noise (test, but don't expect much)
Gender, Education level, HourlyRate/DailyRate/MonthlyRate (these are famously uncorrelated random columns in this dataset), PerformanceRating, and TrainingTimesLastYear.

## Interaction hypotheses
- **OverTime x low income** should be the worst combo, since people are overworked and underpaid.
- **Low JobSatisfaction x OverTime** should compound.
- **Young + single + JobLevel 1** should be the highest-risk segment.

## Data prep notes
- Drop the constant columns: EmployeeCount, Over18, StandardHours. Also drop ID and EmployeeNumber, which are identifiers.
- Expect about 16% attrition, so the classes are imbalanced. Use stratified CV and judge by sensitivity/specificity, not accuracy. The brief likely wants at least 60% on both.
- Test each hypothesis with a chi-square test for categorical features or a t-test/Wilcoxon for numeric ones. Then use a logistic regression and a random forest to rank importance and see which three agree.

## Next step
I can run an R script on your CSV that tests each hypothesis, builds the derived features, ranks the top three with evidence, and produces the plots. Want it?

------------------------------

# Testable hypotheses

Each is written so you can reject or keep it. Attrition = Yes is the outcome.

## Tier 1: most likely your top three
| # | Hypothesis | Test |
|---|---|---|
| H1 | Employees working **OverTime** leave at a higher rate | Chi-square, odds ratio |
| H2 | Pay **relative to peers** (same JobRole + JobLevel) is lower for leavers | Wilcoxon on derived `pay_ratio` |
| H3 | **Short tenure / low JobLevel** leaves more (YearsAtCompany < 3, JobLevel 1) | Chi-square by bucket, Wilcoxon |
| H4 | **StockOptionLevel 0** leaves more | Chi-square |
| H5 | **Low JobSatisfaction / JobInvolvement** leaves more | Chi-square (ordinal), Cochran-Armitage trend |

## Tier 2: career path and fit
- **H6:** Long time since promotion relative to tenure raises risk. Derive `promo_gap = YearsSinceLastPromotion / (YearsAtCompany + 1)`.
- **H7:** Job hoppers leave. Derive `avg_tenure = TotalWorkingYears / (NumCompaniesWorked + 1)`; low values mean higher risk.
- **H8:** A short time with the current manager (YearsWithCurrManager < 2) raises risk.
- **H9:** Single employees leave more than married or divorced ones.
- **H10:** Frequent BusinessTravel raises risk.
- **H11:** Longer DistanceFromHome raises risk.
- **H12:** Younger employees leave more (Age < 30).
- **H13:** Sales Representative and Lab Technician (JobRole) have outsized attrition. Use a chi-square on all roles, then check standardized residuals.
- **H14:** Poor WorkLifeBalance or EnvironmentSatisfaction raises risk.

## Tier 3: likely noise (keep as controls)
Gender, Education, EducationField, PerformanceRating, TrainingTimesLastYear, PercentSalaryHike, RelationshipSatisfaction.

The three rate columns (DailyRate, HourlyRate, MonthlyRate) are the ones to check hardest. They're often uncorrelated random fields. A null result there is a useful finding: pay level matters, but the rate columns don't carry it.

## Interactions (where the real signal usually hides)
- **I1:** OverTime x low pay_ratio is the worst combination.
- **I2:** OverTime x low JobSatisfaction compounds.
- **I3:** Single x JobLevel 1 x Age < 30 is the highest-risk segment.
- **I4:** Stock options may offset overtime. Check whether StockOptionLevel > 0 flattens the OverTime effect.

## Derived features to build
- `pay_ratio = MonthlyIncome / median(MonthlyIncome by JobRole, JobLevel)`
- `promo_gap`, `avg_tenure`
- `income_per_year_worked = MonthlyIncome / (TotalWorkingYears + 1)`
- `satisfaction_avg = mean(Environment, Job, Relationship, WorkLife)`
- `young_single_L1`, a flag for the high-risk segment

## Drop before modeling
ID, EmployeeNumber, EmployeeCount, Over18, StandardHours (identifiers or constants).

## How to pick the final top three
1. Run the univariate test for each hypothesis, with effect size, not just p-values.
2. Fit a logistic regression and read the standardized odds ratios.
3. Fit a random forest and read permutation importance.
4. Keep the three features that rank high in **both** models and hold up after controlling for each other.
5. Because attrition is about 16%, use stratified CV and optimize sensitivity and specificity, not accuracy. Most case-study briefs want 60% or higher on both.

I can write the full R script that runs all of this and produces the plots. Want it?