# Transition probabilities and survival from parametric survival curves

The `tp_*()` functions give the probability of the event during a cycle,
among those who have not had it, from a parametric survival curve
\\S(t)\\: \$\$tp = 1 - S(t + h) / S(t),\$\$ where \\t\\ (`time`) is the
time on the curve's clock at the start of the cycle and \\h\\
(`cycle_length`) is the length of the cycle (Briggs et al. 2006). The
functions are vectorised and are available inside PExEasy formulas,
where `time` is usually `time` (time since the start of the model) or
`time_in_state` (time since entering the state).

## Usage

``` r
tp_exponential(time, cycle_length, rate)

tp_weibull(time, cycle_length, shape, scale)

tp_weibull_ph(time, cycle_length, shape, scale)

tp_gompertz(time, cycle_length, shape, rate)

tp_loglogistic(time, cycle_length, shape, scale)

tp_lognormal(time, cycle_length, meanlog, sdlog)

tp_gamma(time, cycle_length, shape, rate)

tp_gengamma(time, cycle_length, mu, sigma, Q)

tp_genf(time, cycle_length, mu, sigma, Q, P)

tp_weibull_prob(time, cycle_length, p, period, shape)

tp_polyweibull(time, cycle_length, shape1, scale1, shape2, scale2)

tp_spline(time, cycle_length, gamma, knots)

tp_spline_odds(time, cycle_length, gamma, knots)

tp_spline_normal(time, cycle_length, gamma, knots)

surv_exponential(time, rate)

surv_weibull(time, shape, scale)

surv_weibull_ph(time, shape, scale)

surv_gompertz(time, shape, rate)

surv_loglogistic(time, shape, scale)

surv_lognormal(time, meanlog, sdlog)

surv_gamma(time, shape, rate)

surv_gengamma(time, mu, sigma, Q)

surv_genf(time, mu, sigma, Q, P)

tp_pwexp(time, cycle_length, cuts, rates)

surv_pwexp(time, cuts, rates)

tp_fp(time, cycle_length, b0, b1, b2 = 0, p1, p2 = p1, step = 1)

surv_fp(time, b0, b1, b2 = 0, p1, p2 = p1, step = 1)

surv_weibull_prob(time, p, period, shape)

surv_polyweibull(time, shape1, scale1, shape2, scale2)

surv_spline(time, gamma, knots)

surv_spline_odds(time, gamma, knots)

surv_spline_normal(time, gamma, knots)
```

## Arguments

- time:

  Time on the curve's clock at the start of the cycle (0 or more; a time
  within 1e-9 below 0, a rounding step, counts as 0).

- cycle_length:

  Length of the cycle (above 0), in the same unit.

- rate:

  Rate (0 or more for the exponential, above 0 otherwise).

- shape:

  Shape (above 0; any number for the Gompertz).

- scale:

  Scale (above 0).

- meanlog, sdlog:

  Mean and standard deviation (above 0) of the logarithm of the time.

- mu, sigma, Q:

  Location, scale (above 0) and shape of the generalised gamma and the
  generalised F.

- P:

  The generalised F's second shape (above 0).

- p, period:

  For `tp_weibull_prob()`, the probability of the event (above 0 and
  below 1) over a period of `period` years (above 0).

- shape1, scale1, shape2, scale2:

  The shapes and scales (above 0) of the poly-Weibull's two Weibull
  hazards.

- gamma:

  Coefficients of a spline curve, `gamma0`, `gamma1` (above 0) and one
  more per internal knot: a vector, or a matrix with one row per value
  of `time`.

- knots:

  Knots of a spline curve on log time, increasing, as many as
  coefficients: a vector, or a matrix with one row per value of `time`.

- cuts, rates:

  For a piecewise exponential curve (D269): the times at which each
  constant hazard starts, the first 0, and the hazards, both as
  [`c()`](https://rdrr.io/r/base/c.html) of the same number of values.

- b0, b1, b2:

  Coefficients of a fractional polynomial curve's log hazard (any
  numbers; `b2 = 0` for a first-order curve).

- p1, p2:

  Its powers, numbers such as -2, -1, -0.5, 0 (the logarithm), 0.5, 1, 2
  or 3; `p2` equal to `p1` is a repeated power.

- step:

  Longest step of the sum of a fractional polynomial curve's hazard, in
  the curve's unit of time.

## Value

A numeric vector of probabilities: of the event in the cycle for
`tp_*()`, of no event by `time` for `surv_*()`.

## Details

The parameters are those of flexsurv (Jackson 2016), so the estimates of
a `flexsurvreg()` fit can be entered as they are; the name of each
distribution in flexsurv is in brackets:

- `tp_exponential()` (`"exp"`): \\S(t) = e^{-rate \cdot t}\\.

- `tp_weibull()` (`"weibull"`, the accelerated failure time form of
  [`stats::pweibull()`](https://rdrr.io/r/stats/Weibull.html)): \\S(t) =
  e^{-(t / scale)^{shape}}\\.

- `tp_weibull_ph()` (`"weibullPH"`, the proportional hazards form):
  \\S(t) = e^{-scale \cdot t^{shape}}\\; here `scale` multiplies the
  cumulative hazard (it is often written \\\lambda\\).

- `tp_gompertz()` (`"gompertz"`): hazard \\rate \cdot e^{shape \cdot
  t}\\, so \\S(t) = e^{-(rate / shape)(e^{shape \cdot t} - 1)}\\. The
  shape can be negative: the hazard then falls and part of the cohort
  never has the event. With shape 0 it is the exponential.

- `tp_loglogistic()` (`"llogis"`): \\S(t) = 1 / (1 + (t /
  scale)^{shape})\\.

- `tp_lognormal()` (`"lnorm"`): \\S(t) = 1 - \Phi((\log t - meanlog) /
  sdlog)\\.

- `tp_gamma()` (`"gamma"`): one minus the gamma distribution function
  with `shape` and `rate`, as
  [`stats::pgamma()`](https://rdrr.io/r/stats/GammaDist.html).

- `tp_gengamma()` (`"gengamma"`, the generalised gamma of Prentice
  1974): with \\w = (\log t - mu) / sigma\\ and \\u = e^{Q w} / Q^2\\,
  the upper tail at u of a gamma distribution with shape \\1 / Q^2\\
  when Q \> 0, its lower tail when Q \< 0, and the lognormal with
  `meanlog = mu` and `sdlog = sigma` when Q = 0.

- `tp_genf()` (`"genf"`, the generalised F of Prentice 1975): with
  \\\delta = \sqrt{Q^2 + 2P}\\, \\s_1 = 2 / (\delta (\delta + Q))\\ and
  \\s_2 = 2 / (\delta (\delta - Q))\\, log T is mu plus sigma / delta
  times the log of an F variable with \\2 s_1\\ and \\2 s_2\\ degrees of
  freedom; P must be above 0. It is the generalised gamma as P falls to
  0, and the log-logistic with scale \\e^{mu}\\ and shape \\\sqrt 2 /
  sigma\\ at Q = 0, P = 1.

- `tp_weibull_prob()` (item 212): the Weibull of a given `shape` whose
  probability of the event over `period` years is `p`, its scale
  \\period / (-\log(1 - p))^{1 / shape}\\, as when a fixed probability
  is turned into a hazard that changes with time before the shape is
  calibrated; shape 1 is the constant rate.

- `tp_polyweibull()` (the poly-Weibull of Demiris, Lunn and Sharples
  2015: two Weibull hazards added together, item 209): \\S(t) = e^{-(t /
  scale1)^{shape1} - (t / scale2)^{shape2}}\\, whose hazard can fall and
  then rise, as after surgery.

- `tp_spline()`, `tp_spline_odds()` and `tp_spline_normal()`
  (`flexsurvspline()`, the flexible parametric models of Royston and
  Parmar 2002): a natural cubic spline of log time, \\s(x) = \gamma_0 +
  \gamma_1 x + \sum_j \gamma\_{j+1} v_j(x)\\ with \\x = \log t\\ and
  flexsurv's term \\v_j\\ for each internal knot, is the log cumulative
  hazard (flexsurv's default `scale = "hazard"`: \\S(t) =
  e^{-e^{s(x)}}\\), the log cumulative odds (`scale = "odds"`: \\S(t) =
  1 / (1 + e^{s(x)})\\) or the probit (`scale = "normal"`: \\S(t) =
  \Phi(-s(x))\\). Without internal knots they are the Weibull,
  log-logistic and lognormal curves.

`time`, `cycle_length` and the parameters must use the same unit of
time: for a curve fitted in months in a model in years, use `time * 12`
and `cycle_length * 12`. A hazard ratio on a proportional hazards curve
is
[`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
of the probability, which is exact (\\S(t)^{HR}\\ gives \\1 - (1 -
tp)^{HR}\\); an acceleration factor divides the scale of an accelerated
failure time curve.

For the PSA, enter the parameters of a fitted curve on the scale on
which they were estimated, usually the log scale: for example
`log_shape` and `log_scale` as normal parameters with their standard
errors and the correlation between them from the fit's covariance matrix
(see [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)),
with `exp(log_shape)` and `exp(log_scale)` in the formula.

A spline curve takes its coefficients `gamma` (`gamma0`, `gamma1`, ...
of `coef(fit)`) and its knots on log time `knots` (`fit$knots`), two
vectors of the same length: two values without internal knots and one
more for each internal knot. In a formula, write each as
[`c()`](https://rdrr.io/r/base/c.html) of numbers or formulas, for
example
`surv_spline(time, c(gamma0, gamma1, gamma2), c(-6.68, -0.24, 2.28))`,
the only place where formulas allow
[`c()`](https://rdrr.io/r/base/c.html); each run keeps its own values.
In R, they can also be matrices with one row per value of `time`, as in
flexsurv. A covariate with coefficient \\\beta\\ adds \\\beta\\ to
`gamma0`; on the hazard scale this is the hazard ratio \\e^{\beta}\\.
For the PSA, give the coefficients normal distributions with the fit's
covariance matrix `vcov(fit)`, which
[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
turns into standard errors and correlations. A spline with sampled
coefficients can decrease somewhere, so that the survival would go up;
the model then stops and names the run.

A fractional polynomial curve (`tp_fp()`, `surv_fp()`; item 159) is one
whose log hazard is \\b_0 + b_1 f(t, p_1) + b_2 g(t)\\, with \\f(t, p) =
t^p\\, or \\\log t\\ for p = 0, and \\g(t) = f(t, p_2)\\, or \\f(t, p_1)
\log t\\ when \\p_2 = p_1\\: the curves of fractional polynomial network
meta-analyses (Jansen 2011), whose coefficients are the reference's plus
a treatment's differences; a first-order curve has b2 = 0. The
cumulative hazard sums the hazard at the middles of equal steps of at
most `step` (one unit of the curve's time by default), as those analyses
derive survival, so the hazard is never taken at time 0; `tp_fp()` sums
over the cycle and `surv_fp()` from time 0. In a partitioned survival
model, `surv_from_tp(tp_fp(...))` builds the curve cycle by cycle,
faster than `surv_fp()` at every cycle.

A mixture cure curve, in which a share `cure` of the cohort never has
the event, is `cure + (1 - cure) * surv_weibull(time, shape, scale)`, or
the same with any other curve for those not cured; the probability of
the event in a cycle is 1 - S(time + cycle_length) / S(time) written
with that curve, as in the examples.

The probability is computed from the difference of the logarithms of the
survival at both ends of the cycle, so it stays accurate where the
survival itself is too small to represent.

The `surv_*()` functions give the survival \\S(t)\\ itself, with the
same parameters: `surv_weibull(time, shape, scale)` is \\e^{-(time /
scale)^{shape}}\\, and so on. They are the curves of partitioned
survival models (see
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)),
where a formula gives the share of the cohort in a state or an earlier
one at each time, such as `surv_weibull(time, shape, scale)` for
progression-free survival; a hazard ratio on a proportional hazards
curve is then a power, `surv_weibull(time, shape, scale)^hr`. They can
also be used in any other formula, for example for the share of the
cohort still on treatment.

## References

Briggs A, Claxton K, Sculpher M. *Decision Modelling for Health Economic
Evaluation*. Oxford University Press; 2006.

Jackson C. flexsurv: a platform for parametric survival modeling in R.
*Journal of Statistical Software*. 2016;70(8):1-33.

Jansen JP. Network meta-analysis of survival data with fractional
polynomials. *BMC Medical Research Methodology*. 2011;11:61.

Latimer N. *NICE DSU Technical Support Document 14: survival analysis
for economic evaluations alongside clinical trials - extrapolation with
patient-level data*. 2011 (updated 2013).

Prentice RL. A log gamma model and its maximum likelihood estimation.
*Biometrika*. 1974;61(3):539-544.

Royston P, Parmar MKB. Flexible parametric proportional-hazards and
proportional-odds models for censored survival data, with application to
prognostic modelling and estimation of treatment effects. *Statistics in
Medicine*. 2002;21(15):2175-2197.

Rutherford MJ, Lambert PC, Sweeting MJ, et al. *NICE DSU Technical
Support Document 21: flexible methods for survival analysis*. 2020.

## Examples

``` r
# Probability of the event in each of the first five annual cycles
tp_weibull(0:4, cycle_length = 1, shape = 1.4, scale = 12)
#> [1] 0.03037149 0.04929452 0.06029950 0.06873436 0.07574474
# The same from the survival function
S <- function(t) pweibull(t, 1.4, 12, lower.tail = FALSE)
1 - S(1:5) / S(0:4)
#> [1] 0.03037149 0.04929452 0.06029950 0.06873436 0.07574474
# Monthly cycles in a model in years
tp_gompertz((0:5) / 12, cycle_length = 1 / 12, shape = 0.08, rate = 0.02)
#> [1] 0.001670837 0.001682004 0.001693245 0.001704562 0.001715953 0.001727421
# A hazard ratio of 0.7 on a proportional hazards curve
apply_hr(tp_weibull_ph(0:4, 1, shape = 1.3, scale = 0.03), hr = 0.7)
#> [1] 0.02078104 0.03024136 0.03525017 0.03894696 0.04194372
# Survival at 0 to 4 years, and with the hazard ratio
surv_weibull_ph(0:4, shape = 1.3, scale = 0.03)
#> [1] 1.0000000 0.9704455 0.9287937 0.8823778 0.8336964
surv_weibull_ph(0:4, shape = 1.3, scale = 0.03)^0.7
#> [1] 1.0000000 0.9792190 0.9496060 0.9161323 0.8804517
# A spline with one internal knot, as coef(fit) and fit$knots give it for
# flexsurvspline(..., k = 1); in a formula,
# tp_spline(time, cycle_length, c(0.119, 1.062, 0.0018), c(-6.68, -0.24, 2.28))
gamma <- c(0.119, 1.062, 0.0018)
knots <- c(-6.68, -0.24, 2.28)
surv_spline(0:4, gamma, knots)
#> [1] 1.00000000 0.37960433 0.14622994 0.05711313 0.02251661
tp_spline(0:4, cycle_length = 1, gamma, knots)
#> [1] 0.6203957 0.6147833 0.6094293 0.6057541 0.6030095
# A mixture cure curve with 20% cured
S <- function(t) 0.2 + 0.8 * surv_weibull(t, shape = 1.2, scale = 3)
1 - S(1:5) / S(0:4)
#> [1] 0.1878170 0.2210797 0.2186478 0.2011665 0.1736417
```
