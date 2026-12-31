# flexsurv 2.4.0: a survival on the wrong scale in the user guide, and slips in qllogis() and rgengamma()

While checking PExEasy against flexsurv's vignettes, and writing base-R versions of some of its distribution functions for PExEasy's simulation engine, we found three small problems.

**Where, what we observed and what we expected:**

1. The user guide (Jackson 2016), sp1's 5-year survival of the baseline group: `1 - psurvspline(5, gamma = gamma, knots = sp1$knots)` omits sp1's `scale = "odds"`, so `psurvspline()` reads the spline on the hazard scale and gives 0.690, the survival of another curve, where `summary()` gives 0.729. We expected `scale = "odds"` in the call.
2. `qllogis()` with `log.p = TRUE`: `dbase()` already takes `p` off the log scale, and `qlogis(..., log.p)` then reads it as a log again. `qllogis(log(0.5), shape = 2, scale = 3, log.p = TRUE)` gives NaN (with "NaNs produced"), where we expected 3, as `qllogis(0.5, shape = 2, scale = 3)` gives.
3. `rgengamma()` with `Q` of 0 for some draws only: `ret[ind][Q == 0] <- rlnorm(n, mu, sigma)` gives those draws the first of `n` lognormal draws, made with the first draws' `mu` and `sigma`:

   ```r
   set.seed(1)
   x <- rgengamma(10000, mu = rep(c(0, 5), each = 5000), sigma = 1,
                  Q = rep(c(1, 0), each = 5000))
   median(x[5001:10000])  # 0.98; about exp(5) = 148 expected
   ```

   R also warns "number of items to replace is not a multiple of replacement length".

**How PExEasy handled it:** PExEasy's simulation engine uses its own base-R Gompertz, log-logistic, Weibull (proportional hazards) and generalised gamma functions, with flexsurv's names, parametrisations, checks and random draws, credited to flexsurv; points 2 and 3 are corrected there, and otherwise a seed gives flexsurv's draws. Our cross-check adds `scale = "odds"` to the user guide's call, and our validation article (https://pexeasy.ipen.page/articles/pexeasy_validation.html) mentions it.

Thank you for flexsurv: PExEasy follows its parametrisations, reads its fitted models and is checked against its results.

the PExEasy project (https://pexeasy.ipen.page), support@ipen.page
