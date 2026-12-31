# rdecision vignette SM01: a transition probability divided by the counts from the wrong state

In the vignette "Elementary Semi-Markov Model (Chancellor 1997)" (SM01), the probability of moving from state A to AIDS with combination therapy divides by the transitions observed from AIDS rather than from A, which moves the ICER from Briggs et al.'s 6,276 to 6,264 per life year gained.

**Where:** rdecision 1.3.1, vignette SM01, the line `pAC <- RR * nAC / nC`.

**Observed:** the vignette's ICER is 6,264. Its own PSA, and Briggs et al. (2006), divide by the transitions from A, `nA`; with that one change the model gives 6,276.9, matching Briggs et al.'s 6,276. The vignette's test of the life years with combination therapy (8.937 within 0.02) passes either way, so the tests do not catch it.

**Expected:** `pAC <- RR * nAC / nA`.

A second, less certain point: the same vignette's PSA draws the relative risk from your lognormal "LN7", with mean 0.509. The 1,000 runs of Briggs et al.'s workbook (your data `BriggsEx47`) agree better with 0.509 as the median: in our comparison, their incremental life years were 0.3 standard errors of the difference from our runs with a median of 0.509, and 2.8 from our runs with a mean of 0.509. It may be worth a look.

**How PExEasy handled it:** our cross-check runs the vignette with that one line changed to `nA`; with it, PExEasy's version of the model and rdecision agree exactly. Our validation article (https://pexeasy.ipen.page/articles/pexeasy_validation.html) mentions the difference.

Thank you for rdecision: its vignettes, with tests against published tables, gave PExEasy's decision trees and Markov models well-documented benchmarks.

the PExEasy project (https://pexeasy.ipen.page), support@ipen.page
