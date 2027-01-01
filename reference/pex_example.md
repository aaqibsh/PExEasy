# Example PExEasy models

Ready-made models, most of which reproduce published analyses. The
package tests check their base-case results against the published values
or against other packages. Each model's description names its sources:
the publication first and then, where we took the example from another
package's documentation, that package, with thanks to its authors.

## Usage

``` r
pex_example(
  name = c("hiv", "heart_valve", "thr", "tkr", "sick_sicker", "sick_sicker_time",
    "vaccination", "cancer_psm", "cancer_severity", "lines_psm", "diet_tree",
    "migraine_tree", "tegaderm_tree", "screening_tree", "ssd_sim",
    "sick_sicker_microsim", "markov_sim", "thr_sim", "cancer_sim", "exacerbations",
    "ckd_sim", "carers_sim", "ebc_sim", "ipd_sim", "colon_sim", "colon_cycles_sim",
    "scotcvd_sim", "cycles_sim", "no_cycles_sim", "ranges_sim", "ssd_streams_sim",
    "ebc_psa_sim", "beds_sim", "chronic_sim", "clinic_sim")
)
```

## Arguments

- name:

  Name of the example.

## Value

A `pex_model`.

## Details

Markov models:

- `"heart_valve"`: a patient with a prosthetic heart valve (Sonnenberg
  and Beck 1993), who may become disabled and dies at a higher rate once
  disabled: one strategy, three states, 25 yearly cycles counted at
  their ends, no discounting, QALYs only. We took it from the rdecision
  package's vignette "Introduction to the construction of Markov
  models"; the tests give the vignette's QALYs.

- `"hiv"`: HIV/AIDS, zidovudine monotherapy versus zidovudine plus
  lamivudine (Chancellor et al. 1997), as in Briggs, Claxton and
  Sculpher (2006). Four states, annual cycles, 20 years, time-dependent
  treatment effect, costs discounted at 6%, life years undiscounted.

- `"thr"`: total hip replacement, standard versus NP1 prosthesis
  (Briggs, Claxton and Sculpher 2006). Five states, 60 annual cycles,
  age-dependent mortality from a lookup table and a time-dependent
  (Weibull) revision risk. Its probabilistic distributions are those of
  the hesim package's version of the model. Its calibration targets, the
  share in revision surgery after 19 years with each prosthesis, are
  illustrative (those of the heemod package's calibration vignette).

- `"tkr"`: total knee replacement, conventional or computer-assisted
  surgery (Dong and Buxton 2006): nine states, monthly cycles over 10
  years, the costs of operations counted on entering a state, and the
  published probabilistic distributions (gamma counts for the
  transitions, betas for the utilities, gammas for the costs and a
  log-normal effect of computer-assisted surgery). We took it from the
  rdecision package's vignette "Markov model with probabilistic
  sensitivity analysis"; the tests give the vignette's costs, and its
  QALYs, which rdecision discounts half a month less.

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

- `"vaccination"`: a template of a vaccine given once at age 65, with
  made-up values: each year people who are Well may fall ill, which
  costs money and QALYs, kills a few and leaves some with long-term
  effects; the vaccine prevents a share of the illnesses, and its
  protection halves every few years. The app offers it when a new model
  is started.

Partitioned survival:

- `"cancer_psm"`: a partitioned survival model of a new drug for
  advanced cancer, with made-up inputs. Progression-free and overall
  survival with standard care follow Weibull curves, the new drug
  multiplies their hazards by hazard ratios, and it is given until
  progression. Monthly cycles over 20 years. The tests compare it with a
  direct computation from its curves.

- `"cancer_severity"`: `"cancer_psm"` with the analysis settings that
  NICE's severity weight
  ([`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md))
  and a distributional analysis
  ([`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md))
  need: the expected QALYs of the general population of the same
  age (65) and sex (half men) in the United Kingdom, discounted as the
  model's, and 2,000 patients treated a year. The weight of 1.2 brings
  the new drug's ICER under the threshold.

- `"lines_psm"`: the partitioned survival model of hesim's vignette
  "Partitioned survival models" (Incerti and Jansen): three strategies
  for a cancer treated in two lines, with four states from three Weibull
  curves (progression on the first line, progression on the second line,
  death) fitted by
  [`flexsurv::flexsurvreg()`](https://chjackson.github.io/flexsurv/reference/flexsurvreg.html)
  to hesim's `psm4_exdata`, with age, sex and strategy as covariates,
  and annual drug and medical costs. The subgroups are the vignette's
  three patients; with equal weights their population is hesim's mean.
  Undiscounted, it gives hesim's QALYs, life years and drug costs.
  hesim's medical costs differ: its cost regression names the states
  state1 to state3, which hesim matches to its own state names in
  alphabetical order, so that its first state takes the cost of the
  second; this example gives each state its own cost. hesim discounts
  continuously; this example discounts 3% a year at the middle of each
  cycle. The coefficients' standard errors and their larger correlations
  (0.1 or more) give the probabilistic analysis.

Decision trees:

- `"diet_tree"`: a first decision tree, with made-up numbers: people
  with vascular disease are offered a diet or an exercise programme, and
  those whose programme fails need a stent. The probabilities of success
  have beta distributions, and two scenarios set both at their 2.5% or
  97.5% quantiles. We took it from the rdecision package's tutorial
  vignette "Introduction to the construction of decision trees"; the
  tests give the vignette's costs and QALYs, those of the scenarios
  included.

- `"migraine_tree"`: a decision tree of a migraine attack treated with
  oral sumatriptan or with caffeine/ergotamine (Evans et al. 1997), as
  in Briggs, Claxton and Sculpher (2006), Box 2.3: relief, then a
  recurrence or not; without relief, enduring the attack or the
  emergency room, then relief there or a stay in hospital. Drug and
  hospital costs in Canadian dollars, and QALYs of the day of the
  attack. The probability of relief with sumatriptan has the one-way
  range of Evans et al. and an illustrative beta distribution; the other
  inputs are fixed. We took it from the rdecision package's vignette of
  the book's model; the tests reproduce the book's paths and results,
  and the validation article compares them with rdecision.

- `"tegaderm_tree"`: the decision tree of Jenks et al. (2016), a
  chlorhexidine dressing (Tegaderm CHG) or a standard dressing for
  catheters, with the bloodstream and local infections and the
  dermatitis it may prevent; costs only, in pounds. The one-way ranges
  are the 95% intervals of the published distributions, which are not
  set as PSA distributions: their log-normal ratios are fitted to a
  mean, and the value of a log-normal parameter in PExEasy is its
  median. We took it from the rdecision package's vignette "Decision
  tree with PSA (Jenks 2016)"; the tests give the vignette's costs, and
  the validation article its tornado diagram.

- `"screening_tree"`: a template of a one-off screening test, with
  made-up values: the test finds most people with the disease early (its
  sensitivity) and wrongly flags some people free of it (one minus its
  specificity), who then need further tests; without screening, some
  people with the disease are found early by their symptoms. The app
  offers it when a new model is started; the tests compare its results
  with a calculation by hand.

Patient-level simulations (each strategy's model run patient by patient
by PExEasy's simulation engine, adapted from WARDEN):

- `"ssd_sim"`: a Sick-Sicker-Dead model with its names, values, one-way
  ranges and scenarios: 1,000 patients start sick, may become sicker,
  which shortens their remaining life by 20%, and die; the intervention
  lowers the hazard of becoming sicker. We took it from the WARDEN
  package's vignette "Example for a Sick-Sicker-Dead model" (Sanchez
  Alvarez). Its PSA distributions are those of the vignette's PSA. The
  vignette's second scenario lists nine values for eight parameters; its
  eighth value is left out, so the hazard ratio of that scenario is 0.9.
  The tests reproduce the vignette's results exactly with its own code.

- `"sick_sicker_microsim"`: the simple Sick-Sicker microsimulation of
  Krijkamp et al.'s (2018) tutorial: each year a person's next state is
  drawn with [`sample.int()`](https://rdrr.io/r/base/sample.html) from
  the row of a transition matrix, and the costs and QALYs of each year,
  from year 0 to year 30, are counted at its start, discounted at 3%. We
  took it from the tutorial and the code its authors, of the DARTH
  workgroup, published with it. The tests compare its results with the
  exact expected values of the tutorial's cohort model.

- `"markov_sim"`: a cohort Markov model run as a simulation: one patient
  carries the trace of a four-state cohort model through 30 annual
  cycles, and the comparator pays the intervention's cost. We took it
  from the WARDEN package's article "Example for a Markov Model". Each
  cycle's costs and QALYs are set by the event at the cycle's end, so
  they count backward, to the previous event (`accumulate = "backward"`
  in
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md));
  the article counts them forward, so its totals count the starting
  cohort twice and leave out the last cycle. Its event `cycle` is named
  `annual`, as `cycle` is a reserved name. Utilities and costs of 0 are
  fixed in the PSA.

- `"thr_sim"`: the hip replacement model of Briggs, Claxton and
  Sculpher (2006) simulated patient by patient in continuous time, for
  women aged 60, with the parameters at their expected values: the time
  to revision from the model's Weibull regression and death from
  mortality rates that change at 65, 75 and 85, drawn again at each
  event and change of age band. We took it from the hesim package's
  vignette "Time inhomogeneous Markov individual-level models"; the
  tests and the validation article compare its results with hesim's.

- `"cancer_sim"`: the worked example of Incerti and Jansen (2021), a
  cancer model with stable disease, progression and death, comparing two
  new first-line treatments with standard of care in 1,000 patients
  whose age and sex are drawn at the start. From stable disease,
  progression and death follow Weibull curves fitted to hesim's
  simulated data, with the treatment, sex and age acting on their
  scales; after progression, death follows a Weibull curve of the time
  since progression, and nobody lives beyond 100. The second line costs
  more in its first 3 months. A PSA varies the utilities and medical
  costs only. We took it from the paper on the hesim package; the tests
  compare its results with hesim's.

- `"ckd_sim"`: an illustrative simulation, with made-up inputs, of a
  value that changes between events: each patient's eGFR falls along a
  straight line at a slope of their own, which the new drug slows;
  dialysis starts when it reaches 15, at the time
  [`time_to_level()`](https://pexeasy.ipen.page/reference/level_at.md)
  gives, and an acute kidney injury lowers it and brings dialysis
  forward (`change_time`).

- `"carers_sim"`: an illustrative simulation, with made-up inputs, of
  linked patients: people with dementia and their carers, in pairs (the
  setting `group_item`). A carer's quality of life falls while they
  care; when the person with dementia moves into a care home or dies,
  the carer's caring ends (a reaction of the action `"signal"`), and
  when the carer dies, the person moves into a care home sooner
  (`group_count()`).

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
  the 47 that the simulation engine draws at most with it (61 with usual
  care). The probability of a fatal exacerbation has a one-way range of
  0.01 to 0.03 and no PSA distribution, so that a scenario can set it
  to 0. The tests and the validation article compare its results with
  their exact expected values.

- `"ebc_sim"`: early breast cancer: twelve events, first events that
  depend on the patient (remission or an early metastasis), adverse
  events counted from a random stream, each bringing death forward, and
  an instant cost. We took it from the WARDEN package's article "Example
  in Early Breast Cancer". As in the article's code, values are computed
  from flags before the flags change. The tests reproduce its results
  exactly with its own code.

- `"ipd_sim"`: the 500 patients of a trial, whose sex and age the
  formulas read from the patient data with `patient_value()`, times to
  progression and death from Weibull curves fitted to the trial
  (flexsurv coefficients), drawn with seeds made from the patient and
  the run with [`paste0()`](https://rdrr.io/r/base/paste.html), so that
  an adverse event redraws the same patient's time to progression. We
  took it from the WARDEN package's article "Example with IPD trial
  data". The sex and age are drawn once with a fixed seed, as the
  article draws them without one. The tests reproduce its results
  exactly with its own code.

- `"colon_sim"` and `"colon_cycles_sim"`: the colon cancer model of
  Degeling et al. (2025): up to 10 cycles of adjuvant treatment, each
  with a chance of a toxicity, then up to 5 yearly monitoring visits,
  until a recurrence from a log-logistic cure model (`qllogis()`), by
  arm and risk group. We took both from the WARDEN package's article
  that rebuilds the model. `"colon_sim"` is the article's "one to one
  conversion", with an event for each cycle and visit;
  `"colon_cycles_sim"` is its reworked model, whose costs are counted
  per cycle, with the article's probabilistic case drawn by its items in
  a PSA (the coefficients of the survival models from multivariate
  normals). As in the article's code, the reworked model always counts
  10 treatment cycles for the toxicities and its PSA's probabilities of
  a toxicity have half the base values as means. The tests reproduce
  both models and the PSA exactly with the article's code.

- `"scotcvd_sim"`: the Scottish cardiovascular disease (CVD) model of
  Lin and Briggs (2026): 30,000 patients aged 60 have a first event (a
  nonfatal coronary heart disease or cerebrovascular disease event, a
  CVD death or another death) from Gompertz curves of their risk
  factors, and die after a nonfatal one; the treatment lowers the LDL
  and raises the HDL cholesterol. Costs and utilities follow restricted
  cubic splines of the time and the age, averaged month by month by
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) with
  `vectorized = TRUE`, with the coefficients of the article's workbook
  and its calibration. We took it from the WARDEN package's article on
  the model. The article's PSA is left out. The tests reproduce its
  results exactly with its own code.

- `"cycles_sim"` and `"no_cycles_sim"`: a risk of death that grows each
  year, a utility that falls with age and a yearly treatment cost, with
  a yearly event that updates them, or without it, using
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md),
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) and a
  cost counted per cycle. We took both from the WARDEN package's article
  "How to Avoid Using Cycles to Speed Up Model". The tests reproduce the
  results of both versions exactly with the article's code.

- `"ranges_sim"`: seven parameters with base values, PSA distributions
  (the first four vary), one-way ranges and scenarios, in a model of two
  years with a constant utility and cost. We took it from the WARDEN
  package's article "Selecting inputs". The tests reproduce its base
  case, one-way runs and scenarios exactly with the article's own runs.

- `"ssd_streams_sim"`: a Sick-Sicker-Dead model in which each patient's
  times come from two random streams
  ([`random_stream()`](https://pexeasy.ipen.page/reference/random_stream.md),
  `draw_n()`) and a luck adjustment (`set_random_n`) moves the time of
  death of some patients who become sicker. The parameters hold the
  one-way ranges, PSA distributions and scenarios of the source's
  sensitivity analysis. We took it from the WARDEN package's article
  "Example for a Sick-Sicker-Dead model with random streams". The tests
  reproduce its results exactly with its own code.

- `"ebc_psa_sim"`: the early breast cancer model, whose utilities, costs
  and coefficients of the times to events are items that draw their own
  values in a PSA (`if (psa) ...`, with `mvrnorm()`,
  [`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md)
  and [`rnorm()`](https://rdrr.io/r/stats/Normal.html)). We took it from
  the WARDEN package's article "Structural and Parametric Uncertainty".
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  runs its base case again with other patients, as the article does 20
  times for 50, 100, 500 and 1,000 patients, to show the Monte Carlo
  error (which the article calls structural uncertainty); its analysis
  settings run the article's 20 PSA samples. The tests reproduce the
  article's runs, PSA, acceptability curves and EVPI exactly with its
  own code.

- `"beds_sim"`: the patients of a strategy share 650 beds (`resources`,
  with `constrained = TRUE` in
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)),
  asked for with
  [`seize()`](https://pexeasy.ipen.page/reference/seize.md) on becoming
  sicker and released at death; a patient who finds no free bed joins
  the queue and dies sooner, and becomes sicker again, taking a bed,
  when one is freed. We took it from the WARDEN package's article
  "Example for a Resource Constrained Sick-Sicker-Dead model", whose
  item `had_to_queue` is named `queued`. The tests reproduce the
  article's results constrained and not, its one-way analysis and its
  repeated runs exactly with its own code.

- `"clinic_sim"`: an operations example (item 205): 1,400 patients
  arrive at a clinic over a week and wait for one of three doctors; a
  patient who has waited an hour leaves unseen (`leave_queue()`), and
  with nurse triage a nurse resolves some patients first. The scenario
  has four doctors;
  [`pex_resource_use()`](https://pexeasy.ipen.page/reference/pex_resource_use.md)
  gives the doctors' use day by day.

- `"chronic_sim"`: a template of a patient-level simulation with
  illustrative numbers (D243), built as *Build a model step by step*
  builds one: people aged 60 on average, one in five smokers, who may
  fall sick, stay in hospital again and again and die of other causes as
  they age; a new treatment lowers the risk of falling sick; each number
  varies 20% either way in the PSA.

The simulations' earlier names, such as `"warden_ssd"` for `"ssd_sim"`,
still open them.

The probabilistic distributions of the HIV and Sick-Sicker examples are
illustrative approximations of the published ones (with the published
correlation of 0.5 between the two Weibull parameters); the hip
replacement example has those of hesim's version of the model, including
the correlations between its regression coefficients. DSA ranges are the
95% intervals of the distributions, except those of the simulations
taken from WARDEN's documentation, which are their sources' own, and
that of the probability of a fatal exacerbation in `"exacerbations"`.
Each example also has a few illustrative scenarios for
[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md),
which are not part of the publications.

## References

Briggs A, Claxton K, Sculpher M. *Decision Modelling for Health Economic
Evaluation*. Oxford University Press; 2006.

Chancellor JV, Hill AM, Sabin CA, Simpson KN, Youle M. Modelling the
cost effectiveness of lamivudine/zidovudine combination therapy in HIV
infection. *PharmacoEconomics*. 1997;12(1):54-66.

Sonnenberg FA, Beck JR. Markov models in medical decision making: a
practical guide. *Medical Decision Making*. 1993;13(4):322-338.
[doi:10.1177/0272989X9301300409](https://doi.org/10.1177/0272989X9301300409)

Dong H, Buxton M. Early assessment of the likely cost-effectiveness of a
new technology: a Markov model with probabilistic sensitivity analysis
of computer-assisted total knee replacement. *International Journal of
Technology Assessment in Health Care*. 2006;22(2):191-202.
[doi:10.1017/S0266462306051014](https://doi.org/10.1017/S0266462306051014)

Alarid-Escudero F, Krijkamp E, Enns EA, et al. An introductory tutorial
on cohort state-transition models in R using a cost-effectiveness
analysis example. *Medical Decision Making*. 2023;43(1):3-20.

Alarid-Escudero F, Krijkamp E, Enns EA, et al. A tutorial on
time-dependent cohort state-transition models in R using a
cost-effectiveness analysis example. *Medical Decision Making*.
2023;43(1):21-41.

Krijkamp EM, Alarid-Escudero F, Enns EA, Jalal HJ, Hunink MGM,
Pechlivanoglou P. Microsimulation modeling for health decision sciences
using R: a tutorial. *Medical Decision Making*. 2018;38(3):400-422.
[doi:10.1177/0272989X18754513](https://doi.org/10.1177/0272989X18754513)

Evans KW, Boan JA, Evans JL, Shuaib A. Economic evaluation of oral
sumatriptan compared with oral caffeine/ergotamine for migraine.
*PharmacoEconomics*. 1997;12(5):565-577.
[doi:10.2165/00019053-199712050-00007](https://doi.org/10.2165/00019053-199712050-00007)

Jenks M, Craig J, Green W, Hewitt N, Arber M, Sims AJ. Tegaderm CHG IV
securement dressing for central venous and arterial catheter insertion
sites: a NICE medical technology guidance. *Applied Health Economics and
Health Policy*. 2016;14(2):135-149.
[doi:10.1007/s40258-015-0202-5](https://doi.org/10.1007/s40258-015-0202-5)

Degeling K, Karnon J, van de Ven M, Brennan A, Koffijberg H. Discrete
event simulation in R using the 'simmer' package for health economic
modelling: a tutorial and illustration in colon cancer. *Applied Health
Economics and Health Policy*. 2025;23(6):961-975.
[doi:10.1007/s40258-025-00983-8](https://doi.org/10.1007/s40258-025-00983-8)

Lin Z, Briggs A. Beyond the states: developing a discrete event
simulation model using R. *PharmacoEconomics*. 2026;44(4):389-408.
[doi:10.1007/s40273-025-01560-6](https://doi.org/10.1007/s40273-025-01560-6)

Sims A, Keltie K, Cognigni P. rdecision: decision analytic modelling in
health economics. R package version 1.3.1. Vignettes "Introduction to
the construction of Markov models", "Markov model with probabilistic
sensitivity analysis", "Introduction to the construction of decision
trees", "Decision tree with PSA (Jenks 2016)" and the vignette of the
sumatriptan model.

Incerti D, Jansen JP. hesim: health economic simulation modeling and
decision analysis. arXiv:2102.09437; 2021. Its oncology example (section
4.1) and the vignettes "Time inhomogeneous Markov cohort models" and
"Time inhomogeneous Markov individual-level models".

Sanchez Alvarez J, Lemyre G, Aponte Ribero V. WARDEN: Workflows for
Health Technology Assessments in R using Discrete EveNts. R package
version 2.0.6; 2026. Vignette "Example for a Sick-Sicker-Dead model" and
the articles on its website, <https://jsanchezalv.github.io/WARDEN/>.

## Examples

``` r
m <- pex_example("thr")
m
#> PExEasy Markov model: Total hip replacement: NP1 versus standard prosthesis 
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
#>  NP1      97.88     0.045      2,199 792  more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy Status    Compared with ICER 
#>  Standard reference -             -    
#>  NP1      frontier  Standard      2,199
#> 
#> NP1 compared with Standard: costs GBP 97.88 more and gives 0.045 more QALYs:
#> an ICER of GBP 2,199 per QALY gained. At GBP 20,000 per QALY it is
#> cost-effective (incremental net monetary benefit GBP 792).
#> Efficiency frontier: Standard -> NP1.
```
