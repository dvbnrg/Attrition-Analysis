
**Compounding effects (test these before single factors)**
- **Overtime × work-life balance, travel, or being single.** Overtime alone may be fine. Overtime plus frequent travel plus a long commute is the "life load" that breaks people. Build a count of how many strain factors each person has and check whether attrition climbs with the count.
- **Overtime × low pay.** Extra hours with no pay upside is probably the real trigger.

**Pay, but sharper**
- **Underpaid for experience.** Compare MonthlyIncome against TotalWorkingYears within a role. A 10-year veteran earning what a 3-year hire earns is a flight risk, even if they're near the role median.
- **Low raise despite high performance.** Check PercentSalaryHike against PerformanceRating. Top performers who got average raises should leave more.

**Timing patterns**
- **Two spikes, not one.** Attrition probably peaks at 0–2 years (bad fit) and again around 5–7 (stalled). Bin YearsAtCompany and look for both.
- **New manager.** Low YearsWithCurrManager might matter more than tenure. If a manager change is a trigger, it won't show up in the company-wide numbers.
- **Stuck in role.** Compare YearsInCurrentRole against YearsSinceLastPromotion. Long time in role with no promotion differs from simply not being promoted yet.

**Hidden structure**
- **Role-specific drivers.** Sales Reps may leave for different reasons than Research Scientists. Run the key tests within each JobRole, because a company-wide pattern can vanish or flip inside the groups (Simpson's paradox).
- **Satisfaction mismatch.** Look at people who say they're satisfied but leave anyway. That points to outside pull (better offers) rather than internal problems, and pay will explain them.
- **Job-hopper habit.** Check NumCompaniesWorked against Age. Someone with 6 jobs by 30 may leave no matter what you do, so exclude them before judging retention efforts.
- **Training.** Check whether low TrainingTimesLastYear shows up among leavers. It's cheap to test and cheap to fix if it's real.

**Next step**
Run the script and read the two scan tables first. Then pick the three strongest single factors and test their interactions with a logistic regression using interaction terms. Use a random forest only as a cross-check on which variables matter.

Two cautions: this is a snapshot, so you can show association but not cause. And with about 16% attrition, report sensitivity (how many leavers you catch), not just accuracy.