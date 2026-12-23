# Example PEx Easy models

Ready-made models, most of which reproduce published analyses. The
package tests check their base-case results against the published values
or against other packages.

## Usage

``` r
pex_example(
  name = c("hiv", "thr", "sick_sicker", "sick_sicker_time", "cancer_psm", "warden_ssd",
    "warden_markov", "warden_inputs", "warden_ssd_stream", "warden_ebc",
    "warden_uncertainty", "warden_cycles", "warden_no_cycles", "warden_ipd",
    "warden_colon", "warden_colon_cycles", "warden_ssd_constrained", "warden_scotcvd",
    "migraine_tree", "exacerbations")
)
```

## Arguments

- name:

  Name of the example.

## Value

A `pex_model`.

## Details

- `"hiv"`: HIV/AIDS, zidovudine monotherapy versus zidovudine plus
  lamivudine (Chancellor et al. 1997), as in Briggs, Claxton and
  Sculpher (2006). Four states, annual cycles, 20 years, time-dependent
  treatment effect, costs discounted at 6%, life years undiscounted.

- `"thr"`: total hip replacement, standard versus NP1 prosthesis
  (Briggs, Claxton and Sculpher 2006). Five states, 60 annual cycles,
  age-dependent mortality from a lookup table and a time-dependent
  (Weibull) revision risk. Its calibration targets, the share in
  revision surgery after 19 years with each prosthesis, are illustrative
  (those of heemod's calibration vignette).

- `"sick_sicker"`: the Sick-Sicker model with four strategies (Alarid-
  Escudero et al. 2023), time-independent version. The published
  analysis weights the cohort at each cycle boundary as in its code (a
  version of Simpson's rule); this example uses the trapezoidal rule, so
  its totals are about 2% (costs) and 3% (QALYs) higher, with the same
  conclusions. The tests also reproduce the published results by
  entering those weights as a calculation.

- `"sick_sicker_time"`: the Sick-Sicker model in which the risk of
  becoming Sicker grows with the time spent Sick, with the Weibull
  hazard of the time-dependent tutorial (Alarid-Escudero et al. 2023b),
  and in which becoming Sick costs \$1,000 and 0.01 QALYs and dying
  costs \$2,000. Its formulas use `time_in_state`, so the engine tracks
  how long the cohort has been Sick (tunnel states). Mortality is
  constant, as in the first tutorial, whereas the time-dependent
  tutorial uses a life table, so there are no published results to
  compare with; the tests compare it with the tutorial's tunnel states
  built by hand and with heemod.

- `"cancer_psm"`: a partitioned survival model of a new drug for
  advanced cancer, with made-up inputs. Progression-free and overall
  survival with standard care follow Weibull curves, the new drug
  multiplies their hazards by hazard ratios, and it is given until
  progression. Monthly cycles over 20 years. The tests compare it with a
  direct computation from its curves.

- `"warden_ssd"`: WARDEN's example of a patient-level simulation (the
  vignette "Example for a Sick-Sicker-Dead model", Sanchez Alvarez),
  with its names, values, one-way ranges and scenarios: 1,000 patients
  start sick, may become sicker, which shortens their remaining life by
  20%, and die; the intervention lowers the hazard of becoming sicker.
  Its PSA distributions are those of the vignette's PSA. The vignette's
  second scenario lists nine values for eight parameters; its eighth
  value is left out, so the hazard ratio of that scenario is 0.9. The
  tests reproduce the vignette's results exactly with its own code.

- `"warden_markov"`: WARDEN's article "Example for a Markov Model": one
  patient carries the trace of a four-state cohort model through 30
  annual cycles, and the comparator pays the intervention's cost. Each
  cycle's costs and QALYs are set by the event at the cycle's end, so
  they count backward, to the previous event (`accumulate = "backward"`
  in
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)),
  as in the copy of the article on PEx Easy's website; WARDEN's own
  article counts them forward, so its totals count the starting cohort
  twice and leave out the last cycle. Its event `cycle` is named
  `annual`, as `cycle` is a reserved name. Utilities and costs of 0 are
  fixed in the PSA.

- `"warden_inputs"`: the model of WARDEN's article "Selecting inputs":
  seven parameters with the article's base values, PSA distributions
  (the first four vary), one-way ranges and scenarios, in a model of two
  years with a constant utility and cost. The tests reproduce its base
  case, one-way runs and scenarios exactly with WARDEN's own runs.

- `"warden_ssd_stream"`: WARDEN's article "Example for a
  Sick-Sicker-Dead model with random streams": each patient's times come
  from two random streams
  ([`random_stream()`](https://pexeasy.ipen.page/reference/random_stream.md),
  `draw_n()`) and a luck adjustment (`set_random_n`) moves the time of
  death of some patients who become sicker. The parameters hold the
  one-way ranges, PSA distributions and scenarios of the article's
  sensitivity analysis. The tests reproduce its results exactly with its
  own code.

- `"warden_ebc"`: WARDEN's article "Example in Early Breast Cancer":
  twelve events, first events that depend on the patient (remission or
  an early metastasis), adverse events counted from a random stream,
  each bringing death forward, and an instant cost. As in the article's
  code, values are computed from flags before the flags change. The
  tests reproduce its results exactly with its own code.

- `"warden_uncertainty"`: WARDEN's article "Structural and Parametric
  Uncertainty": the early breast cancer model, whose utilities, costs
  and coefficients of the times to events are items that draw their own
  values in a PSA (`if (psa) ...`, with `mvrnorm()`,
  [`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md)
  and [`rnorm()`](https://rdrr.io/r/stats/Normal.html)), as the
  article's code does.
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  runs its base case again with other patients, as the article does 20
  times for 50, 100, 500 and 1,000 patients, to show the Monte Carlo
  error (which the article calls structural uncertainty); its analysis
  settings run the article's 20 PSA samples. The tests reproduce the
  article's runs, PSA, acceptability curves and EVPI exactly with its
  own code.

- `"warden_cycles"` and `"warden_no_cycles"`: WARDEN's article "How to
  Avoid Using Cycles to Speed Up Model": a risk of death that grows each
  year, a utility that falls with age and a yearly treatment cost, with
  a yearly event that updates them, or without it, using
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md),
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) and a
  cost counted per cycle. The tests reproduce the results of both
  versions exactly with the article's code.

- `"warden_ipd"`: WARDEN's article "Example with IPD trial data": the
  500 patients of a trial, whose sex and age the formulas read from the
  patient data with `patient_value()`, times to progression and death
  from Weibull curves fitted to the trial (the article's flexsurv
  coefficients), drawn with seeds made from the patient and the run with
  [`paste0()`](https://rdrr.io/r/base/paste.html), so that an adverse
  event redraws the same patient's time to progression. The sex and age
  are drawn once with a fixed seed, as the article draws them without
  one. The tests reproduce its results exactly with its own code.

- `"warden_colon"` and `"warden_colon_cycles"`: WARDEN's article on the
  colon cancer model of Degeling et al. (2025): up to 10 cycles of
  adjuvant treatment, each with a chance of a toxicity, then up to 5
  yearly monitoring visits, until a recurrence from a log-logistic cure
  model (`qllogis()`), by arm and risk group. `"warden_colon"` is the
  article's "one to one conversion", with an event for each cycle and
  visit; `"warden_colon_cycles"` is its reworked model, whose costs are
  counted per cycle, with the article's probabilistic case drawn by its
  items in a PSA (the coefficients of the survival models from
  multivariate normals). As in the article's code, the reworked model
  always counts 10 treatment cycles for the toxicities and its PSA's
  probabilities of a toxicity have half the base values as means. The
  tests reproduce both models and the PSA exactly with the article's
  code.

- `"warden_ssd_constrained"`: WARDEN's article "Example for a Resource
  Constrained Sick-Sicker-Dead model": the patients of a strategy share
  650 beds (`resources`, with `constrained = TRUE` in
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)),
  asked for with
  [`seize()`](https://pexeasy.ipen.page/reference/seize.md) on becoming
  sicker and released at death; a patient who finds no free bed joins
  the queue and dies sooner, and becomes sicker again, taking a bed,
  when one is freed. The article's item `had_to_queue` is named
  `queued`. The tests reproduce the article's results constrained and
  not, its one-way analysis and its repeated runs exactly with its own
  code.

- `"warden_scotcvd"`: WARDEN's article on the Scottish cardiovascular
  disease (CVD) model of Lin and Briggs (2026): 30,000 patients aged 60
  have a first event (a nonfatal coronary heart disease or
  cerebrovascular disease event, a CVD death or another death) from
  Gompertz curves of their risk factors, and die after a nonfatal one;
  the treatment lowers the LDL and raises the HDL cholesterol. Costs and
  utilities follow restricted cubic splines of the time and the age,
  averaged month by month by
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) with
  `vectorized = TRUE`, with the coefficients of the article's workbook
  and its calibration. The article's PSA is left out. The tests
  reproduce its results exactly with its own code.

- `"migraine_tree"`: a decision tree of a migraine attack treated with
  oral sumatriptan or with caffeine/ergotamine (Evans et al. 1997), as
  in Briggs, Claxton and Sculpher (2006), Box 2.3, and rdecision's
  vignette of it: relief, then a recurrence or not; without relief,
  enduring the attack or the emergency room, then relief there or a stay
  in hospital. Drug and hospital costs in Canadian dollars, and QALYs of
  the day of the attack. The probability of relief with sumatriptan has
  the one-way range of Evans et al. and an illustrative beta
  distribution; the other inputs are fixed. The tests reproduce the
  book's paths and results; the validation article compares them with
  rdecision.

- `"exacerbations"`: an illustrative simulation, with made-up inputs, of
  a chronic disease with exacerbations, such as chronic obstructive
  pulmonary disease, over 10 years. Each patient's exacerbations come at
  the patient's own rate, from a gamma distribution, so that without
  deaths their counts would follow a negative binomial distribution;
  they are drawn at the start with
  `unlist(draw_tte(1, "poisgamma", ...))`, and the new treatment
  multiplies the rate by 0.75. Each exacerbation costs 1,500, loses 0.02
  QALYs and is fatal with probability 0.02, and patients also die of
  other causes. The strategies share each patient's draws (the seed of
  the exacerbations, the time of death from other causes and the first
  fatal exacerbation, which run items draw for all patients), so the new
  treatment's times are those of usual care stretched by 1/0.75, up to
  the 47 that WARDEN draws at most with it (61 with usual care). The
  probability of a fatal exacerbation has a one-way range of 0.01 to
  0.03 and no PSA distribution, so that a scenario can set it to 0. The
  tests and the validation article compare its results with their exact
  expected values.

The probabilistic distributions of the HIV and Sick-Sicker examples are
illustrative approximations of the published ones (with the published
correlation of 0.5 between the two Weibull parameters); the hip
replacement example has those of hesim's version of the model, including
the correlations between its regression coefficients. DSA ranges are the
95% intervals of the distributions, except those of WARDEN's example,
which are the vignette's, and that of the probability of a fatal
exacerbation in `"exacerbations"`. Each example also has a few
illustrative scenarios for
[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md),
which are not part of the publications.

## References

Briggs A, Claxton K, Sculpher M. *Decision Modelling for Health Economic
Evaluation*. Oxford University Press; 2006.

Chancellor JV, Hill AM, Sabin CA, Simpson KN, Youle M. Modelling the
cost effectiveness of lamivudine/zidovudine combination therapy in HIV
infection. *PharmacoEconomics*. 1997;12(1):54-66.

Alarid-Escudero F, Krijkamp E, Enns EA, et al. An introductory tutorial
on cohort state-transition models in R using a cost-effectiveness
analysis example. *Medical Decision Making*. 2023;43(1):3-20.

Alarid-Escudero F, Krijkamp E, Enns EA, et al. A tutorial on
time-dependent cohort state-transition models in R using a
cost-effectiveness analysis example. *Medical Decision Making*.
2023;43(1):21-41.

Incerti D, Jansen JP. hesim: health economic simulation modeling and
decision analysis. arXiv:2102.09437; 2021. Vignette "Time inhomogeneous
Markov cohort models".

Sanchez Alvarez J, Lemyre G, Aponte Ribero V. WARDEN: Workflows for
Health Technology Assessments in R using Discrete EveNts. R package
version 2.0.6; 2026. Vignette "Example for a Sick-Sicker-Dead model".

Degeling K, Karnon J, van de Ven M, Brennan A, Koffijberg H. Discrete
event simulation in R using the 'simmer' package for health economic
modelling: a tutorial and illustration in colon cancer. *Applied Health
Economics and Health Policy*. 2025;23(6):961-975.
[doi:10.1007/s40258-025-00983-8](https://doi.org/10.1007/s40258-025-00983-8)

Lin Z, Briggs A. Beyond the states: developing a discrete event
simulation model using R. *PharmacoEconomics*. 2026;44(4):389-408.
[doi:10.1007/s40273-025-01560-6](https://doi.org/10.1007/s40273-025-01560-6)

Evans KW, Boan JA, Evans JL, Shuaib A. Economic evaluation of oral
sumatriptan compared with oral caffeine/ergotamine for migraine.
*PharmacoEconomics*. 1997;12(5):565-577.
[doi:10.2165/00019053-199712050-00007](https://doi.org/10.2165/00019053-199712050-00007)

## Examples

``` r
m <- pex_example("thr")
m
#> PEx Easy Markov model: Total hip replacement: NP1 versus standard prosthesis 
#>   Hip replacement model of Briggs, Claxton and Sculpher (2006). Women
#>   aged 60 receive a standard or a new (NP1) prosthesis. The risk of
#>   revision increases with time since surgery (Weibull regression), and
#>   background mortality depends on age (lookup table). The PSA
#>   distributions are those of hesim's version of the model: the five
#>   regression coefficients are drawn together from a multivariate normal
#>   distribution with their published covariance matrix (see the
#>   correlations between parameters). The calibration targets are
#>   illustrative: those of heemod's calibration vignette.
#>   States:      PrimaryTHR, SuccessP, RevisionTHR, SuccessR, Death 
#>   Strategies:  Standard, NP1 
#>   Parameters: 16 (12 with a PSA distribution), calculations: 7
#>   Correlations: 10 pairs of parameters (PSA)
#>   Cycles:     60 of 1 year (horizon 60 years)
#>   Discount:   costs 6%, effects 1.5% (start of cycle); correction: start
#>   Scenarios:   Men, Time horizon 20 years, Discount rates 3.5% 
#>   Calibration: 2 targets, 2 parameters to calibrate
summary(pex_run(m))
#> Results (discounted)
#>  Strategy Cost QALYs  Life years
#>  Standard 512  14.653 18.302    
#>  NP1      610  14.697 18.308    
#> 
#> Compared with Standard (threshold GBP 20,000 per QALY)
#>  Strategy Inc. cost Inc. QALYs ICER  INMB Quadrant                   
#>  NP1      98        0.045      2,199 792  more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy Status    Compared with ICER 
#>  Standard reference -             -    
#>  NP1      frontier  Standard      2,199
#> 
#> NP1 compared with Standard: costs GBP 98 more and gives 0.045 more QALYs: an
#> ICER of GBP 2,199 per QALY gained. At GBP 20,000 per QALY it is
#> cost-effective (incremental net monetary benefit GBP 792).
#> Efficiency frontier: Standard -> NP1.
```
