# Attrition-Analysis

Midterm project (Case Study 1, Fall 2026) for **MSDS 6306** analyzing employee attrition at Frito-Lay — **who leaves, why, what it costs, and how to predict it**.

## Deliverables

- **Video Presentation:** [Watch on Google Drive](https://drive.google.com/file/d/1hbBJyRyypAzTwwR-INt6TNzjqSmqwZ3A/view?usp=sharing)
- **Slide Deck (PDF):** [`Frito Lay Attrition Who Leaves Why and What It Costs Final.pdf`](Frito%20Lay%20Attrition%20Who%20Leaves%20Why%20and%20What%20It%20Costs%20Final.pdf)
- **Slide Deck (PPTX):** [`Frito Lay Attrition Who Leaves Why and What It Costs Final.pptx`](Frito%20Lay%20Attrition%20Who%20Leaves%20Why%20and%20What%20It%20Costs%20Final.pptx)

## Dataset Summary

- **`CaseStudy1-data.csv`** — 870 employees, 36 columns. Overall attrition rate: **16.1%** (140 leavers).
- **`CaseStudy1CompSet No Attrition.csv`** — 300 employees, 35 columns (holdout set without the `Attrition` label).
- **`Case1PredictionsClassifyEXAMPLE.csv`** — Example submission format for classification predictions.
- **`CaseStudy 1 Fall 2026.docx`** — Assignment prompt and instructions.

## Key Findings

From the final presentation (870 employees, 140 leavers):

- **Overtime triples exits:** **32%** of overtime workers left (80/252) vs. **10%** without overtime (60/618). This holds in 7 of 9 roles — highest among Sales Reps (**78%** with overtime vs. **29%** without).
- **Early tenure drives volume:** **46%** of leavers depart within their first two years (65/140), even though those cohorts make up only **24%** of staff (212/870). Year 1 attrition is **34%** (46/135) and drops to ~**10%** at 5+ years.
- **Entry-level & younger staff leave most:** Level 1 accounts for **61%** of leavers (86/140) vs. **38%** of staff (329/870). Under 30 leaves at **28%** (52/185); Sales Reps leave at **45%** (24/53).
- **Stock options act as a buffer:** Attrition drops from **40%** to **13%** for low earners with option level 1 vs. none (and **49%** → **17%** among overtime workers). *Note: all 269 single employees have no stock options, so these effects overlap.*
- **Risk factors stack:** Across five strain indicators (`OverTime`, frequent travel, low work-life balance, long commute, single), attrition climbs from **6%** (0 factors) to **62%** (4+ factors, n = 16).
- **The cost paradox:** Senior exits (Levels 3–5) represent only **17%** of leavers (24/140) but drive **68%** of estimated replacement costs, whereas Level 1 accounts for **61%** of leavers and **15%** of cost.

### Predictive Models (Final Presentation)

A 4-variable model (Overtime, Stock options, Job level, Years at company) met the **60% / 60%** sensitivity / specificity target:

| Model | Accuracy | Sensitivity | Specificity |
| :--- | :---: | :---: | :---: |
| kNN | 65% | 69% | 64% |
| Naive Bayes | 65% | 64% | 65% |

## Repository Structure

### Standalone Analysis Notebooks
- [`07_overtime-wlb.Rmd`](07_overtime-wlb.Rmd) — Overtime and work-life balance analysis.
- [`17_e1-strain-count.Rmd`](17_e1-strain-count.Rmd) — Attrition rate as stacked strain factors increase.
- [`24_e8-overtime-by-role.Rmd`](24_e8-overtime-by-role.Rmd) — Overtime effect broken down by `JobRole`.
- [`28_hc1-leavers-vs-cost.Rmd`](28_hc1-leavers-vs-cost.Rmd) — Departure volume vs. replacement cost by job level.

### Modeling Notebook
- [`Attrition-Models.Rmd`](Attrition-Models.Rmd) — Stratified 70/30 train/test workflow comparing **kNN** (`caret`, 5-fold CV tuned for Sensitivity) and **Naive Bayes** (`e1071`, Laplace smoothing) with threshold sweeps (≥ 60% sensitivity cutoff) and confusion matrix plots.

### Archive
- [`old ideas/`](old%20ideas/) — Earlier exploratory scripts, draft R Markdown reports, hypothesis notes, and intermediate model iterations.

## Running the Notebooks

Install the required R packages:

```r
install.packages(c(
  "tidyverse", "readr", "dplyr", "tidyr", "ggplot2",
  "patchwork", "forcats", "broom", "scales",
  "caret", "e1071", "rmarkdown"
))
```

Render any standalone figure notebook (defaults to `CaseStudy1-data.csv`):

```r
rmarkdown::render("07_overtime-wlb.Rmd", params = list(csv = "CaseStudy1-data.csv"))
rmarkdown::render("17_e1-strain-count.Rmd", params = list(csv = "CaseStudy1-data.csv"))
rmarkdown::render("24_e8-overtime-by-role.Rmd", params = list(csv = "CaseStudy1-data.csv"))
rmarkdown::render("28_hc1-leavers-vs-cost.Rmd", params = list(csv = "CaseStudy1-data.csv"))
```

Render the modeling comparison notebook:

```r
rmarkdown::render("Attrition-Models.Rmd")
```

## Limitations

- Single cross-sectional snapshot (870 employees) — findings reflect associations, not proven causation.
- Overlapping effects (e.g., all single employees lack stock options).
- Small sample sensitivity in tail groups (e.g., Level 5 cost rests on 4 leavers; 4+ strain factors has n = 16).

## License

Released under the [BSD 3-Clause License](LICENSE) © 2026 Dave Banerjee.

