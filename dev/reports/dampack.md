# dampack vignettes: swapped state values, and PSA draws the model never reads

While checking PExEasy against dampack, we found two small slips in the example code of the vignettes "Deterministic Sensitivity Analysis: Generation" and "Probabilistic Sensitivity Analysis: Generation", which share one Sick-Sicker model.

**Where:** dampack 1.0.2.1000, those two vignettes.

**What we observed, and what we expected:**

1. Deterministic vignette: `simulate_strategies()` gives the Sick state the Sicker state's cost and utility, and the other way round (`c_S1 = c_S2, c_S2 = c_S1`, and likewise for the utilities), except where a strategy sets them (Treatment_A sets the Sick utility and both costs, Treatment_B both costs). Without treatment, Sicker therefore costs less than Sick (4,000 against 15,000 a year) and has the higher utility (0.75 against 0.5). We expected each state to keep its own values; the swap looks unintended.
2. PSA vignette: `gen_psa_samp()` draws `hr_S1`, `hr_S2` and `u_TrtA`, but the model reads `hr_S1D`, `hr_S2D` and `u_trtA`. As `run_psa()` replaces only the parameters that the base case names, these three draws change nothing: `hr_S1D`, `hr_S2D` and `u_trtA` keep their base-case values in every sample. We expected their uncertainty to enter the PSA.

A smaller point, which may well be intended: `ceac()`, `calc_evpi()` and `calc_exp_loss()` pick each sample's best strategy with `max.col()`, which treats net benefits within 1e-5 of the largest (relative to the largest absolute value) as tied and breaks such ties at random. In your 10,000-sample example PSA, this moves a few acceptability probabilities by 1e-4 or 2e-4 and the EVPI by up to 0.0015 (6e-8 relative).

**How PExEasy handled it:** our cross-check runs both vignettes unchanged and builds the same model in PExEasy with the same swap and the same three parameters left at their base values, so that the numbers can be compared; the base case, the one-way and two-way analyses and every PSA sample then agree exactly. Our validation article (https://pexeasy.ipen.page/articles/pexeasy_validation.html) describes both points.

Thank you for dampack: its incremental analysis, acceptability curves, EVPI and expected loss are among the references that PExEasy's own are checked against.

the PExEasy project (https://pexeasy.ipen.page), support@ipen.page
