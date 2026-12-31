# heemod vignettes: resampled costs the states do not use, women coded 2, and PSA means away from the base case

While checking PExEasy against heemod's vignettes, we noticed three small quirks in "Probabilistic Uncertainty Analysis" and "Tabular Input".

**Where:** heemod 1.1.1, those two vignettes (the second with its files in heemod's `tabular/thr` folder).

**What we observed, and what we expected:**

1. "Probabilistic Uncertainty Analysis": `define_psa()` resamples `cost_A`, `cost_B` and `cost_C` (gamma), but the states write their costs as numbers (`cost_health = 2756`, `3052` and `9007`), so these draws change nothing. We expected `cost_health = cost_A`, and so on.
2. "Tabular Input": `THR_demographic_table.csv` codes women as `sex = 2`. The mortality look-up reads 2 as a woman (`sex_str = ifelse(sex==1, "Males", "Females")`), but the revision hazard, `exp(constant + agecoef * age_init + malecoef * sex)`, reads it as twice a man. We expected one coding for both, such as women as 0, as with the parameters' default `sex = 0`.
3. "Tabular Input": the PSA's distributions are centred away from the base case: `lngamma` `normal(0.27, 0.001)` against 0.374, `agecoef` `normal(-0.04, 0.001)` against -0.0367, and `rr` `binomial(0.12, 500)` against `exp(np1)` = 0.261. This may be intended as an illustration of the syntax; if so, a sentence saying so would help readers.

**How PExEasy handled it:** our cross-check runs both vignettes unchanged and builds the same models in PExEasy, keeping each quirk so that the numbers can be compared (the PSA from a copy of the model with the PSA's means); the base cases, every one-way run and every profile then agree exactly, and the PSAs within four standard errors. Our validation article (https://pexeasy.ipen.page/articles/pexeasy_validation.html) describes all three.

Thank you for heemod: its vignettes are an excellent set of worked examples, and PExEasy's correlated sampling follows its Gaussian copula.

the PExEasy project (https://pexeasy.ipen.page), support@ipen.page
