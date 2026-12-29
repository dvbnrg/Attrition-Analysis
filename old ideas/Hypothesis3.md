I wrote `attrition_replacement_cost.R`. I haven't run it against your CSV, so expect small fixes on the first run. I sent the file twice: the second copy fixes a filter bug in the break-even section, so use that one.

**Core hypothesis:** the people who leave most are not the people who cost most. Junior roles lose more headcount, but a departure at level 4 or 5 costs several times a departure at level 1. Retention money should follow expected dollar loss, not attrition rate alone.

The script tests five hypotheses:
- **HC1:** share of leavers vs. share of cost, by JobLevel.
- **HC2:** total cost as a % of payroll under three scenarios, with a bootstrap range on the Base case.
- **HC3:** a Pareto view of which roles and departments drive most of the dollars.
- **HC4:** a retention list ranked by chance of leaving × cost to replace, compared against ranking by risk alone.
- **HC5:** break-even spend per overtime employee if you cut overtime-driven departures by 10, 25 or 50%.

**Assumption to check first:** I made up the cost multiples, since your 50–400% range doesn't say how it splits across roles. Entry levels sit near 50%, senior levels near 300–400%. The Base scenario runs 50% to 300% by JobLevel. Edit the `scen` table at the top to match your team's numbers. If HC1 only holds under the High scenario, that's a weak finding, so check all three.

**Caveats:**
- **Cost period:** the data is a snapshot, so the totals are the cost of the leavers in this dataset, not an annual figure.
- **Leaver count:** it's roughly 140 people, so role-level dollar totals will be noisy. The bootstrap range shows how noisy.
- **Priority list:** HC4's probabilities are in-sample. They're fine for ranking but shouldn't be quoted as accuracy.