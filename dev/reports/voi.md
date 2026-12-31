# voi 1.0.3: help that differs from the data, and three points in pop_voi() and enbs()

While checking PExEasy's value of information against voi, we noticed four small inconsistencies, in a help page, a vignette, `pop_voi()` and `enbs()`.

**Where:** voi 1.0.3: the help of `chemo_cea_501`; the vignette "Plots of Value of Information measures" (`chemo_evsi_or`); `pop_voi()`; `enbs()`.

**What we observed, and what we expected:**

1. The help gives `chemo_cea_501`'s thresholds as 10,000 to 50,000 and its samples as 10,000; the data hold 5,000 samples, at thresholds of 0 to 50,000 by 100. The plots vignette gives `chemo_evsi_or`'s thresholds as 10,000 to 50,000; they also start at 0.
2. With a discount rate of 0, `pop_voi()` returns the value per person times `pop`, the people a year, ignoring the horizon, and `enbs()` with `dis = 0` takes `pop` whatever `time` is. With a rate above 0, the population is `pop / dis * (1 - exp(-dis * time))`, whose limit at a rate of 0 is `pop * time`, which we expected.
3. `enbs()` reads the EVSI's standard errors from a column `sd`, while `evsi(se = TRUE)` names them `se`, so `enbs(evsi(..., se = TRUE), ...)` leaves them out without a word.
4. `enbs()` multiplies each EVSI standard error by the square of the population multiplier, where the population EVSI's standard error is that standard error times the multiplier. For 1,000 people, a standard error of 0.5 per person and costs with a standard deviation of 500, its standard deviation of the ENBS is 500,000, where we expected 707 (the square root of 500² + 500²).

**How PExEasy handled it:** our cross-check uses the data's own thresholds, `time = 1` with `dis = 0`, and gives voi the EVSI's standard errors as a column `sd`, for a population of one, where both conventions agree; with these, PExEasy's ENBS and voi's agree exactly. Our validation article (https://pexeasy.ipen.page/articles/pexeasy_validation.html) describes them.

Thank you for voi: PExEasy's EVPPI uses voi's numbers of knots, and its Gaussian process for groups of five or more parameters follows voi's.

the PExEasy project (https://pexeasy.ipen.page), support@ipen.page
