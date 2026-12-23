# PEx Easy: decision models in the browser

## What PEx Easy is

PEx Easy builds, checks and runs cost-effectiveness models without
writing code: Markov models, partitioned survival models, decision trees
and patient-level simulations (the web version builds simulations, which
then run in R on your computer). It is a point-and-click app that runs
in the browser, and every model it builds is also an R object that the
functions in this article can run, so analysts who prefer code get
exactly the same results.

A Markov cohort model is a *discrete-state, discrete-time* model: a
group of identical people (the cohort) moves between a fixed set of
health states once per cycle. In a partitioned survival model, common in
cancer, survival curves give the share of the cohort in each state
instead. The package also includes WARDEN, by Javier Sanchez Alvarez and
colleagues, which does *discrete event simulation* (DES): it follows
individual people in continuous time. PEx Easy’s patient-level
simulations are run by WARDEN (see [Patient-level
simulations](#patient-level-simulations)); WARDEN’s own articles show
what its functions can do beyond them.

The app is written for two groups:

- health economists who know how to design a model but would rather not
  program one, and
- health researchers who are new to health economics, for whom the app
  explains each step, checks the model as it is built and describes the
  results in words.

## Opening the app

### In your browser, without installing anything

[Open PEx Easy](https://pexeasy.ipen.page/app/index.md) on this website.
The app and R itself run inside the web page (with
[webR](https://docs.r-wasm.org/webr/) and
[Shinylive](https://posit-dev.github.io/r-shinylive/)), so there is
nothing to install and models never leave your computer. The first visit
downloads about 65 MB, so the app can take a minute to start on a slow
connection. Nothing is kept when the page is closed: save the model as a
file first, with *Save* at the top of the app, and open it again with
*Open a saved model* (see [Saving and sharing](#saving-and-sharing)).
The web version needs a recent version of Chrome, Edge, Firefox or
Safari.

### In R

The app needs the `shiny` (1.11.0 or later), `bslib` and `jsonlite`
packages.

``` r

library(PExEasy)
run_pexeasy()                     # starts from a simple template
run_pexeasy(pex_example("hiv"))   # opens a published example
```

[`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
returns the app object instead, for example to host the app on a Shiny
server (`inst/pexeasy/app.R` does this).

The *Build* tab walks through the model in eight steps:

| Step | What you enter |
|----|----|
| 1\. Start | A name, a description and the model type (Markov, partitioned survival, decision tree or patient-level simulation); open an example or a saved model, build a model step by step from questions in plain words (see [Building a model step by step](#building-a-model-step-by-step)), or start a new one: a short dialog asks for the type, the health states, the strategies, the cycle length and the time horizon, and builds the outline of the model |
| 2\. Settings | Cycle length, time horizon, within-cycle correction, discount rates, willingness to pay, currency and comparator |
| 3\. Health states | The states, the share of the cohort that starts in each, which states are death and, optionally, for how many cycles to track the time spent in a state (a partitioned survival model needs only the states, in order, and which one is death) |
| 4\. Strategies | The options being compared; *Add a copy* copies a strategy with all its formulas |
| 5\. Parameters | Inputs with their uncertainty (distribution for the PSA, low and high values for the DSA, and a standard error from a confidence interval), calculations and lookup tables |
| 6\. Transitions | For each strategy, the probability of moving from each state to each other state in one cycle, with a state diagram |
| 6\. Survival curves | Instead of the transitions, in a partitioned survival model: for each strategy, the curve of each alive state (the share of the cohort in it or an earlier state), such as progression-free and overall survival |
| 7\. Costs and utilities | For each strategy, the utility and costs of each state, and one-off costs or QALYs when people enter a state |
| 8\. Check | Errors that stop the model from running, and warnings about unusual values and likely mistakes |

The tables behave like a spreadsheet: type in a cell, press Enter to
move down, paste a block copied from Excel, add and delete rows.
Renaming a state, strategy or cost category updates every table that
uses it, and renaming a parameter, calculation or lookup table updates
every formula that uses it. *Undo* and *Redo* (top right) take back or
repeat the last 100 changes. The base case is recalculated after every
edit and summarized in the Status panel; the *Results*, *Sensitivity*
and *Save and export* tabs hold the full results, the one-way (DSA),
scenario and probabilistic (PSA) analyses, and the downloads.

### Building a model step by step

*Build a model step by step*, in the *Start from* card of *1. Start*, is
for those new to these models. It asks for what a researcher knows, in
the words of their sources, and builds a Markov model from the answers
in eight steps:

1.  The name of the model and the strategies to compare, the first being
    what is done today.
2.  The health states, from the best health to death, starting from a
    common shape (alive or dead; healthy, sick or dead; stages of a
    disease; before and after a cancer progresses), and where everyone
    starts.
3.  The age at the start, whether people also die of other causes, for
    how long the model follows them (their lifetime, to age 100, or a
    number of years) and how often they can change state (the cycle: a
    year, 6 months, 3 months or a month).
4.  The moves between states as studies report them: of 100 people in a
    state at the start of a year, how many are in each other state a
    year later.
5.  What each strategy changes: a hazard ratio for each move, against
    the first strategy.
6.  The yearly cost of care in each state and what each strategy adds,
    the currency and the discount rate.
7.  The quality of life in each state, from 0 (as bad as dead) to 1
    (full health), and the threshold per QALY.
8.  *Is this sensible?*: the model is built and run, and the dialog says
    what it implies before it is created.

*Next* checks each step and says what to change, for example moves from
a state that add up to more than 100 of 100, or a quality of life
above 1. The review describes each strategy in words, without
discounting: the years lived on average and in full health, when half of
the people have died, the share alive at the end, the years in each
state and the average cost. Below, it points to answers worth a second
look, such as a state that nobody reaches, a hazard ratio above 1 or a
quality of life that is higher in a worse state. *Back* goes back to
change an answer, and the answers are kept when the dialog is closed and
opened again.

*Create* opens the model like any other (the app asks first if the
current model has unsaved changes). Each answer is a parameter whose
description holds its question, and the conversions are formulas that
can be read and changed: the numbers of 100 people a year become
probabilities in a cycle with
[`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
a hazard ratio multiplies the rate of its move with
[`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
and the costs a year are counted per cycle. Death from other causes
comes first, so the deaths of step 4 are those of the disease; its risk
doubles every 8 years of age, as in people ([Finch, Pike and Witten
1990](https://doi.org/10.1126/science.2392680)). Every number is fixed:
give the uncertainty of each one in *5. Parameters* before a
probabilistic analysis.

### Two views: guided and expert

The first visit asks for a view, which the browser remembers; *Guided*
and *Expert* at the top of the page switch between them at any time. The
two views are the same app, with the same pages:

- The **expert view** shows every option.
- The **guided view** adds a short note to each step on what to enter,
  and to each page of results on how to read it. It also hides a few
  options that a first model rarely needs: correlations between
  parameters (*5. Parameters*), the expected loss and value of
  information analyses (*Sensitivity* \> *Probabilistic (PSA)*), the R
  script (*Save and export*) and, in patient-level simulations, values
  that accrue over time counted backward (*2. Settings*).

Both views build the same models and give the same results. A model that
uses a hidden option, such as the THR example with its correlated
parameters, keeps it in the guided view, and the Status panel says which
options are in use and where to find them.

## The same model in R

Three published models are included as examples: `"hiv"` (Chancellor et
al. 1997), `"thr"` (total hip replacement) and `"sick_sicker"` (the
Sick-Sicker model with four strategies).

``` r

library(PExEasy)
m <- pex_example("hiv")
m
#> PEx Easy Markov model: HIV: combination versus monotherapy 
#>   Zidovudine monotherapy versus zidovudine plus lamivudine in HIV
#>   (Chancellor et al. 1997), as in Briggs, Claxton and Sculpher (2006).
#>   Transition probabilities come from counts of annual transitions
#>   (sampled as a Dirichlet distribution in the PSA). Lamivudine is given
#>   for 2 years, during which combination therapy reduces the risk of
#>   progression. Effects are life years (utility 1 in every living
#>   state). Costs and SEs of the cost parameters are illustrative for the
#>   PSA, and so is the budget table (the people who start each strategy
#>   each year).
#>   States:      CD4 200-500, CD4 below 200, AIDS, Death 
#>   Strategies:  Monotherapy, Combination 
#>   Parameters: 15 (13 with a PSA distribution), calculations: 10
#>   Cycles:     20 of 1 year (horizon 20 years)
#>   Discount:   costs 6%, effects 0% (end of cycle); correction: end
#>   Scenarios:   Time horizon 10 years, Lamivudine for 3 years, Discount rates 3.5% 
#>   Budget table: 5 years of people starting the strategies
```

[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
lists errors, which stop a model from running, and warnings: values that
are unusual but may be intended, and mistakes that leave a model valid
but change its results, such as a parameter that no formula uses, a cost
per cycle in a dead state or a copied strategy that was never edited.
[`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md)
goes further and lists what a sound model may still lack before its
results are used. Each task is done, to do or to check, such as giving
uncertain parameters a distribution or, for a model with survival
curves, comparing them with observed data. The app’s Status panel shows
the tasks left as *Next steps*.

``` r

pex_checklist(m)
#> Checklist: 0 to do, 2 to check, 6 done
#> 
#> To check:
#>   Give uncertain parameters a distribution (Build > 5. Parameters): 2
#>     parameters are fixed in the PSA: 'c_zido' and 'c_lami'. Give each a
#>     distribution unless its value is certain, such as a list price.
#>   Review the warnings (Build > 8. Check): 2 warnings point to values that may
#>     be intended or to likely mistakes.
#> 
#> Done:
#>   Name the model (Build > 1. Start): The model is called 'HIV: combination
#>     versus monotherapy'.
#>   Compare two or more strategies (Build > 4. Strategies): The model compares
#>     2 strategies.
#>   Give the source of each parameter (Build > 5. Parameters): Every parameter
#>     has a description.
#>   Give each alive state a utility (Build > 7. Costs and utilities): Every
#>     alive state has a utility in every strategy.
#>   Add costs (Build > 7. Costs and utilities): 3 states have costs.
#>   Fix the errors (Build > 8. Check): The model has no errors.
```

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) runs the
base case and [`summary()`](https://rdrr.io/r/base/summary.html) adds
the incremental analysis and a plain-language reading of the results.

``` r

res <- pex_run(m)
summary(res)
#> Results (discounted)
#>  Strategy    Cost   QALYs Life years
#>  Monotherapy 44,663 7.991 7.991     
#>  Combination 50,602 8.937 8.937     
#> 
#> Compared with Monotherapy (threshold GBP 20,000 per QALY)
#>  Strategy    Inc. cost Inc. QALYs ICER  INMB   Quadrant                   
#>  Combination 5,938     0.946      6,276 12,985 more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy    Status    Compared with ICER 
#>  Monotherapy reference -             -    
#>  Combination frontier  Monotherapy   6,276
#> 
#> Combination compared with Monotherapy: costs GBP 5,938 more and gives 0.946
#> more QALYs: an ICER of GBP 6,276 per QALY gained. At GBP 20,000 per QALY it
#> is cost-effective (incremental net monetary benefit GBP 12,985).
#> Efficiency frontier: Monotherapy -> Combination.
```

``` r

pex_plot_trace(res)
```

![](pexeasy_files/figure-html/unnamed-chunk-6-1.png)

With more than two strategies,
[`pex_plot_frontier()`](https://pexeasy.ipen.page/reference/pex_plots.md)
draws the full incremental analysis: the strategies on the efficiency
frontier are joined by a line and the others are open circles. In the
Sick-Sicker example, strategy A is dominated by B, which costs less and
gives more QALYs:

``` r

pex_plot_frontier(pex_run(pex_example("sick_sicker")))
```

![](pexeasy_files/figure-html/unnamed-chunk-7-1.png)

[`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)
gives the results of every shorter time horizon from the same run.
Nothing that happens in a cycle of a Markov cohort model depends on the
cycles after it, so the results with a horizon of k cycles are the
totals of the first k cycles. In the HIV example, lamivudine is given
for the first two years and its benefit comes later: at GBP 20,000 per
QALY, combination therapy has the highest net monetary benefit from a
horizon of 4 years.

``` r

h <- pex_horizon(res)
h[h$optimal & h$cycle <= 6, c("years", "strategy", "nmb")]
#>    years    strategy      nmb
#> 1      1 Monotherapy 14650.55
#> 2      2 Monotherapy 28537.64
#> 3      3 Monotherapy 41382.04
#> 24     4 Combination 53132.52
#> 25     5 Combination 65013.94
#> 26     6 Combination 75606.79
pex_plot_horizon(h, currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-8-1.png)

[`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)
breaks the results down by health state, as health technology assessment
submissions report them. In the HIV example, almost all the life years
gained with combination therapy are spent in the first state (CD4
200-500), where its extra drug costs also fall, and slightly fewer are
spent with AIDS:

``` r

pex_by_state(res, "ly")
#>           state Monotherapy Combination Combination vs Monotherapy
#> 1   CD4 200-500    2.586282    3.497099                 0.91081695
#> 2 CD4 below 200    1.724384    1.772605                 0.04822101
#> 3          AIDS    3.680541    3.667685                -0.01285571
#> 4         Death    0.000000    0.000000                 0.00000000
#> 5         Total    7.991207    8.937389                 0.94618225
pex_by_state(res, "cost")
#>           state Monotherapy Combination Combination vs Monotherapy
#> 1   CD4 200-500   10722.725   17457.915                  6735.1899
#> 2 CD4 below 200    7026.123    7407.284                   381.1614
#> 3          AIDS   26914.606   25736.452                 -1178.1536
#> 4         Death       0.000       0.000                     0.0000
#> 5         Total   44663.454   50601.651                  5938.1978
```

### Building a model from scratch

A model is a set of small tables. This two-state model compares usual
care with a new drug that lowers the risk of death:

``` r

m2 <- pex_model(
  name = "Two-state example",
  settings = pex_settings(n_cycles = 40, wtp = 30000),
  states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0),
                      dead = c(FALSE, TRUE)),
  strategies = c("Usual care", "New drug"),
  parameters = data.frame(
    name = c("p_death", "hr", "c_drug", "u_alive"),
    value = c(0.1, 0.7, 2000, 0.8),
    dist = c("beta", "lognormal", "fixed", "beta"),
    se = c(0.01, 0.1, NA, 0.05)),
  transitions = data.frame(
    strategy = c(NA, "Usual care", "New drug", NA),
    from = c("Alive", "Alive", "Alive", "Dead"),
    to = c("Alive", "Dead", "Dead", "Dead"),
    expression = c("C", "p_death", "apply_hr(p_death, hr)", "1")),
  state_values = data.frame(
    strategy = c(NA, "Usual care", "New drug"),
    state = "Alive", value = c("utility", "cost", "cost"),
    expression = c("u_alive", "500", "500 + c_drug"))
)
summary(pex_run(m2))
#> Results (discounted)
#>  Strategy   Cost   QALYs Life years
#>  Usual care 3,628  5.805 7.256     
#>  New drug   23,210 7.427 9.284     
#> 
#> Compared with Usual care (threshold GBP 30,000 per QALY)
#>  Strategy Inc. cost Inc. QALYs ICER   INMB   Quadrant                   
#>  New drug 19,582    1.622      12,071 29,086 more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy   Status    Compared with ICER  
#>  Usual care reference -             -     
#>  New drug   frontier  Usual care    12,071
#> 
#> New drug compared with Usual care: costs GBP 19,582 more and gives 1.622 more
#> QALYs: an ICER of GBP 12,071 per QALY gained. At GBP 30,000 per QALY it is
#> cost-effective (incremental net monetary benefit GBP 29,086).
#> Efficiency frontier: Usual care -> New drug.
```

A few conventions to keep in mind:

- `C` in a transition means “everyone who does not move elsewhere”: one
  minus the other probabilities in the row.
- A row with `strategy = NA` applies to every strategy without its own
  row.
- Utilities are annual weights and are multiplied by the cycle length;
  costs are per cycle.
- Formulas can use parameters, calculations, `cycle` (1, 2, …), `time`
  (years at the start of the cycle), `cycle_length`, `lookup(table, x)`,
  helpers such as
  [`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  and
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  (see
  [`?pex_conversions`](https://pexeasy.ipen.page/reference/pex_conversions.md)),
  and [`plogis()`](https://rdrr.io/r/stats/Logistic.html) and
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html), which turn a logit
  or a probit into a probability, such as `plogis(b0 + b_age * age)`
  from a logistic regression.
- Transitions and the values of a state can also depend on how long
  people have been in their current state: `cycle_in_state` is 1 in the
  first cycle in the state, and `time_in_state` is the time spent there
  before the cycle starts, in years. For example,
  `ifelse(cycle_in_state == 1, c_surgery, c_follow_up)` is a cost of the
  first cycle after surgery. PEx Easy then follows the cohort in that
  state by the time spent there, as tunnel states do, over the whole
  time horizon or up to the number of cycles in the states table’s
  `max_cycle_in_state`, after which the values of that last cycle
  continue. The example `pex_example("sick_sicker_time")` uses it.
- Risks from a parametric survival curve:
  `tp_weibull(time, cycle_length, shape, scale)` is the probability of
  the event in the cycle from a Weibull curve S, 1 − S(time +
  cycle_length) / S(time), and
  [`tp_exponential()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_weibull_ph()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_gompertz()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_loglogistic()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_lognormal()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_gamma()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`tp_gengamma()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  do the same for the other usual curves, with the parameters as
  flexsurv reports them (see
  [`?pex_survival`](https://pexeasy.ipen.page/reference/pex_survival.md)).
  [`tp_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`tp_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  take a Royston-Parmar spline curve fitted with flexsurv’s
  [`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html)
  on its hazard, odds or normal scale, with its coefficients and its
  knots each written as `c(...)`, as in
  `tp_spline(time, cycle_length, c(g0, g1, g2), c(-6.68, -0.24, 2.28))`.
  With `time_in_state` instead of `time`, the curve starts when people
  enter the state;
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  of the probability applies a hazard ratio.
- A state with two or more ways out, such as progression and death,
  needs for each way the probability of leaving by it while the others
  compete. From each way’s probability alone, such as from a curve of
  each, `competing_prob(p_progress, p_death)` is the probability of
  progressing in the cycle and `competing_prob(p_death, p_progress)`
  that of dying, so that no one leaves twice. From the shares of a
  cohort that left by each way over a period, as in a study of 124
  candidates for a heart transplant of whom 92 had one and 23 died
  within 3 years,
  `rescale_competing(92 / 124, 23 / 124, from = 3, to = cycle_length)`
  is the probability of a transplant in a cycle;
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  of each share on its own would leave 23 candidates after 3 years
  instead of 9 (Gidwani and Russell 2020). In a PSA, shares drawn each
  on its own can add up to more than 1, which stops the analysis: draw
  instead the share that left, `q_left` (115 of 124), and the
  transplants’ part of it, `part` (92 of 115), each from a beta
  distribution, and give
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  the shares `q_left * part` and `q_left * (1 - part)`.

Every strategy starts with the shares in the states table’s `initial`
column unless it has starting shares of its own in `initial_shares`: a
row per state with a number or a formula, where a state without a row
starts with no one and `C` is everyone else. This suits a strategy whose
cohort a test or an operation changes before the model starts. If the
new drug above were given after an operation that 1% of patients do not
survive, its cohort would start with 1% dead:

``` r

m_op <- m2
m_op$initial_shares <- data.frame(strategy = "New drug", state = c("Alive", "Dead"),
                                  expression = c("C", "0.01"))
summary(pex_run(m_op))
#> Results (discounted)
#>  Strategy   Cost   QALYs Life years
#>  Usual care 3,628  5.805 7.256     
#>  New drug   22,978 7.353 9.191     
#> 
#> Compared with Usual care (threshold GBP 30,000 per QALY)
#>  Strategy Inc. cost Inc. QALYs ICER   INMB   Quadrant                   
#>  New drug 19,350    1.548      12,500 27,090 more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy   Status    Compared with ICER  
#>  Usual care reference -             -     
#>  New drug   frontier  Usual care    12,500
#> 
#> New drug compared with Usual care: costs GBP 19,350 more and gives 1.548 more
#> QALYs: an ICER of GBP 12,500 per QALY gained. At GBP 30,000 per QALY it is
#> cost-effective (incremental net monetary benefit GBP 27,090).
#> Efficiency frontier: Usual care -> New drug.
```

The shares are worked out once for each run, before the first cycle, so
they cannot use `cycle`, `time` or the time spent in a state. Those who
start in a state have not entered it, so its one-off values on entry do
not apply to them. In the app, the strategy chosen on *6. Transitions*
has a grid *Starting shares in this strategy* below its transitions.

The costs and QALYs of what happens before the first cycle, such as the
operation itself, go in `start_values`: for each strategy and state, the
cost or QALYs of each person who starts there. They are counted once,
without discounting and outside the within-cycle correction. The hip
replacement example counts each prosthesis as a cost of the state of the
primary operation, which everyone leaves after one cycle, so the
trapezoidal correction would count half of it; as a value at the start
it is counted in full:

``` r

thr_trap <- pex_example("thr")
thr_trap$settings$correction <- "trapezoid"
thr_start <- thr_trap
sv <- thr_start$state_values
thr_start$state_values <- sv[!(sv$state == "PrimaryTHR" & sv$value == "cost"), ]
thr_start$start_values <- data.frame(strategy = c("Standard", "NP1"), state = "PrimaryTHR",
                                     value = "cost", expression = c("c_standard", "c_np1"))
data.frame(strategy = thr_trap$strategies$name,
           `cost, prosthesis halved` = pex_run(thr_trap)$summary$cost,
           `cost, prosthesis at the start` = pex_run(thr_start)$summary$cost,
           check.names = FALSE)
#>   strategy cost, prosthesis halved cost, prosthesis at the start
#> 1 Standard                318.9867                      515.9867
#> 2      NP1                321.7509                      611.2509
```

[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) gives them
in `start_values` and includes them in the first cycle of its results by
cycle, so every time horizon and the first year of a budget impact count
them. They are worked out once for each run, as the starting shares are,
and cannot use the time. In the app they are under *One-off costs and
QALYs at the start* on *7. Costs and utilities*.

A parameter with a normal, beta, gamma or lognormal distribution needs a
standard error. When a study reports a confidence interval instead,
[`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md)
gives the standard error that matches it. The relative risk of 0.509 in
the HIV example has a 95% confidence interval of 0.365 to 0.710 and a
lognormal distribution, whose standard error is on the log scale:

``` r

pex_se_from_ci(0.365, 0.710, "lognormal")
#> [1] 0.1697398
```

For the other three distributions the standard error is the width of the
interval divided by 2 × 1.96. On the app’s Parameters page, *Standard
error from a confidence interval* does the same, shows the interval of
the distribution with that standard error, and can also use the limits
as the DSA range.

Parameters estimated together, such as the shape and scale of a fitted
survival curve or the coefficients of a regression, should be drawn
together in the probabilistic analysis.
[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
takes their covariance matrix, for example
[`vcov()`](https://rdrr.io/r/stats/vcov.html) of a flexsurv fit, and
sets their standard errors and the correlations between them. The rows
of a lognormal parameter are of its logarithm, as flexsurv gives the
shape and scale. For the progression-free survival curve of the
partitioned survival example (see the next section):

``` r

v <- matrix(c(0.0064, -0.002, -0.002, 0.0025), 2, 2,
            dimnames = rep(list(c("pfs_shape", "pfs_scale")), 2))
psm_cov <- pex_set_covariance(pex_example("cancer_psm"), v)
psm_cov$parameters[1:2, c("name", "dist", "se")]
#>        name      dist   se
#> 1 pfs_shape lognormal 0.08
#> 2 pfs_scale lognormal 0.05
psm_cov$correlations
#>   parameter_1 parameter_2 correlation
#> 1    os_shape    os_scale        -0.3
#> 2   pfs_shape   pfs_scale        -0.5
```

The hip replacement example sets its five regression coefficients from
their published covariance matrix this way. In the app, *Paste a matrix*
under *Correlations between parameters* does the same with a matrix
copied from a spreadsheet, a CSV file or R.

Other packages may give a distribution differently. heemod’s
`lognormal(mean, sdlog)` is given by its mean, whereas the value of a
lognormal parameter in PEx Easy is its median, mean × exp(-sdlog²/2),
with sdlog as its standard error. heemod’s `multinomial()` of the counts
of a row of transitions (a Dirichlet distribution) is a gamma parameter
for each count, with the count as its value and its square root as its
standard error, and calculations that divide each count by their total,
as in the HIV example. PEx Easy has no binomial distribution: for
heemod’s `binomial(prob, size)`, the share of successes in `size`
trials, a beta distribution with the same mean and standard error,
√(prob (1 - prob) / size), is the usual choice. The validation article
reproduces two of heemod’s probabilistic analyses this way, except that
it draws heemod’s binomial shares exactly, through a lookup table.

dampack’s `gen_psa_samp()` gives a beta distribution by its parameters
`a, b`, with the mean a / (a + b) and the standard error √(a b / ((a +
b)² (a + b + 1))); a gamma distribution by `shape, scale`, with the mean
shape × scale and the standard error √shape × scale; and a log-normal
distribution by its `mean, sd`, which in PEx Easy is the value mean /
√(1 + cv²) and the standard error √log(1 + cv²), with cv = sd / mean.
PEx Easy has no truncated normal distribution, which dampack’s vignette
on generating a PSA uses for utilities: a beta distribution with the
same mean and standard error is the usual choice for a utility. The
validation article runs that vignette on dampack’s own draws, given to
PEx Easy as a set of samples.

### Partitioned survival models

In a partitioned survival model, common in oncology, survival curves
give the share of the cohort in each state directly, without transition
probabilities. A model with `type = "psm"` has a `curves` table with a
curve for each alive state, in the order of the states: the curve of a
state is the share of the cohort in that state or an earlier one. With
the states Progression-free, Progressed and Death, the curve of
Progression-free is progression-free survival and the curve of
Progressed is overall survival. The share in Progressed is then overall
minus progression-free survival, and Death has the rest. The functions
[`surv_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md),
[`surv_lognormal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
and so on give S(t) of the usual parametric curves, with flexsurv’s
parameters (see
[`?pex_survival`](https://pexeasy.ipen.page/reference/pex_survival.md)),
[`surv_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md)
and its odds and normal forms give spline curves, and `^ hr` applies a
hazard ratio. The example `"cancer_psm"` compares a new drug with
standard care:

``` r

psm <- pex_example("cancer_psm")
psm$curves[, c("strategy", "state", "expression")]
#>        strategy            state
#> 1 Standard care Progression-free
#> 2 Standard care       Progressed
#> 3      New drug Progression-free
#> 4      New drug       Progressed
#>                                        expression
#> 1        surv_weibull(time, pfs_shape, pfs_scale)
#> 2          surv_weibull(time, os_shape, os_scale)
#> 3 surv_weibull(time, pfs_shape, pfs_scale)^hr_pfs
#> 4    surv_weibull(time, os_shape, os_scale)^hr_os
psm_res <- pex_run(psm)
summary(psm_res)
#> Results (discounted)
#>  Strategy      Cost   QALYs Life years
#>  Standard care 42,052 1.467 2.305     
#>  New drug      55,704 1.891 2.901     
#> 
#> Compared with Standard care (threshold GBP 30,000 per QALY)
#>  Strategy Inc. cost Inc. QALYs ICER   INMB Quadrant                   
#>  New drug 13,652    0.425      32,158 -916 more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy      Status    Compared with ICER  
#>  Standard care reference -             -     
#>  New drug      frontier  Standard care 32,158
#> 
#> New drug compared with Standard care: costs GBP 13,652 more and gives 0.425
#> more QALYs: an ICER of GBP 32,158 per QALY gained. At GBP 30,000 per QALY it
#> is not cost-effective (incremental net monetary benefit -GBP 916).
#> Efficiency frontier: Standard care -> New drug.
```

[`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
draws the curves of every strategy as the model uses them, and
[`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md)
gives their medians, their means over the time horizon and the share
left at its end, to compare with the trial and to judge the
extrapolation. The mean of overall survival is the undiscounted life
years. A Markov model has overall survival (the share alive) only.

``` r

pex_plot_survival(psm_res)
```

![](pexeasy_files/figure-html/unnamed-chunk-16-1.png)

``` r

pex_survival_summary(psm_res)
#>                      curve      strategy   median     mean       at_end
#> 1         Progression-free Standard care 0.820784 1.024685 4.950158e-17
#> 2         Progression-free      New drug 1.234873 1.541799 1.647295e-10
#> 3 Alive (overall survival) Standard care 1.890686 2.474474 2.905373e-05
#> 4 Alive (overall survival)      New drug 2.427852 3.176934 3.957322e-04
```

The curves are evaluated at the cycle boundaries, where `time` is the
time since the start in years; costs and utilities see `time` at the
start of the cycle, as in a Markov model. One-off values are possible
only for the dead state, whose newcomers in a cycle are the people who
died in it: the curves do not say who enters the other states. A curve
that goes up stops the run. A curve above the curve of a later state,
such as progression-free survival above overall survival, is lowered to
that curve, with a warning. The sensitivity, scenario, probabilistic and
value of information analyses work as for Markov models. In the app,
choose *Partitioned survival* as the model type on the Start page; step
6 then asks for the survival curves instead of the transitions, with a
plot of the curves under them; the *Survival* card of the Results page
shows the curves of any model with their medians and means.

### Comparing survival with observed data

A survival curve typed in with parameters in another parametrization or
other time units than its formula expects can still look plausible on
its own; drawn over the data it was fitted to, the mistake shows at
once. A model can therefore keep observed survival, such as the
Kaplan-Meier estimates of a trial, in its `observed` table, one row per
point: the strategy, the curve (`"Overall survival"`, also when left
empty, or in a partitioned survival model an alive state, for the curve
of that state or an earlier one), the time in years and the survival as
a share. The data change no result:
[`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
draws them over the curves and
[`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md)
gives the largest difference between the model and the observed points
within the time horizon.

Overall survival in the North Central Cancer Treatment Group trial of
advanced lung cancer, the `lung` data of the survival package, makes an
example with real data: the Weibull curve that flexsurv fits to it, in
years, against the Kaplan-Meier estimates every three months.

``` r

lung_os <- survival::Surv(survival::lung$time / 365.25, survival::lung$status == 2)
fit <- flexsurv::flexsurvreg(lung_os ~ 1, dist = "weibull")
km <- summary(survival::survfit(lung_os ~ 1), times = seq(0, 2.5, by = 0.25))
lung_model <- pex_model(
  name = "NCCTG lung cancer trial", type = "psm",
  settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120),
  states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
  strategies = "Trial cohort",
  parameters = data.frame(name = c("shape", "scale"), value = unname(fit$res[, "est"])),
  curves = data.frame(state = "Alive", expression = "surv_weibull(time, shape, scale)"),
  state_values = data.frame(state = "Alive", value = "utility", expression = "1"),
  observed = data.frame(strategy = "Trial cohort", time = km$time, survival = km$surv))
lung_res <- pex_run(lung_model)
pex_plot_survival(lung_res)
```

![](pexeasy_files/figure-html/unnamed-chunk-17-1.png)

``` r

pex_compare_observed(lung_res)
#>                      curve     strategy points last_time largest_difference
#> 1 Alive (overall survival) Trial cohort     11       2.5         0.02338511
#>   at_time
#> 1       1
```

The curve stays within 2.3 percentage points of the estimates. The
survival package’s
[`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) fits the
same curve but reports 1/shape as its scale; taken for the shape, it
gives a curve that falls too fast at first and too slowly later, 15
percentage points below the data at three months:

``` r

wrong <- lung_model
wrong$parameters$value[1] <- survival::survreg(lung_os ~ 1, dist = "weibull")$scale
pex_compare_observed(pex_run(wrong))
#>                      curve     strategy points last_time largest_difference
#> 1 Alive (overall survival) Trial cohort     11       2.5         -0.1518904
#>   at_time
#> 1    0.25
```

A spline curve is entered the same way, with the coefficients and the
knots of a
[`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html)
fit, here as parameters so that the formula shows their names. Its
coefficients are correlated: for a probabilistic analysis they get
normal distributions, and
[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
takes their standard errors and correlations from the fit’s covariance
matrix. Like `wrong`, the spline model is the lung model edited in R:
every function reads an edited model as
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) would,
so the new parameters table needs only the columns it uses, and a
misspelled column or setting is ignored with a warning.

``` r

spline_fit <- flexsurv::flexsurvspline(lung_os ~ 1, k = 1)
spline_model <- lung_model
spline_model$name <- "NCCTG lung cancer trial, spline curve"
spline_model$parameters <- data.frame(
  name = c("gamma0", "gamma1", "gamma2", "k_min", "k_1", "k_max"),
  value = unname(c(coef(spline_fit), spline_fit$knots)),
  dist = rep(c("normal", "fixed"), each = 3))
spline_model$curves$expression <-
  "surv_spline(time, c(gamma0, gamma1, gamma2), c(k_min, k_1, k_max))"
spline_model <- pex_set_covariance(spline_model, vcov(spline_fit))
spline_compare <- pex_compare_observed(pex_run(spline_model))
spline_compare
#>                      curve     strategy points last_time largest_difference
#> 1 Alive (overall survival) Trial cohort     11       2.5         0.02904842
#>   at_time
#> 1       1
```

The spline with one internal knot is no closer to these data than the
Weibull curve (2.9 percentage points at most, and an AIC of 366.0
against 364.5), so the simpler curve is the better choice here. Splines
pay off when the hazard changes shape over time in a way the standard
curves cannot follow.

In the app, *Compare with observed survival* in the *Survival* card of
the Results page takes the points, which can be pasted from a
spreadsheet, and shows the comparison under them; the plots of the card
and of the *Survival curves* step draw them. Rows that cannot be used,
such as a survival of 85 for 85%, are warnings in *Check* and are left
out.

### Curves from fitted models

Entering a fitted curve by hand, as above, means copying each estimate,
taking some back from the log scale, writing the effect of each
covariate into the right parameter and copying the covariance matrix.
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
reads all of it from a curve fitted with flexsurv’s
[`flexsurvreg()`](https://chjackson.github.io/flexsurv/reference/flexsurvreg.html)
(exponential, Weibull, Gompertz, log-logistic, lognormal, gamma or
generalized gamma) or
[`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html).
It gives a parameter for each estimate, on the scale flexsurv estimated
it on, with the standard errors and correlations of the fit, and the
formulas of the curve for each covariate pattern: a survival for
partitioned survival models and a probability per cycle for Markov
models. In the Veterans’ Administration lung cancer trial, the `veteran`
data of the survival package, 137 people were randomized to a standard
or a test chemotherapy. A Weibull curve with the arm as a covariate
gives the curves of both:

``` r

vet <- data.frame(years = survival::veteran$time / 365.25,
                  died = survival::veteran$status == 1,
                  arm = factor(survival::veteran$trt, 1:2, c("Standard", "Test")))
vet_fit <- flexsurv::flexsurvreg(survival::Surv(years, died) ~ arm, data = vet,
                                 dist = "weibull")
vet_curves <- pex_survival_fit(vet_fit, "os")
vet_curves
#> Survival curve 'os': Weibull, fitted in years; formulas on the clock 'time'
#> 137 people, 128 events; log-likelihood 7.21, AIC -8.42, BIC 0.34
#> 
#>        name      dist     value        se
#>    os_shape lognormal 0.8534060 0.0673226
#>    os_scale lognormal 0.3227370 0.1479010
#>  os_armTest    normal 0.0478343 0.2078970
#> 
#> 3 correlations between the parameters
#> 
#> arm = Standard
#>   survival:    surv_weibull(time, os_shape, os_scale)
#>   probability: tp_weibull(time, cycle_length, os_shape, os_scale)
#> 
#> arm = Test
#>   survival:    surv_weibull(time, os_shape, os_scale * exp(os_armTest))
#>   probability: tp_weibull(time, cycle_length, os_shape, os_scale * exp(os_armTest))
```

As in flexsurv, the test arm multiplies the scale by `exp(os_armTest)`,
so each formula gives flexsurv’s curve for its arm exactly.
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
adds the parameters and their correlations to a model whose curves take
the formulas, here with the Kaplan-Meier estimates of each arm as
observed survival:

``` r

km <- summary(survival::survfit(survival::Surv(years, died) ~ arm, data = vet),
              times = seq(0, 2, by = 0.25))
vet_base <- pex_model(
  name = "Veterans' Administration lung cancer trial", type = "psm",
  settings = pex_settings(cycle_length = 1 / 12, n_cycles = 60),
  states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
  strategies = levels(vet$arm),
  curves = data.frame(strategy = vet_curves$formulas$arm, state = "Alive",
                      expression = vet_curves$formulas$survival),
  state_values = data.frame(state = "Alive", value = "utility", expression = "1"),
  observed = data.frame(strategy = sub("arm=", "", km$strata), time = km$time,
                        survival = km$surv))
vet_model <- pex_add_survival_fit(vet_base, vet_curves)
vet_compare <- pex_compare_observed(pex_run(vet_model))
vet_compare
#>                      curve strategy points last_time largest_difference at_time
#> 1 Alive (overall survival) Standard      7       1.5        -0.09928876    0.25
#> 2 Alive (overall survival)     Test      9       2.0         0.08191678    0.25
```

Both curves are 8 to 10 percentage points from the data at three months:
the Kaplan-Meier curves of the two arms cross, which an effect on the
scale alone cannot follow. A Weibull curve whose shape also depends on
the arm can. A refitted curve replaces the model’s parameters of the
same names in their place, so a curve fitted to updated data needs no
other change; here the formula of the test arm changes too:

``` r

shape_fit <- flexsurv::flexsurvreg(survival::Surv(years, died) ~ arm,
                                   anc = list(shape = ~ arm), data = vet,
                                   dist = "weibull")
shape_curves <- pex_survival_fit(shape_fit, "os")
shape_curves$formulas$survival
#> [1] "surv_weibull(time, os_shape, os_scale)"                                          
#> [2] "surv_weibull(time, os_shape * exp(os_shape_armTest), os_scale * exp(os_armTest))"
vet_model <- pex_add_survival_fit(vet_model, shape_curves)
vet_model$curves$expression <- shape_curves$formulas$survival
shape_compare <- pex_compare_observed(pex_run(vet_model))
shape_compare
#>                      curve strategy points last_time largest_difference at_time
#> 1 Alive (overall survival) Standard      7       1.5        -0.07084278    0.25
#> 2 Alive (overall survival)     Test      9       2.0         0.05700867    0.25
```

The fit has a fourth parameter and a lower AIC (-9.7 against -8.4), and
its curves come within 7 percentage points of the data. The
probabilistic analysis draws the four parameters together from the fit’s
multivariate normal distribution, as flexsurv’s
[`normboot.flexsurvreg()`](https://chjackson.github.io/flexsurv/reference/normboot.flexsurvreg.html)
does. For a fit in days, weeks or months, `unit` converts the model’s
years; with `clock = "time_in_state"`, a probability counts the time
since entering the state, as for the risk of death after progression in
a Markov model. A fit with a numeric covariate such as age needs its
values in `newdata`, one row per curve, with any other columns, such as
the strategy, kept next to the formulas. The curve at the mean age is
not the mean of the curves of people of different ages, so for a varied
population the mean of the curves of a few subgroups, weighted by their
sizes, comes closer (Latimer 2011, NICE DSU Technical Support Document
14).

In a Markov model, the probability that
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
writes for a transition is that of moving in a cycle if the curve were
the only way out of the state. When a state has two ways out with such
probabilities, say `p1` to progression and `p2` to death, using both as
they are overstates the probability of leaving by `p1 * p2` each cycle,
and the two can add up to more than 1.
[`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
shares the probability of leaving, `1 - (1 - p1) * (1 - p2)`, between
the ways in proportion to their cumulative hazards in the cycle,
`-log(1 - p1)` and `-log(1 - p2)`, and gives the share of the way
written first:

    to progression:  competing_prob(p1, p2)
    to death:        competing_prob(p2, p1)

It takes any number of ways and gives the right limits where a
probability is 0 or 1, as at the last age of a life table. This is exact
when the hazards are constant within the cycle. A cohort still moves
each person once a cycle at most, so someone who progresses and dies in
the same cycle counts as progressed until the next: the error is of the
order of the cycle length, and shorter cycles reduce it. The validation
article compares such a model with flexsurv’s multi-state vignette.

### Cure models

Some people may never have the event, such as those cured by surgery. A
cure model fitted with flexsurvcure’s `flexsurvcure()` has a cure
fraction, the share of people who are cured, and a curve for the others.
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
reads mixture models, whose survival is the cure fraction plus the
others’ share of the curve, and non-mixture models, with each of
flexsurvcure’s links. The cure fraction becomes a normal parameter on
the scale of the link, such as `rfs_logit_theta` for the logistic link,
and the formulas turn it into a share with
[`plogis()`](https://rdrr.io/r/stats/Logistic.html); the column
`cure_fraction` of the formulas gives the share for each curve. The
probabilistic analysis draws it with the other parameters from the fit’s
multivariate normal distribution. flexsurvcure is needed for nothing
else, so this example is not run here:

``` r

cure_fit <- flexsurvcure::flexsurvcure(survival::Surv(recyrs, censrec) ~ group,
                                       data = flexsurv::bc, dist = "weibull",
                                       link = "logistic", mixture = TRUE)
cure_curves <- pex_survival_fit(cure_fit, "rfs")
cure_curves$formulas[, c("group", "cure_fraction")]
```

A cure fraction is an extrapolation: the curve levels off where the data
may not, so check that it is plausible, such as against longer follow-up
or the mortality of the general population (Rutherford et al. 2020, NICE
DSU Technical Support Document 21). A fit with background hazards
(flexsurv’s `bhazard`) estimates the excess hazard alone:
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
warns that its curve is a relative survival curve, to be combined with
the population’s survival in the model.

### Curves from published parameters

A curve may come as its parameters alone, such as in a trial report, a
submission’s appendix or the output of other software.
[`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
makes the same curve as
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
from the distribution, its parameters by the names of flexsurv and the
survival helpers, their time unit and, for a probabilistic analysis, the
covariance matrix of the estimates on the scale flexsurv estimates them
on: the log of a positive parameter, such as a Weibull’s shape and
scale. The lung cancer data above, fitted in days with survival’s
[`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html), make an
example of the conversions this needs.
[`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html) gives the
log of the Weibull’s scale as its intercept and the inverse of the shape
as its scale, so the log of flexsurv’s shape is minus the log of
[`survreg()`](https://rdrr.io/pkg/survival/man/survreg.html)’s scale,
with the same variance and the sign of its covariance with the intercept
reversed:

``` r

sr <- survival::survreg(survival::Surv(time, status == 2) ~ 1,
                        data = survival::lung, dist = "weibull")
v <- vcov(sr)
sr_cov <- matrix(c(v[2, 2], -v[1, 2], -v[1, 2], v[1, 1]), 2, 2,
                 dimnames = list(c("shape", "scale"), c("shape", "scale")))
published <- pex_survival_curve("os", "weibull", shape = 1 / sr$scale,
                                scale = exp(coef(sr)[["(Intercept)"]]),
                                unit = "days", cov = sr_cov)
published
#> Survival curve 'os': Weibull, parameters in days; formulas on the clock 'time'
#> 
#>      name      dist     value        se
#>  os_shape lognormal   1.31684 0.0624303
#>  os_scale lognormal 417.75900 0.0591359
#> 
#> 1 correlation between the parameters
#> 
#>   survival:    surv_weibull(time * 365.25, os_shape, os_scale)
#>   probability: tp_weibull(time * 365.25, cycle_length * 365.25, os_shape, os_scale)
```

The shape is that of the curve fitted in years above (1.317) and the
scale is in days, which the formulas convert from the model’s years, so
the curve stays as close to the data as before (the model’s own `shape`
and `scale` are now unused):

``` r

published_model <- pex_add_survival_fit(lung_model, published)
published_model$curves$expression <- published$formulas$survival
pex_compare_observed(pex_run(published_model))
#>                      curve     strategy points last_time largest_difference
#> 1 Alive (overall survival) Trial cohort     11       2.5         0.02338511
#>   at_time
#> 1       1
```

Without `cov`, every parameter is fixed. Standard errors alone, drawn
independently, would exaggerate the uncertainty of a curve whose
estimates are usually strongly correlated, so a curve published without
its covariance matrix is best given distributions in the model’s
parameters only knowingly. A spline curve takes its coefficients
`gamma0`, `gamma1` and so on with its `knots` on log time, and a cure
model takes the cure fraction `theta` with `cure = "mixture"` or
`"non_mixture"` and the `link` on whose scale `cov` gives its variance.
A treatment effect, such as a hazard ratio for another strategy, is a
formula of the model’s with the curve’s parameters:
`surv_weibull(time * 365.25, os_shape, os_scale)^hr` in a partitioned
survival model, or
[`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
of the curve’s probability in a Markov model.

### Fitting curves to data

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
fits the curves itself, in base R, from a data frame with one row per
person: the exponential, Weibull, Gompertz, log-logistic, lognormal,
gamma and generalized gamma distributions, by maximum likelihood, with
flexsurv’s parameters (the validation article compares the two). A group
column, such as the arm, changes each curve’s location parameter: the
rate of the exponential, Gompertz and gamma, the scale of the Weibull
and log-logistic, the meanlog of the lognormal and the mu of the
generalized gamma. The curves are listed by AIC:

``` r

vet_fits <- pex_fit_survival(vet, "years", "died", "os", group = "arm")
vet_fits
#> Survival curves fitted to 137 people, 128 events, times in years
#> Groups (arm): Standard, Test; a group changes each curve's location parameter
#> 
#>       distribution parameters log-likelihood   AIC   BIC
#>  generalized gamma          4           8.85 -9.70  1.98
#>  Gompertz                   3           7.48 -8.97 -0.21
#>  Weibull                    3           7.21 -8.42  0.34
#>  gamma                      3           6.26 -6.52  2.24
#>  lognormal                  3           6.08 -6.16  2.60
#>  log-logistic               3           5.46 -4.91  3.85
#>  exponential                2           4.19 -4.38  1.46
#> 
#> Lowest AIC: generalized gamma; lowest BIC: Gompertz
#> Each curve, such as x$gengamma, goes into a model with pex_add_survival_fit().
```

[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
curves of each group over its Kaplan-Meier curve:

``` r

plot(vet_fits, distributions = c("weibull", "lognormal", "gengamma"))
```

![](pexeasy_files/figure-html/unnamed-chunk-27-1.png)

With `type = "hazard"` it draws their hazards instead: the risk of death
at each time among those still alive, in the data (the deaths divided by
the time at risk, in intervals with equal numbers of deaths) and in each
curve. A curve’s hazard keeps its shape beyond the data, which decides
the extrapolation:

``` r

plot(vet_fits, distributions = c("weibull", "lognormal", "gengamma"),
     type = "hazard")
```

![](pexeasy_files/figure-html/unnamed-chunk-28-1.png)

With `type = "cloglog"` it draws the log cumulative hazard of each
group’s Kaplan-Meier curve against the log of time. Parallel lines
suggest that one curve with an effect of the arm suits both arms, and
straight lines suggest a Weibull curve (Latimer 2011):

``` r

plot(vet_fits, type = "cloglog")
```

![](pexeasy_files/figure-html/unnamed-chunk-29-1.png)

Here the arms’ lines cross, and the standard arm’s hazard rises again
after about three months while every curve’s falls: the arms do not
share a shape.

Each curve is what
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
gives for a fit by flexsurv, so it goes into a model in the same way,
here into the model as it was before the Weibull curves were added:

``` r

gg <- vet_fits$gengamma
gg_model <- pex_add_survival_fit(vet_base, gg)
gg_model$curves$expression <- gg$formulas$survival
gg_compare <- pex_compare_observed(pex_run(gg_model))
gg_compare
#>                      curve strategy points last_time largest_difference at_time
#> 1 Alive (overall survival) Standard      7       1.5        -0.10924714    0.25
#> 2 Alive (overall survival)     Test      9       2.0        -0.04003607    0.75
```

With the arm acting on its location alone, the generalized gamma too is
up to 11 percentage points from the data. AIC and BIC measure how well
each curve fits the data within the follow-up, but curves that fit
equally well there can part beyond it, where much of a lifetime model’s
results lie. NICE DSU Technical Support Document 14 (Latimer 2011)
therefore asks that the choice also weigh the plot, whether the arm’s
effect suits the curve (a hazard ratio for the Gompertz, a time ratio
for the others, which for the exponential and Weibull is also a hazard
ratio), and whether the extrapolation is plausible, clinically and
against external data. Where the arms’ curves differ in shape, as here,
where they cross, a curve fitted to each arm on its own, with `data`
limited to that arm and a name for each, lets the shape differ too.

With `cure = "mixture"` or `cure = "non_mixture"`, each distribution is
fitted as a cure model of the section *Cure models* above, with the
logistic link, and a group then changes the cure fraction as well as the
location parameter. Each curve’s element `cure_fraction` gives the cure
fraction of each group with its 95% interval:

``` r

cure_fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                              group = "group", cure = "mixture")
cure_fits
#> Mixture cure curves fitted to 686 people, 299 events, times in years
#> Groups (group): Good, Medium, Poor; a group changes each curve's cure fraction and location parameter
#> 
#>                     distribution parameters log-likelihood     AIC     BIC
#>  mixture cure, lognormal                  7        -788.64 1591.28 1623.00
#>  mixture cure, log-logistic               7        -794.62 1603.24 1634.96
#>  mixture cure, gamma                      7        -798.01 1610.01 1641.73
#>  mixture cure, Weibull                    7        -805.58 1625.16 1656.88
#>  mixture cure, Gompertz                   7        -823.74 1661.47 1693.19
#>  mixture cure, exponential                6                               
#>  mixture cure, generalized gamma          8                               
#>                                                                                                               note
#>                                                                                                                   
#>                                                                                                                   
#>                                                                                                                   
#>                                                                                                                   
#>                                                                                                                   
#>  did not converge: the likelihood keeps rising as the cure fractions of 'Good', 'Medium' and 'Poor' fall towards 0
#>                       did not converge: the likelihood keeps rising as the cure fraction of 'Poor' falls towards 0
#> 
#> Lowest AIC: mixture cure, lognormal; lowest BIC: mixture cure, lognormal
#> Each curve, such as x$lognormal, goes into a model with pex_add_survival_fit().
cure_fits$weibull$cure_fraction
#>    group  estimate     lower     upper
#> 1   Good 0.4666014 0.1374017 0.8277056
#> 2 Medium 0.3123192 0.1701735 0.5014499
#> 3   Poor 0.1922348 0.1210727 0.2913582
```

Two curves did not converge: for the generalized gamma, the likelihood
keeps rising as the cure fraction of the Poor group falls towards 0, and
for the exponential as those of all three groups fall, so these curves
fit those groups best with no one cured. At that edge of the model the
estimate and its standard error are not reliable, so
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
lists such a fit without a curve, naming the groups. As for a fit by
flexsurvcure, check that the cure fractions of the others are plausible.

Where no distribution follows the data’s hazard, a spline curve may.
`"spline_<k>"`, `"spline_odds_<k>"` and `"spline_normal_<k>"` are the
Royston-Parmar curves (Royston and Parmar 2002) that flexsurv’s
[`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html)
fits: the log cumulative hazard, the log cumulative odds or the probit
of the event by each time is a natural cubic spline of log time, with k
internal knots, from 1 to 5, at quantiles of the log event times. The
standard arm’s hazard falls over the first weeks and rises again after
about three months:

``` r

standard <- vet[vet$arm == "Standard", ]
spline_fits <- pex_fit_survival(standard, "years", "died", "os",
                                distributions = c("weibull", "lognormal", "spline_1",
                                                  "spline_2", "spline_3", "spline_odds_2"))
summary(spline_fits)[, c("label", "parameters", "aic")]
#>                                    label parameters        aic
#> 1 spline, hazard scale, 3 internal knots          5 -8.5179384
#> 2   spline, odds scale, 2 internal knots          4 -7.3660184
#> 3                                Weibull          2 -6.1554238
#> 4 spline, hazard scale, 2 internal knots          4 -5.6715636
#> 5  spline, hazard scale, 1 internal knot          3 -4.1621467
#> 6                              lognormal          2 -0.1926297
plot(spline_fits, distributions = c("weibull", "spline_3", "spline_odds_2"),
     max_time = 3, type = "hazard")
```

![](pexeasy_files/figure-html/unnamed-chunk-32-1.png)

The spline with three internal knots on the hazard scale has the lowest
AIC, and its hazard follows the fall and the rise. Each knot adds a
parameter and a bend, so more knots follow the data more closely, noise
included. Beyond the last knot, at the last death, a spline is a
straight line in log time: the curve carries on as a Weibull (hazard
scale), log-logistic (odds scale) or lognormal (normal scale) curve,
with the shape that the last deaths give it. Here the hazard of the
spline on the hazard scale stays level, while that of the spline on the
odds scale, which fits nearly as well, keeps falling: the extrapolation
rests on few deaths, so it needs the same scrutiny as any other curve’s
(Rutherford et al. 2020). The formulas write the knots out:

``` r

spline_fits$spline_3$formulas$survival
#> [1] "surv_spline(time, c(os_gamma0, os_gamma1, os_gamma2, os_gamma3, os_gamma4), c(-4.8019697619626989, -2.8211696011812157, -1.3627493163060183, -0.865289607774098, 0.41477595089152591))"
```

A spline need only fall at each death, and between deaths one can rise,
so that it is not a survival curve:
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
lists such a fit as not converged, and also one whose knots coincide,
which happens with few distinct times of death. A group changes only the
spline’s first coefficient, `gamma0`: on the hazard scale this is a
hazard ratio, constant over time, as in
[`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html).

### Curves from published figures

Most trials publish their survival only as Kaplan-Meier curves.
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
rebuilds the patient data behind a published curve with the algorithm of
Guyot et al. (2012) from three things: the points read off the curve
with a digitizer such as WebPlotDigitizer, the numbers at risk printed
under it and, if published, the total number of events. Its counts are
those of the authors’ own R code (see the validation article), and the
rebuilt data go into
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
like patient data from the trial.

To see how close the rebuilt data come, the two curves of the veteran
trial can be read as a digitizer would read them: both ends of each
drop, to three decimals, with the numbers at risk every three months and
the deaths in each arm.

``` r

published <- lapply(split(vet, vet$arm), function(d) {
  km <- survival::survfit(survival::Surv(years, died) ~ 1, data = d)
  drop <- km$n.event > 0
  before <- c(1, head(km$surv[drop], -1))
  at <- seq(0, 2.5, by = 0.25)
  list(curve = data.frame(time = rep(km$time[drop], each = 2),
                          survival = round(c(rbind(before, km$surv[drop])), 3)),
       at_risk = data.frame(time = at, n = summary(km, times = at, extend = TRUE)$n.risk),
       events = sum(d$died))
})
head(published$Test$curve)
#>          time survival
#> 1 0.002737851    1.000
#> 2 0.002737851    0.971
#> 3 0.005475702    0.971
#> 4 0.005475702    0.956
#> 5 0.019164956    0.956
#> 6 0.019164956    0.926
rebuilt <- lapply(published, \(p) pex_reconstruct_ipd(p$curve, p$at_risk, p$events))
attr(rebuilt$Test, "at_risk")
#>    time published rebuilt
#> 1  0.00        68      68
#> 2  0.25        24      24
#> 3  0.50        14      14
#> 4  0.75         9       9
#> 5  1.00         6       6
#> 6  1.25         4       4
#> 7  1.50         3       3
#> 8  1.75         2       2
#> 9  2.00         2       2
#> 10 2.25         2       2
#> 11 2.50         2       2
```

The `at_risk` attribute compares the rebuilt numbers at risk with those
published. A warning points out any that the curve cannot reach, which
usually means a misread point, and the `points` attribute gives the
people at risk, the events and the people censored at each point. The
rebuilt curves follow the original ones:

``` r

op <- par(mfrow = c(1, 2), mar = c(4, 4, 2, 1))
for (arm in levels(vet$arm)) {
  plot(survival::survfit(survival::Surv(years, died) ~ 1, data = vet[vet$arm == arm, ]),
       conf.int = FALSE, col = "#666666", main = arm, xlab = "Years", ylab = "Survival")
  lines(survival::survfit(survival::Surv(time, event) ~ 1, data = rebuilt[[arm]]),
        conf.int = FALSE, col = "#257de0", lty = 2, lwd = 2)
}
legend("topright", c("Trial data", "Rebuilt data"), col = c("#666666", "#257de0"),
       lty = 1:2, lwd = 1:2, bty = "n")
```

![](pexeasy_files/figure-html/unnamed-chunk-35-1.png)

``` r

par(op)
```

So do the curves fitted to them:

``` r

vet_rebuilt <- rbind(cbind(rebuilt$Standard, arm = "Standard"),
                     cbind(rebuilt$Test, arm = "Test"))
rebuilt_fits <- pex_fit_survival(vet_rebuilt, "time", "event", "os", group = "arm")
data.frame(parameter = vet_fits$weibull$parameters$name,
           trial_data = vet_fits$weibull$parameters$value,
           rebuilt_data = rebuilt_fits$weibull$parameters$value)
#>    parameter trial_data rebuilt_data
#> 1   os_shape 0.85340617   0.84809659
#> 2   os_scale 0.32273690   0.32492038
#> 3 os_armTest 0.04783428   0.02878568
```

The Weibull shape and scale come within 0.7% of those fitted to the
trial data. The test arm’s coefficient, close to 0 in this trial, moves
by 0.02, a small part of its standard error of 0.21, and the three
distributions with the lowest AIC are the same: generalized gamma,
Gompertz, Weibull. With the numbers at risk and the total of events,
Guyot et al. found 97.5% of the survival probabilities from rebuilt data
within 1.5 percentage points of the published ones; without the numbers
at risk the data are rebuilt less well, because the censoring then has
to be guessed from the curve alone. Reading many points, at both ends of
each drop, also helps. The rebuilt data remain an estimate, with people
censored evenly between the times with a number at risk, and they hold
no covariates: an analysis that adjusts for age, for example, still
needs the trial’s own data.

### Fitting curves in the app

Step 6a of the app, *Fit survival curves*, does all of this without
code. It reads a CSV or tab-separated file with one row per person and
the names of its columns in the first line, or rebuilds each published
curve from the points and the numbers at risk pasted into two boxes
(from a digitizer and a spreadsheet, for example). It fits the
distributions ticked, and the spline curves of each scale ticked with
each number of internal knots ticked, to the groups ticked and lists
them by AIC, with a plot of the curves or of their hazards to the end of
the model’s time horizon, or of the groups’ log cumulative hazards. The
curve with the lowest AIC is chosen first, with the reminder that the
choice also weighs the plot and the extrapolation. The chosen curve’s
parameters and correlations can then be added to the model, with or
without its formula as the curve of a state in a partitioned survival
model or as a transition of a Markov model, and Undo takes either back.
The page names the line of the file or of the pasted text that it cannot
read, and it refuses numbers written with a decimal comma rather than
guess what they mean. The data and the fits are not saved with the
model; the parameters are.

The points of a published curve can also be read in the app, under *Read
the curve off its figure*. The figure’s image is chosen, dropped on the
page or pasted as a screenshot, and it stays in the browser, which sends
the app only the positions clicked. Four clicks set the axes: on the
time axis at two times and on the survival axis at two survivals, typed
in the boxes above the figure, such as the first and last labels of each
axis. The time and survival at the pointer then show under the figure,
to check the axes against the figure’s grid lines; a slanted scan reads
right, as the clicks give each axis its direction. Clicks at both ends
of each drop make the points, which *Remove points* and *Undo* take
back, and *Put the points in the box* writes them in order, rounded to
what a pixel of the figure can tell. A point just outside the axes is
moved onto them, and a point at time 0 takes survival 1 (or 100); a
point further out, or at time 0 well below the top, is refused and shown
in red. Zoomed in, up to 800%, each pixel of the figure shows as a
square, for drops close together.

*Trace a curve* reads a curve by its color. Once the axes are set, a
dashed box shows the part of the figure it looks at, and a click on the
curve there follows it both ways, across marks of censoring and where
other curves cross it, and adds both ends of each drop, as one change
that *Undo* takes back. A last drop to the time axis, where that axis
lies at survival 0, ends at survival 0. The note gives the times traced
and the drops and points added; where the trace lost the curve, as where
it is hidden under another, it says where to click to trace on. Tracing
needs an upright figure, within half a degree: a scanned page turned
further is read by clicking its points. So is a curve drawn in dashes,
or in the color of another curve. The points traced are worth checking
against the curve, zoomed in, above all where it meets a curve of a
close color, such as black beside gray.

The page’s card *A curve from its parameters* makes the curve that
[`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
makes, from the parameters a publication gives: their name, the
distribution, whose survival function is written beside its boxes, the
unit of time of the parameters, a cure fraction with its link for a cure
model, or a spline’s knots and coefficients, and the covariance matrix
of the estimates if there is one, pasted with the names of the
parameters in its first row and first column. Its note gives the curve’s
median and its survival at the end of the time horizon, to check against
the publication: a curve typed in months as if in years, or in another
software’s parametrization, looks like any other curve. The curve is
then the first choice under *Add to the model*, and the fitted curves
follow it.

### Kaplan-Meier curves and combined curves

A Kaplan-Meier curve can go into a model as it is, as a lookup table:
the key 0 with the value 1, then each time of the data with the survival
after it, as survival’s
[`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html) gives them.
`lookup()` takes the value at the largest key at or below the time, so
the curve keeps its steps and drops at each event. The curve of overall
survival in the `ovarian` data of the survival package, in days:

``` r

ovarian_km <- survival::survfit(survival::Surv(futime, fustat) ~ 1,
                                data = survival::ovarian)
km_os <- data.frame(name = "km_os", x = c(0, ovarian_km$time),
                    y = c(1, ovarian_km$surv))
head(km_os)
#>    name   x         y
#> 1 km_os   0 1.0000000
#> 2 km_os  59 0.9615385
#> 3 km_os 115 0.9230769
#> 4 km_os 156 0.8846154
#> 5 km_os 268 0.8461538
#> 6 km_os 329 0.8076923
```

If a time in the data is 0,
[`survfit()`](https://rdrr.io/pkg/survival/man/survfit.html)’s first
time is already 0: leave out the added key 0 and its value 1, since the
keys of a table must increase.

Beyond the last time of the data, `lookup()` keeps the last value, so
the curve stays flat, as if nobody died after the follow-up: a curve
fitted to the data has to take over before then. Joined at a time, the
fitted curve carries on from the Kaplan-Meier curve, conditional on
survival to that time: here the Kaplan-Meier curve up to 730 days, and
after it the Kaplan-Meier survival at 730 days times S(t) / S(730) of
the Weibull curve fitted to the same data.

``` r

os_fit <- pex_survival_fit(
  flexsurv::flexsurvreg(survival::Surv(futime, fustat) ~ 1,
                        data = survival::ovarian, dist = "weibull"),
  "os", unit = "days")
os_joined <- paste(
  "ifelse(time * 365.25 < 730, lookup(km_os, time * 365.25),",
  "lookup(km_os, 730) * surv_weibull(time * 365.25, os_shape, os_scale) /",
  "surv_weibull(730, os_shape, os_scale))")
km_psm <- pex_add_survival_fit(pex_model(
  name = "Kaplan-Meier curve with a Weibull tail", type = "psm",
  settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120,
                          comparator = "Standard"),
  states = data.frame(name = c("Progression-free", "Progressed", "Death"),
                      initial = c(1, 0, 0), dead = c(FALSE, FALSE, TRUE)),
  strategies = "Standard", tables = km_os,
  curves = data.frame(strategy = "Standard",
                      state = c("Progression-free", "Progressed"),
                      expression = c("surv_exponential(time, 0.5)", os_joined)),
  state_values = data.frame(strategy = NA,
                            state = c("Progression-free", "Progressed"),
                            value = "utility", expression = c("0.8", "0.6"))),
  os_fit)
pex_plot_survival(pex_run(km_psm))
```

![](pexeasy_files/figure-html/unnamed-chunk-39-1.png)

The table is fixed: the probabilistic analysis draws the parameters of
the Weibull curve, not the Kaplan-Meier curve. In the app, the table can
be pasted from a spreadsheet into the lookup tables of step 5, and the
formula written as the curve of step 6; the fit page does not make
either yet. heemod’s other operations on curves are formulas too, with
S(t) any curve, such as `surv_weibull(t, shape, scale)` or
`lookup(km_os, t)`:

| heemod | PEx Easy formula |
|:---|:---|
| `apply_hr(S, hr)`: a hazard ratio | `S(t)^hr` |
| `apply_af(S, af)`: an acceleration factor | `S(t / af)` |
| `apply_or(S, or)`: an odds ratio | `1 / (1 + (1 - S(t)) / S(t) * or)` |
| `join(S1, S2, at = a)` | `ifelse(t < a, S1(t), S1(a) * S2(t) / S2(a))` |
| `mix(S1, S2, weights = c(w, 1 - w))` | `w * S1(t) + (1 - w) * S2(t)` |
| `add_hazards(S1, S2)`: independent risks | `S1(t) * S2(t)` |

PEx Easy’s own
[`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
and
[`apply_or()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
act on the probability of an event, not on survival: S(t)^hr is
`1 - apply_hr(1 - S(t), hr)` and heemod’s odds ratio
`1 - apply_or(1 - S(t), or)`, so a survival curve passed to them as it
is gives a wrong curve. A partitioned survival model takes these
formulas as its curves. A Markov model takes the probability of the
event in a cycle, 1 - S(t + h) / S(t) for a cycle from t to t + h, as
heemod’s `compute_surv()` gives it: two calculations of the curve, such
as `os_start` with the time `time * 365.25` and `os_end` with
`(time + cycle_length) * 365.25` (the brackets matter), and the
transition `1 - os_end / os_start`. heemod’s own example models count
365 days in a year (`cycle_length = 365`), where the unit “days” of
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
counts 365.25; built this way with 365, every curve, probability and
model of heemod’s survival vignette agrees exactly with heemod’s (see
the validation article).

### General population mortality and waning effects

Two adjustments are routine in the survival models of technology
appraisals. The hazard of death is kept at or above that of the general
population of the same age, so that an extrapolated curve never promises
more than the population’s survival; and scenarios let a treatment’s
effect wane after some years, gradually or at once. In a Markov model
both are formulas of a cycle’s transition: `max(p_os, p_gp)`, with
`p_gp` the population’s probability of death from a life table, and
`apply_hr(p, hr)` with a hazard ratio that changes with `time`.
`waning_hr(base_hr, time_on_tx, start, duration, type)`, WARDEN’s hazard
ratio that wanes, gives that ratio: `base_hr` until `start`, then 1 from
`start + duration`, reached linearly (`"linear"`, the default), linearly
on the log scale (`"exponential"`) or at once at `start` (`"instant"`).

Read it at the middle of the cycle, `time + cycle_length / 2`: an effect
that stops at year 3 then stops in the cycle that starts at year 3, and
a linear waning takes about the cycle’s mean hazard ratio. Read at
`time`, the start of the cycle, the effect lasts a cycle longer.

The curves of a partitioned survival model are formulas of the time
alone, S(t), while the survival under a floor on the hazard, or under a
hazard ratio that changes over time, is the product of the cycles’
conditional survivals and depends on the whole curve up to t.
`surv_from_tp(p)` builds such a curve cycle by cycle from `p`, the
probability of leaving the curve in a cycle: 1 at the start and, at the
end of cycle t, the product of 1 - p over the cycles so far. `p` is
evaluated as the transitions of a Markov model are, with `time` the
years at the start of each cycle, so the `tp_` functions,
[`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
and [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md)
work in it as in transitions. Built from a curve’s own probabilities it
is the curve itself:
`surv_from_tp(tp_weibull(time, cycle_length, shape, scale))` is
`surv_weibull(time, shape, scale)` at every cycle boundary, and with
`apply_hr(..., hr)` it is `surv_weibull(time, shape, scale)^hr`. The
rest of a curve’s formula is evaluated at the cycle boundaries, as
usual, so `surv_from_tp()` combines with the other functions:
`surv_weibull(time, shape, scale) * surv_from_tp(p_gp)` adds the
population’s hazard to a relative survival curve, and
`min(surv_weibull(time, shape, scale), surv_from_tp(p_gp))` caps a curve
at the population’s survival.

The `"cancer_psm"` example, for people aged 60, with overall survival
kept at or above the population’s in both strategies, and the new drug’s
effect on overall survival waning linearly from year 3 to year 5. The
life table here is made up, the yearly probability of death at age 60 +
k being 0.008 × 1.09^(k); a model takes the country’s life table, often
by sex, from its statistics office, as a lookup table read with
`lookup()` and made a cycle’s probability with
[`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md):

``` r

gp <- psm
gp$tables <- data.frame(name = "life_table", x = 60:100,
                        y = pmin(1, 0.008 * 1.09^(0:40)))
gp$calculations <- data.frame(
  name = "p_gp", description = "General population's probability of death",
  expression = paste("rescale_prob(lookup(life_table, 60 + floor(time)), 1,",
                     "cycle_length)"))
p_os <- "tp_weibull(time, cycle_length, os_shape, os_scale)"
waning <- "waning_hr(hr_os, time + cycle_length / 2, 3, 2)"
os <- gp$curves$state == "Progressed"
gp$curves$expression[os] <- c(
  sprintf("surv_from_tp(max(%s, p_gp))", p_os),
  sprintf("surv_from_tp(max(apply_hr(%s, %s), p_gp))", p_os, waning))
summary(pex_run(gp))
#> Results (discounted)
#>  Strategy      Cost   QALYs Life years
#>  Standard care 42,052 1.467 2.305     
#>  New drug      52,785 1.812 2.757     
#> 
#> Compared with Standard care (threshold GBP 30,000 per QALY)
#>  Strategy Inc. cost Inc. QALYs ICER   INMB Quadrant                   
#>  New drug 10,733    0.345      31,098 -379 more costly, more effective
#> 
#> Full incremental analysis
#>  Strategy      Status    Compared with ICER  
#>  Standard care reference -             -     
#>  New drug      frontier  Standard care 31,098
#> 
#> New drug compared with Standard care: costs GBP 10,733 more and gives 0.345
#> more QALYs: an ICER of GBP 31,098 per QALY gained. At GBP 30,000 per QALY it
#> is not cost-effective (incremental net monetary benefit -GBP 379).
#> Efficiency frontier: Standard care -> New drug.
```

The waning lowers the new drug’s QALYs and, as fewer people live with
progressed disease, its costs. The floor changes nothing here: in
advanced cancer the curves’ probability of death in a month (1.4% or
more in either strategy) stays far above the population’s (0.35% or less
at the ages of the model). It matters for curves with long tails
extrapolated over a lifetime, such as log-normal, log-logistic, cure or
spline curves. `surv_from_tp()` can be used only in the curves of a
partitioned survival model, and a run stops at a cycle whose `p` is not
between 0 and 1. The methods file says how each curve built this way was
computed. The validation article compares such curves with heemod’s
`join()` and `add_hazards()` and with a loop over the cycles in R, and
[`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) with
WARDEN’s, value by value.

### Calibration

Some inputs cannot be measured directly, such as the natural history of
a disease or a relative risk with no trial. Calibration looks for the
values at which the model reproduces what has been observed, the targets
(Vanni et al. 2011). In
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md),
a target is the share of one strategy’s cohort in one state at a time in
years: survival is 1 minus the share in the dead state, and the share
free of progression is the share in the first state. The search
minimizes the sum of the squared differences between the model’s shares
and the targets, with every other input at its base-case value.

Suppose that, after 19 years, 2.5 of every 1,000 people with the
standard hip prosthesis and 0.8 with the new one are in revision
surgery, as in heemod’s calibration vignette. The log Weibull shape of
the revision hazard and the log relative risk of revision with the new
prosthesis are calibrated to these two targets:

``` r

targets <- data.frame(strategy = c("Standard", "NP1"), state = "RevisionTHR",
                      time = 19, share = c(2.5, 0.8) / 1000)
cal <- pex_calibrate(pex_example("thr"), c("lngamma", "lnrrNP1"), targets)
cal
#> Calibration of 2 parameters to 2 targets (Nelder-Mead)
#> 
#>  Parameter Start    Calibrated
#>  lngamma   0.374097 0.400834  
#>  lnrrNP1   -1.34447 -1.16012  
#> 
#>  Target                            Share  Start       Calibrated 
#>  Standard, RevisionTHR at 19 years 0.0025 0.00219523  0.00249996 
#>  NP1, RevisionTHR at 19 years      0.0008 0.000583662 0.000799982
#> 
#> Sum of squared differences: 1.55e-15; converged after 59 evaluations
```

`cal$model` is the model with the calibrated values as its base case,
ready for every analysis, such as `pex_run(cal$model)`. With two or more
parameters the search is Nelder-Mead from the base-case values, with
[`optim()`](https://rdrr.io/r/stats/optim.html)’s default settings, as
in heemod; for one parameter it is Brent’s method between the
parameter’s DSA low and high values. `lower` and `upper` bound the
search. A step outside the bounds, to a value that the parameter’s
distribution does not allow, such as a beta value above 1, or to values
at which the model cannot run, such as a probability above 1, is
infeasible: Nelder-Mead moves away from it, while Brent’s method needs
every value between the bounds to be feasible and says when one is not.
A calibrated value at a bound or at the edge of the feasible values is a
warning, since the best fit may lie beyond it.

Searches from several starts, one row each, show whether the targets
identify the parameters. A smaller relative tolerance than
[`optim()`](https://rdrr.io/r/stats/optim.html)’s 1.5e-8 takes each
search further:

``` r

starts <- data.frame(lngamma = log(c(1, 1.5, 2)), lnrrNP1 = log(c(0.2, 0.3, 0.4)))
pex_calibrate(pex_example("thr"), c("lngamma", "lnrrNP1"), targets,
              start = starts, control = list(reltol = 1e-12))
#> Calibration of 2 parameters to 2 targets (Nelder-Mead)
#> 
#>  Parameter Start    Calibrated
#>  lngamma   0.405465 0.400837  
#>  lnrrNP1   -1.20397 -1.16012  
#> 
#>  Target                            Share  Start      Calibrated
#>  Standard, RevisionTHR at 19 years 0.0025 0.00255759 0.0025    
#>  NP1, RevisionTHR at 19 years      0.0008 0.00078398 0.0008    
#> 
#> Sum of squared differences: 9.97e-22; converged after 95 evaluations
#> 
#>  Search   lngamma  lnrrNP1  Sum of squares Converged
#>  1        0.400837 -1.16012 1.39e-18       yes      
#>  2 (best) 0.400837 -1.16012 9.97e-22       yes      
#>  3        0.400836 -1.16011 2.65e-17       yes
```

The three searches reach the same values. With the target of the
standard prosthesis alone, they agree on `lngamma` but not on `lnrrNP1`,
each with a sum near 0:

``` r

pex_calibrate(pex_example("thr"), c("lngamma", "lnrrNP1"), targets[1, ],
              start = starts)
#> Calibration of 2 parameters to 1 target (Nelder-Mead)
#> 
#>  Parameter Start    Calibrated
#>  lngamma   0.405465 0.400837  
#>  lnrrNP1   -1.20397 -1.10484  
#> 
#>  Target                            Share  Start      Calibrated
#>  Standard, RevisionTHR at 19 years 0.0025 0.00255759 0.00250001
#> 
#> Sum of squared differences: 3.58e-17; converged after 51 evaluations
#> 
#>  Search   lngamma  lnrrNP1   Sum of squares Converged
#>  1        0.400843 -1.43932  5.22e-15       yes      
#>  2 (best) 0.400837 -1.10484  3.58e-17       yes      
#>  3        0.400846 -0.640576 1.24e-14       yes
```

The relative risk does not change the share with the standard
prosthesis, so any value fits that target, and the value found depends
on the start: the target does not identify the parameter
(Alarid-Escudero et al. 2018). Less obvious cases look the same, with
different values and about the same sum.

A column `weight` gives each target its weight in the sum: 1 / SE^2 for
a target with a standard error gives a chi-squared measure of fit, 1 /
share^2 compares relative differences, and 0 leaves a target out.
[`optim()`](https://rdrr.io/r/stats/optim.html) takes steps of the same
size for every parameter, so parameters of very different sizes may need
`control = list(parscale = ...)`. The calibrated parameters keep their
distributions and DSA ranges, so the probabilistic analysis leaves out
the uncertainty of the calibration, which a Bayesian calibration would
keep (Menzies et al. 2017). Simulations cannot be calibrated this way:
their results are noisy and slow to compute. The validation article
compares
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
with heemod’s `calibrate_model()`: from the same start, both reach the
same values.

The targets and the parameters to calibrate can be saved with the model,
in `calibration_targets` and `calibration_parameters`, as the hip
replacement example has them. They change no result.
`pex_calibrate(model)` then uses them, with each parameter’s bounds and
starts (several numbers separated by spaces run a search from each), and
[`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md)
and
[`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
show how far the base case is from the targets:

``` r

thr <- pex_example("thr")
thr$calibration_parameters
#>   parameter lower upper start
#> 1   lngamma    NA    NA      
#> 2   lnrrNP1    NA    NA
pex_compare_targets(pex_run(thr))
#>   strategy       state time  share weight        model    difference
#> 1 Standard RevisionTHR   19 0.0025      1 0.0021952295 -0.0003047705
#> 2      NP1 RevisionTHR   19 0.0008      1 0.0005836624 -0.0002163376
pex_plot_calibration(pex_calibrate(thr))
```

![](pexeasy_files/figure-html/unnamed-chunk-44-1.png)

In the app, the card *Calibration* on the Results page holds both
tables, the comparison with the base case and the plot. *Calibrate* runs
the calibration and *Use the calibrated values* makes them the base
case, in one step that *Undo* takes back.
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
take a calibration with `calibration =` and say whether the base case
uses the calibrated values.

## Patient-level simulations

A patient-level simulation follows simulated patients one at a time,
each with values of their own drawn at random, such as a time to death.
Events happen to each patient in continuous time, at the times the model
draws, and the results are means over the patients. PEx Easy builds
these models, checks them and translates them for WARDEN’s
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md), which
runs them. The app builds them too; the web version does not run them,
but gives the files that run them in R on your computer.

### The model

A simulation (`type = "des"`) has four tables in place of the states,
transitions and values of a cohort model:

- `events`: what can happen to a patient, such as a progression and
  death;
- `items`: the values the simulation keeps, each with a formula,
  computed once per run, for each patient, or for each patient in each
  strategy (such as the current utility and cost, which can change at
  events);
- `reactions`: what happens, row by row, at the start of each patient’s
  simulation and at each event: an item is set, an event is scheduled or
  its time changed, or the simulation ends;
- `outcomes`: the items that are costs, QALYs or other results, counted
  over time (a rate per year) or at events (an amount).

WARDEN’s own example, `"warden_ssd"`, is included. Patients start sick,
may become sicker, which brings their death closer, and die; the
intervention lowers the hazard of becoming sicker and costs 1,000 a
year. A random number drawn once per run for each patient gives each
patient their own time to death, the same in both strategies:

``` r

s <- pex_example("warden_ssd")
s$items[, c("name", "level", "expression")]
#>                   name            level
#> 1 random_seed_sicker_i              run
#> 2  random_seed_death_i              run
#> 3           time_death          patient
#> 4              fl.sick patient_strategy
#> 5            q_default patient_strategy
#> 6            c_default patient_strategy
#>                                            expression
#> 1       sample.int(100000, patients, replace = FALSE)
#> 2                                     runif(patients)
#> 3 qexp(random_seed_death_i[patient], exp(coef_death))
#> 4                                                   1
#> 5                                           util.sick
#> 6  cost.sick + if (strategy == "int") cost.int else 0
```

At the start, each patient’s three events are scheduled: sick at time 0,
sicker at a time drawn from an exponential curve whose hazard the
intervention lowers, and death. Becoming sicker changes the patient’s
utility and cost and moves death to 80% of the time left; death ends the
simulation:

``` r

s$reactions[, c("event", "action", "target")]
#>     event      action    target
#> 1            schedule      sick
#> 2            schedule    sicker
#> 3            schedule     death
#> 4  sicker         set q_default
#> 5  sicker         set c_default
#> 6  sicker         set   fl.sick
#> 7  sicker change_time     death
#> 8   death         set q_default
#> 9   death         set c_default
#> 10  death         end
s$reactions$expression[c(2, 7)]
#> [1] "draw_tte(1, dist = \"exp\", coef1 = coef_noint, beta_tx = ifelse(strategy == \"int\", HR_int, 1), seed = random_seed_sicker_i[patient])"
#> [2] "max(time + (get_event(\"death\") - time) * 0.8, time)"
```

[`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md)
lists the same rows by event, as WARDEN’s
[`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md)
does, with the kind of change: an item, an event or the end of the
simulation. It shows, for example, which events change an item and how,
and
[`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
draws the events of a strategy with an arrow for each event that the
start or another event schedules or moves:

``` r

fx <- pex_event_effects(s)
fx[fx$name == "q_default", c("event", "definition")]
#>    event  definition
#> 4 sicker util.sicker
#> 8  death           0
```

Formulas of items and reactions are computed for one patient at a time,
by WARDEN, so they can use `if` and `else`, `strategy` (the strategy’s
name, `strategy == "int"`), `time` (the time of the event), random
numbers from R’s distributions and WARDEN’s helpers such as
[`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) and
[`get_event()`](https://pexeasy.ipen.page/reference/get_event.md).
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
checks every formula against the functions they may use before anything
runs, and reports, for example, a formula that compares `strategy` with
a name that is not one of the strategies.

### Results and their precision

``` r

s$settings$patients <- 500
sim <- pex_run(s)
summary(sim)
#> Results (discounted)
#>  Strategy Cost   QALYs Life years
#>  int      61,704 6.022 9.682     
#>  noint    54,545 5.713 9.565     
#> 
#> Compared with noint (threshold GBP 20,000 per QALY)
#>  Strategy Inc. cost Inc. QALYs ICER   INMB Quadrant                   
#>  int      7,159     0.308      23,208 -990 more costly, more effective
#> 
#> Monte Carlo standard errors of the means (the simulated patients are a sample)
#>  Strategy Cost    QALYs  Inc. cost Inc. QALYs
#>  int      2,249.3 0.1752 253.2     0.0147    
#>  noint    2,005.0 0.1663 -         -         
#> 
#> Full incremental analysis
#>  Strategy Status    Compared with ICER  
#>  noint    reference -             -     
#>  int      frontier  noint         23,208
#> 
#> int compared with noint: costs GBP 7,159 more and gives 0.308 more QALYs: an
#> ICER of GBP 23,208 per QALY gained. At GBP 20,000 per QALY it is not
#> cost-effective (incremental net monetary benefit -GBP 990).
#> Efficiency frontier: noint -> int.
```

The means come from a sample of patients, so they carry a Monte Carlo
error: [`summary()`](https://rdrr.io/r/base/summary.html) gives the
standard error of each mean and of each difference from the comparator.
The same patients go through every strategy, so the differences are much
more precise than the totals; more patients make both smaller (four
times as many halve them). `sim$patients` holds each patient’s totals
and `sim$events` the number of each event per patient:

``` r

sim$events
#>   strategy  event count per_patient
#> 1      int   sick   500       1.000
#> 2      int sicker   373       0.746
#> 3      int  death   500       1.000
#> 4    noint   sick   500       1.000
#> 5    noint sicker   396       0.792
#> 6    noint  death   500       1.000
```

How many patients are enough?
[`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
runs the base case again and again, each run with other patients, for
one or more numbers of patients. Its summary gives the mean, standard
deviation and coefficient of variation of each result over the runs, and
[`pex_plot_replicate()`](https://pexeasy.ipen.page/reference/pex_plots.md)
draws each run with them. A coefficient of variation that stays large
with the most patients calls for more patients; the ICER varies the
most.

``` r

reps <- pex_replicate(s, n = 10, patients = c(100, 500))
pex_plot_replicate(reps)
```

![](pexeasy_files/figure-html/unnamed-chunk-50-1.png)

[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
(which can change parameters, calculations and the discount rates) and
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
work as for cohort models, with one simulation for each of their runs,
and
[`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
writes the WARDEN script that gives the same base case. The analyses
that use the results of each cycle (the threshold and two-way analyses,
results by time horizon or health state, survival curves and the budget
impact) are not available for simulations yet.

### Resources the patients share

Patients may compete for a resource in short supply, such as hospital
beds. A simulation’s `resources` table holds each one with a name, a
kind and a formula. A resource of units (`kind = "units"`) has a whole
number of units: a reaction’s formula takes one with `seize(beds)`,
which is `TRUE` when the patient gets it, and a reaction with the action
`"release"` gives it back, naming the event the next patient waiting for
a unit then has. A shared value (`kind = "shared"`), such as a count of
patients, starts at its formula’s value, and `shared_add(name, x)` adds
to it. Formulas read resources with `n_free()`, `n_using()`,
`utilization()`,
[`queue_size()`](https://pexeasy.ipen.page/reference/queue_size.md),
`had_to_queue()`, `queue_time()` and `shared_value()`. Each strategy has
its own copy.

With `pex_settings(constrained = TRUE)`, WARDEN’s constrained engine
processes the events of all the patients of a strategy in time order, so
a patient who asks for a unit when none is free joins its queue.
Otherwise the patients are simulated one after another, and each finds
free every unit the patients before gave back. WARDEN’s article on a
resource constrained model is the example `"warden_ssd_constrained"`, in
which the patients of each strategy share 650 beds and a patient who
becomes sicker when no bed is free dies sooner. With 300 patients and
195 beds, some patients queue for a bed, more of them without the
intervention:

``` r

b <- pex_example("warden_ssd_constrained")
b$resources[, c("name", "kind", "expression")]
#>                 name   kind expression
#> 1               beds  units        650
#> 2 shared_accumulator shared          0
b$settings$patients <- 300
b$resources$expression[1] <- "195"
beds_run <- pex_run(b)
tapply(beds_run$patients$queued, beds_run$patients$strategy, mean)
#>       int     noint 
#> 0.1466667 0.2066667
```

In a constrained model, a patient’s waits for resources can change the
order of its events, and so which of its random numbers each event gets,
so
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
warns about draws in reactions: draw the numbers in items, as the
example does.

### Simulations in the app

In both versions of the app, *Model type* on the Start page offers
*Patient-level simulation*, and the example menu offers simulations from
WARDEN’s articles. The build steps follow: *3. Events*, *6. Items* and
*7. Reactions and outcomes* take the places of the health states, the
transitions and the costs and utilities, and *2. Settings* asks for the
number of patients and the random seed. Choices are shown in words, such
as *At the start* and *Schedule an event*, and renaming an event, an
item or a strategy updates the reactions and the formulas that use it.
Under the reactions, *What each event changes* draws the event diagram
of the strategy you choose, with a table of what the start and each
event schedule, move, remove and set. *3. Events* also lists the
resources the patients share, and *Patients share the resources* in *2.
Settings* chooses WARDEN’s constrained engine.

A simulation takes seconds or minutes, so it runs when you press *Run
simulation* in the Status panel, not after every edit; the checks still
follow each edit. The results stay while the inputs they depend on are
unchanged, are made again from the same patients when only the
willingness-to-pay threshold, the currency or the comparator changes,
and come back with Undo. *Results \> Simulated patients* shows the Monte
Carlo errors, the events and outcomes per patient and the run time, and
downloads each patient’s totals. *Results \> Repeated runs* runs the
base case again for the numbers of patients you choose and shows how
much each result varies between runs; the report and the methods file
include the runs while the model is unchanged. An analysis estimated to
take more than two minutes asks before it starts.

The web version builds, checks and saves simulations in the same way,
but does not run them: it would first have to download WARDEN into the
browser. There, *Run simulation* and the buttons that run the one-way
analysis, the scenarios, the PSA, the subgroups and the repeated runs
open *Run this simulation on your computer*, which downloads two files
and shows the lines of R that run them. The model file opens in PEx Easy
installed in R, with every result and analysis
(`run_pexeasy(pex_read_json("file.json"))`); the R script needs only the
WARDEN package and prints each strategy’s mean discounted costs, QALYs
and life years per patient. PEx Easy’s copy of WARDEN gives each
simulated patient random numbers of its own, so the script gives PEx
Easy’s results with
[`library(PExEasy)`](https://github.com/aaqibsh/PExEasy) in place of its
[`library(WARDEN)`](https://jsanchezalv.github.io/WARDEN/); WARDEN from
CRAN draws other numbers, and its results differ. A model with errors
gives no files: fix the errors that the Status panel lists first.

## Decision trees

A decision tree follows everyone in a strategy from its first node, the
root, through one branch at each chance node, to an end node. It has no
time: the costs, QALYs and life years of a node count once for everyone
who reaches it, and nothing is discounted. Trees suit short episodes,
such as an attack of an illness or a test and what follows it.

A tree (`type = "decision_tree"`) has two tables in place of the states,
transitions and values of a cohort model:

- `nodes`: each node with its `parent`, the node it branches from; the
  root has none. A node’s branches are shown in the order of their rows.
- `node_values`: for each strategy, or for all with `strategy` empty,
  the `probability` of the branch into each node, a cost per person who
  reaches it in each cost category, and its `qaly` and `ly`. `C` is one
  minus the probabilities of the other branches of the same node.

The example `"migraine_tree"` is the tree of Evans et al. (1997), as in
Box 2.3 of Briggs, Claxton and Sculpher (2006): a migraine attack
treated with sumatriptan or with caffeine/ergotamine. Relief may be
followed by a recurrence, treated with a second dose; without relief, a
patient endures the attack or goes to the emergency room, where a few
are admitted to hospital:

``` r

tr <- pex_example("migraine_tree")
tr$nodes[, c("name", "parent")]
#>              name         parent
#> 1          Attack               
#> 2          Relief         Attack
#> 3   No recurrence         Relief
#> 4      Recurrence         Relief
#> 5       No relief         Attack
#> 6  Endures attack      No relief
#> 7  Emergency room      No relief
#> 8    Relief in ER Emergency room
#> 9 Hospitalization Emergency room
head(tr$node_values, 8)
#>      strategy          node       value                             expression
#> 1 Sumatriptan        Attack        drug                          c_sumatriptan
#> 2 Sumatriptan        Attack          ly                          days / 365.25
#> 3 Sumatriptan        Relief probability                   p_relief_sumatriptan
#> 4 Sumatriptan No recurrence probability            p_no_recurrence_sumatriptan
#> 5 Sumatriptan No recurrence        qaly u_relief_no_recurrence * days / 365.25
#> 6 Sumatriptan    Recurrence probability                                      C
#> 7 Sumatriptan    Recurrence        drug                          c_sumatriptan
#> 8 Sumatriptan    Recurrence        qaly    u_relief_recurrence * days / 365.25
```

The probability of reaching a node is the product of the probabilities
on its path, and a strategy’s results add up each node’s values times
that probability.
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) also gives
each path from the root to an end node, with its probability and the
values of a person who takes it:

``` r

tr_res <- pex_run(tr)
tr_res$summary[, c("strategy", "cost", "qaly", "ly")]
#>              strategy      cost         qaly          ly
#> 1         Sumatriptan 22.058057 0.0011413030 0.002737851
#> 2 Caffeine-Ergotamine  4.714972 0.0005510635 0.002737851
tr_paths <- tr_res$paths
tr_paths[tr_paths$strategy == "Sumatriptan", c("path", "probability", "cost")]
#>                                           path probability    cost
#> 1                       Relief > No recurrence  0.33145200   16.10
#> 2                          Relief > Recurrence  0.22654800   32.20
#> 3                   No relief > Endures attack  0.40664000   16.10
#> 4    No relief > Emergency room > Relief in ER  0.03528928   79.26
#> 5 No relief > Emergency room > Hospitalization  0.00007072 1172.26
```

[`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
draws the tree of a strategy from left to right, with the probability of
each branch, and
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
checks the tree: one root from which every node can be reached, values
for nodes and strategies of the model, no formula that uses the cycle or
the time, and, as the tree runs, probabilities between 0 and 1 that add
up to 1 at each chance node. The one-way, threshold, two-way, scenario
and probabilistic sensitivity analyses, the value of information,
subgroups, the budget impact (with every cost in the year people start)
and the report and methods take trees as they take cohort models; the
analyses over time or by health state refuse them. The validation
article compares this example and two more trees with rdecision, number
by number.

In the app, choose *Decision tree* as the model type on the Start page,
or in *Start a new model*, which asks for the nodes, one per line: the
first is the root and the others its branches. Step *3. Tree* lists the
nodes, each with the node it branches from, and draws the tree of a
strategy; step *6. Probabilities* takes the probability of each branch,
strategy by strategy, beside the diagram, and step *7. Costs and
effects* the cost in each category, QALYs and life years of each node.
The steps and cards that need time or health states are hidden, and the
Results page has a card *Paths* with each path of a strategy.

## Sensitivity analysis

The one-way analysis sets each parameter with DSA low and high values to
each value in turn.
[`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
fills empty values from the 95% interval of each parameter’s
distribution.

``` r

dsa <- pex_run_dsa(m)
tor <- pex_tornado(dsa, "Combination")
pex_plot_tornado(tor, currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-54-1.png)

A threshold analysis finds where the decision changes.
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
searches a range of values of one parameter, the others at their base
values, for the values at which a strategy’s incremental net monetary
benefit is 0. Here it finds the annual price of lamivudine up to which
the combination is cost-effective at GBP 20,000 per QALY:

``` r

th <- pex_threshold(m, "c_lami", "Combination", range = c(0, 15000))
th
#> Threshold analysis of c_lami (base case 2,086.5)
#> 
#> Combination is cost-effective compared with Monotherapy (at GBP 20,000 per QALY) when c_lami is below 9,236.99 (searched from 0 to 15,000).
pex_plot_threshold(th)
```

![](pexeasy_files/figure-html/unnamed-chunk-55-1.png)

The range defaults to the parameter’s DSA low and high values. The model
runs at 50 values in the range, and every change of sign between two of
them is refined to 1e-14 of the range, so a net benefit that goes down
and up again gives two thresholds.

A two-way analysis moves two parameters together.
[`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md) runs
the model over a grid of their values, the others at their base values,
and finds the strategy with the highest net monetary benefit at each
point. With the prices of the two treatments of the Sick-Sicker example
between 0 and 30,000 a year, each of the four strategies is the best
choice somewhere:

``` r

tw <- pex_twoway(pex_example("sick_sicker"), "c_trtA", "c_trtB",
                 x_range = c(0, 30000), y_range = c(0, 30000))
tw
#> Two-way sensitivity analysis of c_trtA and c_trtB
#> 
#> At USD 100,000 per QALY, B is optimal in the base case (c_trtA = 12,000, c_trtB = 13,000). Over the grid (c_trtA from 0 to 30,000 and c_trtB from 0 to 30,000, 31 values each), the optimal strategy is B at 37%, SoC at 33%, AB at 20% and A at 10% of the combinations.
pex_plot_twoway(tw)
```

![](pexeasy_files/figure-html/unnamed-chunk-56-1.png)

The grid has 31 values of each parameter by default (961 runs, done
together in a fraction of a second). The ranges default to the DSA low
and high values. The lines where the optimal strategy changes are the
two-way thresholds; between grid values the plot interpolates each
strategy’s net benefit, so they are smooth.

The probabilistic analysis draws all uncertain parameters at once. The
same seed always gives the same results.

``` r

psa <- pex_run_psa(m, n_sim = 1000, seed = 1)
summary(psa)
#> PSA results, mean (95% interval) over 1000 samples
#>  Strategy    Cost                       QALYs                 
#>  Monotherapy 45,222 (18,627 to 114,919) 8.004 (7.603 to 8.442)
#>  Combination 51,064 (24,012 to 118,371) 8.938 (8.375 to 9.490)
#> 
#> Compared with Monotherapy
#>  Strategy    Inc. cost               Inc. QALYs             ICER 
#>  Combination 5,842 (1,387 to 10,754) 0.934 (0.565 to 1.223) 6,255
#>  P(cost-effective)
#>  1.000            
#> 
#> Probability each strategy is optimal at GBP 20,000 per QALY:
#>   Monotherapy: 0.000
#>   Combination: 1.000
pex_plot_ce_plane(psa, "Combination")
```

![](pexeasy_files/figure-html/unnamed-chunk-57-1.png)

``` r

wtp <- seq(0, 30000, by = 500)
pex_plot_ceac(pex_ceac(psa, wtp), currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-57-2.png)

``` r

pex_plot_evpi(pex_evpi(psa, wtp), currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-57-3.png)

`as.data.frame(psa)` gives a table with a row per sample: the value of
each parameter in the sample and each strategy’s discounted costs, QALYs
and life years. The app’s PSA tab downloads the same table as a CSV file
(*Download samples*), for checks or plots in other software.

Some evidence comes as samples rather than as a mean and a standard
error: the posterior samples of a network meta-analysis, or bootstrap
samples of a regression.
[`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)
puts such a table, with a row per sample and a column per parameter,
into the model as a set, and its parameters take the distribution
“samples”. In each sample of the PSA, the parameters of a set take the
values of one of its samples together, which keeps their joint
distribution, skewed or correlated as it may be. A set with as many
samples as the PSA gives each sample of the PSA the sample with the same
number; a larger one gives samples drawn at random without replacement,
and a smaller one samples drawn with replacement, which `psa$checks`
points out. Here 500 illustrative samples of the relative risk of
combination therapy, as a network meta-analysis might give them, replace
its lognormal distribution, and the base case takes their median:

``` r

set.seed(2)
nma <- data.frame(rr_comb = exp(rnorm(500, log(0.509), 0.17)))
m_nma <- pex_set_samples(m, nma, "NMA", value = "median")
psa_nma <- pex_run_psa(m_nma, n_sim = 1000, seed = 1)
psa_nma$checks$message
#> [1] "Set 'NMA' has 500 samples, fewer than the PSA's 1,000, so they are drawn with replacement and some are used more than once."
```

The other parameters keep the values they take in `psa`, which has the
same seed. The base case and the one-way analyses use the parameter’s
value and DSA range, which
[`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
can set to the quantiles of its samples.
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
checks the sets, and
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
list them with each parameter’s number of samples, mean and interval. In
the app, *Samples for the PSA* under 5. Parameters (expert view) adds a
set from a CSV or text file whose columns are named after the
parameters, and removes one; the PSA tab lists the sets smaller than the
PSA.

The acceptability curves say how often each strategy has the highest net
benefit, not how much is lost when it does not. The expected loss curves
of
[`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md)
(Alarid-Escudero et al. 2019) give the net monetary benefit given up, on
average over the samples, by choosing each strategy rather than the best
one in each sample. The lowest curve is the strategy with the highest
expected net benefit, and its loss is the EVPI. The plot uses a log
scale, because the loss of a strategy that is clearly worse can be many
times that of the others; a curve that stops has reached 0, where the
strategy is best in every sample:

``` r

el <- pex_expected_loss(psa, wtp)
el[el$wtp == 20000, ]
#>      wtp    strategy     loss optimal
#> 81 20000 Monotherapy 12837.62   FALSE
#> 82 20000 Combination     0.00    TRUE
pex_plot_expected_loss(el, currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-59-1.png)

The expected value of partial perfect information (EVPPI) shows which
parameters drive the value of further research.
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
estimates it from the same samples, by regressing each strategy’s
incremental net benefit on one parameter at a time (the method of
Strong, Oakley and Brennan, 2014), at the model’s threshold. The
estimates vary with the samples, so use several thousand for decisions.
Here only two parameters have value. Perfect information on the medical
costs in state A would be worth almost as much as perfect information on
everything (the EVPI, the dashed line), but the EVPI is only about £2
per person, so further research would be worth little:

``` r

psa_5000 <- pex_run_psa(m, n_sim = 5000, seed = 1)
ev <- pex_evppi(psa_5000)
ev[ev$evppi > 0, c("parameter", "evppi")]
#>   parameter     evppi
#> 1   c_med_A 1.7973652
#> 2   rr_comb 0.2844403
attr(ev, "evpi")
#> [1] 2.042988
pex_plot_evppi(ev, currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-60-1.png)

These values are per person. Whether research is worth its cost depends
on how many people the decision affects:
[`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)
adds up the people treated each year over the years the decision
applies, with later years discounted (as in the ISPOR task force report
on value of information methods, Rothery et al. 2020), and the argument
`population` of
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) and
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) gives
the values for all of them. With 1,000 people a year for 10 years,
discounted at 6% a year as the costs, the decision affects about 7,800
people, and a study that costs more than the population EVPI would not
be worth doing:

``` r

pop <- pex_population(1000, years = 10, discount = 0.06)
pop
#> [1] 7801.692
pex_evpi(psa_5000, 20000, population = pop)
#>     wtp     evpi
#> 1 20000 15938.76
```

In the app, enter the people treated a year in the value of information
card of the PSA page; the plots and the report then show population
values.

A study often measures several parameters at once: a trial gives the
treatment effect and the utilities together. EVPPIs do not add up, so
the value of a group of parameters needs its own estimate.
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) takes
groups of two to four parameters as elements of a list and regresses on
all of them together (the tensor product of their splines, as the voi
package does with mgcv). In the Sick-Sicker model, each utility alone is
worth at most about \$35 per person, but the three together about \$178:
the benefit of treatment A turns on the difference between the utilities
of being Sick with and without it, which neither utility settles alone:

``` r

ss <- pex_example("sick_sicker")
psa_ss <- pex_run_psa(ss, n_sim = 5000, seed = 1)
ev_ss <- pex_evppi(psa_ss, parameters = list(
  "u_S1", "u_S2", "u_trtA", Utilities = c("u_S1", "u_S2", "u_trtA")))
ev_ss[, c("parameter", "n_parameters", "evppi")]
#>   parameter n_parameters     evppi
#> 1 Utilities            3 177.57077
#> 2      u_S1            1  34.72179
#> 3      u_S2            1   0.00000
#> 4    u_trtA            1   0.00000
```

A group has more coefficients than one parameter, so it needs more
samples: at least 50 for two parameters, 250 for three and 512 for four
or more. In the app, name groups of parameters under *Groups of
parameters* in the card of the EVPPI, one row per parameter. They are
saved with the model (`parameter_groups` in
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)), and
the plot and the report show them in a second color.

A group of five or more would need too many coefficients for splines, so
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
estimates it by Gaussian process regression (Strong, Oakley and Brennan
2014), as voi does, with the same results. Its cost grows with the cube
of the number of samples rather than with the number of parameters, so
it uses the first 5,000 samples at most and takes a few seconds per
strategy for 1,000; it has no standard error. The model’s groups take up
to 100 parameters. The three utilities with the costs of the two
treatments, from 1,000 samples:

``` r

psa_ss1000 <- pex_run_psa(ss, n_sim = 1000, seed = 1)
ev_five <- pex_evppi(psa_ss1000, parameters = list(
  "Utilities and costs" = c("u_S1", "u_S2", "u_trtA", "c_trtA", "c_trtB")))
ev_five[, c("parameter", "n_parameters", "evppi")]
#>             parameter n_parameters    evppi
#> 1 Utilities and costs            5 904.8058
```

The EVPPI is the value of knowing parameters exactly; a study of a given
size learns less.
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
estimates the expected value of sample information (EVSI) of a study for
several numbers of people, from the same samples and with the EVPPI’s
regressions (Strong, Oakley, Brennan and Breeze 2015), as voi’s `evsi()`
does: a count of the people with an event, which informs a probability
(`"binary"`, or `"trial_binary"` for two groups), or the mean of
measurements with a known standard deviation, which informs any
parameter (`"normal_known"`). A costing study of treatment A in the
Sick-Sicker model, whose patients’ costs vary with a standard deviation
of \$5,000, would be worth about \$155 per person with 100 patients,
three quarters of the EVPPI of the cost (\$205), and nearly all of it
with 1,000:

``` r

ev_cost <- pex_evsi(psa_ss, "c_trtA", "normal_known", sd = 5000)
ev_cost
#>      n      evsi
#> 1   10  12.73744
#> 2   25  65.56998
#> 3   50 104.35216
#> 4  100 154.85025
#> 5  250 180.23372
#> 6  500 191.62063
#> 7 1000 197.18781
pex_plot_evsi(ev_cost, currency = "USD")
```

![](pexeasy_files/figure-html/unnamed-chunk-64-1.png)

The estimates vary with the samples and can be far too high when few
samples change the best strategy: an estimate that falls as the study
grows, or one above the EVPPI, shows that more samples are needed. In
the app, the card *Value of a study* on the PSA page (expert view)
estimates the EVSI of a study and flags such estimates, and the report
and the methods take it (the argument `evsi` of
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)).

The population EVSI is the most a study could be worth, but the study
also costs money.
[`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md)
subtracts its cost, a setup cost plus a cost per person in the study (in
both groups of a trial), from the population EVSI: the expected net
benefit of sampling (ENBS; Ades, Lu and Claxton 2004), as voi’s `enbs()`
does. The size with the highest ENBS is the best of those estimated, and
a study is worth running only if its ENBS is above 0. For 10,000
patients a year over 10 years, discounted at 3.5% a year
([`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)),
the costing study above, at \$500,000 to set up and \$5,000 per patient,
would be best with 250 patients, worth about \$13.8 million more than it
costs, and 500 would be nearly as good:

``` r

en_cost <- pex_enbs(ev_cost, setup_cost = 500000, cost_per_person = 5000,
                    population = pex_population(10000, years = 10))
en_cost
#> Expected net benefit of sampling (ENBS) at 100,000 per QALY
#> Study: the mean of measurements of 'c_trtA', each with a standard deviation of 5,000
#> Population 86,076.87; the study costs 500,000 to set up and 5,000 per person
#> 
#>  People Population EVSI Study cost       ENBS
#>      10       1,096,399    550,000    546,399
#>      25       5,644,058    625,000  5,019,058
#>      50       8,982,307    750,000  8,232,307
#>     100      13,329,024  1,000,000 12,329,024
#>     250      15,513,954  1,750,000 13,763,954
#>     500      16,494,103  3,000,000 13,494,103
#>   1,000      16,973,308  5,500,000 11,473,308
#> 
#> The best of these sizes is 250 people (ENBS 13,763,954).
#> The smallest and largest sizes with an ENBS within 5% of it are 250 and 500 people.
pex_plot_enbs(en_cost, currency = "USD")
```

![](pexeasy_files/figure-html/unnamed-chunk-65-1.png)

The sizes whose ENBS is within 5% of the highest are nearly as good, and
another PSA could make one of them the best; more sizes (`n` in
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)) give a
finer answer. In the app, the card *Net benefit of a study* (expert
view) weighs the study estimated under *Value of a study* against its
costs, for the population under *Value of information*, and the report
and the methods take the result (the argument `enbs` of
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)).

voi’s `enbs()` multiplies its cost per participant by the size of each
group of a trial, which makes it the cost of two people, discounts the
population continuously, which gives about 2% fewer people than
[`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)
over 10 years at 3.5%, and takes a quarter of a range of costs as its
standard deviation. Given the same EVSI, half voi’s cost per
participant, voi’s population and voi’s ranges narrowed about their
midpoints to 98% of their width,
[`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) gives
voi’s ENBS, its standard deviation and the probability that the study is
worth its cost, as the validation article shows with voi’s vignette on
plots.

Each EVPPI and EVSI is an estimate from the samples, and `se = TRUE`
gives its standard error, as voi’s `evppi()` and `evsi()` do: the
standard deviation of the values of information given by 1,000 draws of
each regression’s coefficients from their posterior distribution
(Strong, Oakley and Brennan 2014). It shows how precisely the samples
determine the regression, so more samples make it smaller, but not how
far an estimate may be from the true value. The draws follow the PSA’s
seed, so the standard errors can be reproduced. The plots draw them 1.96
either side of each estimate, as lines across the bars of
[`pex_plot_evppi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
and as bands around the lines of
[`pex_plot_evsi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
and
[`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)
(whose standard errors are those of the population EVSI, the costs being
known):

``` r

ev_cost_se <- pex_evsi(psa_ss, "c_trtA", "normal_known", n = c(10, 100, 1000),
                       sd = 5000, se = TRUE)
ev_cost_se
#>      n      evsi       se
#> 1   10  12.73744  6.26008
#> 2  100 154.85025 32.33817
#> 3 1000 197.18781 37.75941
pex_plot_evsi(ev_cost_se, currency = "USD")
```

![](pexeasy_files/figure-html/unnamed-chunk-66-1.png)

The standard errors take up to ten times as long as the estimates. In
the app, the box *Standard errors (slower)* in the cards *Value of
information by parameter* and *Value of a study* adds them to the plots
and the tables, and the report and the methods include them: with the
argument `evppi_se` of
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
for the EVPPIs, and with the result given as `evsi` or `enbs` for a
study.

A study’s costs are often uncertain too. Given the 95% interval of
either cost (`setup_cost_range`, `cost_per_person_range`),
[`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) takes
the cost as normal, with a standard deviation of the interval’s width
over 3.92, and gives the standard deviation of each size’s ENBS, from
those of the costs and of the population EVSI when it has standard
errors, and the probability that a study of that size is worth its cost,
that its ENBS is above 0, as voi’s `enbs()` does. With a setup cost
between \$300,000 and \$700,000 and \$2,000 to \$8,000 per patient,
every size of the costing study is almost surely worth its cost, as the
costs’ uncertainty is small next to its value:

``` r

en_unsure <- pex_enbs(ev_cost, setup_cost = 500000, cost_per_person = 5000,
                      population = pex_population(10000, years = 10),
                      setup_cost_range = c(300000, 700000),
                      cost_per_person_range = c(2000, 8000))
en_unsure
#> Expected net benefit of sampling (ENBS) at 100,000 per QALY
#> Study: the mean of measurements of 'c_trtA', each with a standard deviation of 5,000
#> Population 86,076.87; the study costs 500,000 (95% interval 300,000 to 700,000) to set up and 5,000 (95% interval 2,000 to 8,000) per person
#> 
#>  People Population EVSI Study cost       ENBS Standard deviation of the ENBS
#>      10       1,096,399    550,000    546,399                        103,184
#>      25       5,644,058    625,000  5,019,058                        108,982
#>      50       8,982,307    750,000  8,232,307                        127,553
#>     100      13,329,024  1,000,000 12,329,024                        183,960
#>     250      15,513,954  1,750,000 13,763,954                        396,032
#>     500      16,494,103  3,000,000 13,494,103                        772,093
#>   1,000      16,973,308  5,500,000 11,473,308                      1,534,038
#>  Probability worth its cost
#>                        >99%
#>                        >99%
#>                        >99%
#>                        >99%
#>                        >99%
#>                        >99%
#>                        >99%
#> 
#> The best of these sizes is 250 people (ENBS 13,763,954).
#> The smallest and largest sizes with an ENBS within 5% of it are 250 and 500 people.
#> The probability that a study of 250 people is worth its cost is >99%.
pex_plot_enbs(en_unsure, currency = "USD")
```

![](pexeasy_files/figure-html/unnamed-chunk-67-1.png)

A probability is shown as “\>99%” or “\<1%” when it is that close to 1
or 0 but not exactly so. The plot draws bands 1.96 standard deviations
either side of the cost and of the ENBS. In the app, the card *Net
benefit of a study* takes the interval of each cost in the boxes beside
it.

PSA results are averages over random samples, so they have a Monte Carlo
error, which shrinks as samples are added.
[`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md)
gives the mean incremental net monetary benefit after each sample with
its 95% Monte Carlo interval; when the line no longer drifts and the
interval is narrow, more samples would not change the conclusion:

``` r

conv <- pex_convergence(psa_5000)
conv[conv$n %in% c(100, 1000, 5000), ]
#>         n    strategy     inmb    lower    upper
#> 100   100 Combination 13119.81 12439.80 13799.81
#> 1000 1000 Combination 12810.06 12578.89 13041.23
#> 5000 5000 Combination 12709.42 12603.88 12814.97
pex_plot_convergence(conv, currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-68-1.png)

### A PSA made elsewhere

Many PSAs are run outside PEx Easy: in a spreadsheet, in TreeAge or with
another R package.
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) makes a
PSA from the samples of such a PSA, as the web tools SAVI and BCEAweb
take them ([Tuffaha et al.
2021](https://doi.org/10.1007/s40258-021-00662-4)): a table of each
sample’s costs of each strategy, one of their effects and, for the value
of information of parameters, one of the parameters’ values. The result
is a `pex_psa`, as from
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md),
so [`summary()`](https://rdrr.io/r/base/summary.html),
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md),
[`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md),
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md),
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md),
[`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md)
and
[`pex_plot_ce_plane()`](https://pexeasy.ipen.page/reference/pex_plots.md)
take it. Here the three tables of `psa_5000` are written to CSV files,
as other software would write them, and read back:

``` r

files <- file.path(tempdir(), c("costs.csv", "effects.csv", "parameters.csv"))
utils::write.csv(psa_5000$cost, files[1], row.names = FALSE)
utils::write.csv(psa_5000$qaly, files[2], row.names = FALSE)
utils::write.csv(psa_5000$params, files[3], row.names = FALSE)
made <- pex_psa(utils::read.csv(files[1]), utils::read.csv(files[2]),
                utils::read.csv(files[3]), wtp = 20000)
summary(made)
#> PSA results, mean (95% interval) over 5000 samples
#>  Strategy    Cost                       QALYs                 
#>  Monotherapy 44,969 (18,485 to 101,793) 7.998 (7.582 to 8.413)
#>  Combination 50,858 (24,064 to 106,658) 8.928 (8.392 to 9.433)
#> 
#> Compared with Monotherapy
#>  Strategy    Inc. cost               Inc. QALYs             ICER 
#>  Combination 5,889 (2,289 to 11,790) 0.930 (0.554 to 1.226) 6,333
#>  P(cost-effective)
#>  0.999            
#> 
#> Probability each strategy is optimal at GBP 20,000 per QALY:
#>   Monotherapy: 0.001
#>   Combination: 0.999
ev_made <- pex_evppi(made)
ev_made[ev_made$evppi > 0, c("parameter", "evppi")]
#>   parameter     evppi
#> 1   c_med_A 1.7973652
#> 2   rr_comb 0.2844403
```

The results are those of `psa_5000`, but for the life years, which the
tables do not have. The columns of the costs and of the effects are the
strategies, taken in order as dampack, BCEA and voi take them, and named
by the column names of the costs or by `strategies`. Tables of costs and
effects whose columns have different names are refused, as their orders
may differ, unless `strategies` names the strategies; so is a table
whose columns are the strategies of `strategies` in another order. The
effects are called QALYs in the results: with another measure of effect,
such as life years, the threshold `wtp` is per unit of it. A parameter
that takes one value in every sample is fixed, so that
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
estimates by default the EVPPI of those that vary, and
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) takes
groups of parameters as for a model’s PSA. Such a PSA has no model, so
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
and
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
refuse it. Its `seed` is that of the standard errors of the value of
information and of the study’s data in
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md), drawn
past one uniform per sample and parameter. Samples drawn in R may have
taken more, two per draw of
[`rnorm()`](https://rdrr.io/r/stats/Normal.html) for one, which those
draws would then reuse: give
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) a seed
other than theirs. The validation article makes the samples of
dampack’s, BCEA’s and voi’s examples into PSAs with
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md).

In the app, the panel *A PSA made elsewhere* of Sensitivity \>
Probabilistic (PSA), in both views, reads the three tables from CSV,
tab-separated or text files, with names in their first lines. A first
column of the rows’ names is left out, as
[`write.csv()`](https://rdrr.io/r/utils/write.table.html) and pandas
write them, or as
[`write.table()`](https://rdrr.io/r/utils/write.table.html) writes them,
with one name fewer in the first line; so is a first column that numbers
the samples from 1 or 0 in order, as TreeAge and spreadsheets number
iterations. A note under the files says what each gives and what was
left out, or what is wrong, with its line. The names of the strategies,
the comparator, the willingness to pay and the currency are those of
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md), and the
Random seed above is its seed when *Use these samples* is clicked: a
note under them asks for one other than the seed that drew the samples,
if they were drawn in R. *Use these samples* shows the PSA in the cards
of the page, as a PSA of the model, until *Run PSA* runs the model’s or
another model is opened. A blank discount rate of the population under
*Value of information* is then 0%, as the PSA has no model to give one,
and the report and the methods leave the PSA out.

### Scenario analysis

A scenario is a named set of changes to the base case, such as a shorter
time horizon, other discount rates or a treatment effect that lasts
longer. The examples come with a few scenarios, as illustrations (they
are not part of the publications):

``` r

m$scenarios
#>                 scenario            input                          value
#> 1  Time horizon 10 years     time_horizon                             10
#> 2 Lamivudine for 3 years               rr ifelse(cycle <= 3, rr_comb, 1)
#> 3 Lamivudine for 3 years         c_lami_t  ifelse(cycle <= 3, c_lami, 0)
#> 4    Discount rates 3.5%   discount_costs                          0.035
#> 5    Discount rates 3.5% discount_effects                          0.035
```

Each row changes one input of the scenario:

- a parameter, to a number;
- a calculation, to a new formula. The calculation’s own name stands for
  its base-case formula, so `c_lami_t * 1.1` raises the lamivudine cost
  by 10% and keeps the base-case rule that it is paid in the first two
  years only;
- a setting: `time_horizon` (in years, rounded to whole cycles),
  `discount_costs` and `discount_effects` (annual rates, such as 0.035),
  `correction` or `discount_timing`.

[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
lists scenario rows that cannot be used among its warnings (they do not
stop the base case), and
[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
stops with a message that names them. Each scenario is checked and run
as a model of its own, so its results are exactly those of the changed
model.

``` r

sc <- pex_run_scenarios(m)
sc
#> Scenario analysis: the base case and 3 scenarios
#> Compared with Monotherapy (threshold GBP 20,000 per QALY)
#> 
#> Combination
#>  Scenario               Inc. cost Inc. QALYs ICER  INMB  
#>  Base case              5,938     0.946      6,276 12,985
#>  Time horizon 10 years  4,679     0.648      7,224 8,277 
#>  Lamivudine for 3 years 8,822     1.410      6,257 19,377
#>  Discount rates 3.5%    6,906     0.705      9,791 7,200
cmp <- pex_compare_scenarios(sc, "Combination")
pex_plot_scenarios(cmp, currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-71-1.png)

The plot shows the incremental net monetary benefit at the model’s
threshold; `outcome = "icer"` shows ICERs instead. In the app, scenarios
are edited and run under *Sensitivity*, *Scenarios*, and renaming a
parameter or calculation updates the scenarios that use it.

A scenario’s results come from one run. How uncertain the decision is
under the scenario’s assumptions is the question of its PSA, which
[`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
runs with `scenario` (in the app, choose the scenario in the PSA tab).
It is the PSA of the scenario’s model, drawn with the same random
numbers as the PSA of the base case, so the two differ only by the
scenario’s changes. A parameter whose value the scenario changes keeps
its distribution and standard error, centered on the new value. Only a
uniform distribution, drawn from its minimum to its maximum, ignores the
value, and the checks of the PSA say so; they also list the other
warnings of the scenario’s model that the base case does not have.

``` r

psa_lami <- pex_run_psa(m, n_sim = 1000, seed = 1,
                        scenario = "Lamivudine for 3 years")
summary(psa_lami)
#> PSA results of scenario 'Lamivudine for 3 years', mean (95% interval) over 1000 samples
#>  Strategy    Cost                       QALYs                  
#>  Monotherapy 45,222 (18,627 to 114,919) 8.004 (7.603 to 8.442) 
#>  Combination 53,902 (26,599 to 120,009) 9.396 (8.695 to 10.027)
#> 
#> Compared with Monotherapy
#>  Strategy    Inc. cost               Inc. QALYs             ICER 
#>  Combination 8,680 (2,948 to 15,363) 1.392 (0.841 to 1.823) 6,237
#>  P(cost-effective)
#>  1.000            
#> 
#> Probability each strategy is optimal at GBP 20,000 per QALY:
#>   Monotherapy: 0.000
#>   Combination: 1.000
```

[`pex_apply_scenario()`](https://pexeasy.ipen.page/reference/pex_apply_scenario.md)
returns the model with the changes of one scenario, for its other
analyses.

### Subgroup analysis

Results often differ between groups of patients, such as those of
different ages or sexes. A subgroup analysis describes this
heterogeneity, which is not uncertainty about the inputs. Each subgroup
changes some parameters, or the formulas of some calculations, and is
run as a model of its own. The population’s costs, QALYs and life years
are the subgroups’ results weighted by their shares of the population,
and its ICER comes from these means. When the outcomes are not linear in
the characteristics that differ between the subgroups, the population’s
results can differ from those of a patient with average characteristics
(Zaric 2003). The THR model takes the patients’ age and sex as
parameters; the weights here are illustrative:

``` r

thr_sg <- pex_set_subgroups(pex_example("thr"),
                            data.frame(age_init = c(50, 60, 70, 50, 60, 70),
                                       sex = c(0, 0, 0, 1, 1, 1)),
                            names = paste(rep(c("Women", "Men"), each = 3),
                                          c(50, 60, 70)),
                            weights = c(10, 25, 20, 8, 20, 17))
sg <- pex_run_subgroups(thr_sg)
sg
#> Subgroup analysis: 6 subgroups, weighted by their shares of the population
#> Compared with Standard (threshold GBP 20,000 per QALY)
#> 
#> NP1
#>  Subgroup   Share Inc. cost Inc. QALYs ICER  INMB 
#>  Base case        98        0.045      2,199 792  
#>  Women 50   10%   20        0.113      173   2,238
#>  Women 60   25%   98        0.045      2,199 792  
#>  Women 70   20%   145       0.015      9,553 159  
#>  Men 50     8%    -120      0.183      -     3,779
#>  Men 60     20%   29        0.070      415   1,367
#>  Men 70     17%   115       0.023      5,002 346  
#>  Population 100%  71        0.058      1,229 1,088
pex_plot_subgroups(pex_compare_subgroups(sg), currency = "GBP")
```

![](pexeasy_files/figure-html/unnamed-chunk-73-1.png)

The weights are divided by their sum, so they can be counts, percentages
or shares; without weights, the subgroups have equal shares. A subgroup
that changes nothing has the results of the base case.
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
lists subgroup rows that cannot be used among its warnings, and
[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
stops with a message that names them.
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
take the results in their argument `subgroups`. In the app, subgroups
are edited and run under *Sensitivity*, *Subgroups*. *Paste a table*
reads a table copied from a spreadsheet, with a header row and a row per
subgroup: a column named after each parameter or calculation that the
subgroups change, and optional columns named name, weight and
description. Renaming a parameter or calculation updates the subgroups
that use it.

## Budget impact

A budget impact analysis estimates what adopting a new technology would
cost the budget holder in each of the next few years (Sullivan et
al. 2014). The model’s budget table gives the number of people who start
each strategy in each year without the technology (the current mix) and
with it (the new mix). People already treated count as starting in
year 1. In the HIV example’s illustrative table, 1,000 people start in
year 1 and 250 in each later year; combination therapy takes a quarter
of them in year 1 and four in five from year 4:

``` r

m$budget
#>    year    strategy current new
#> 1     1 Monotherapy    1000 750
#> 2     1 Combination       0 250
#> 3     2 Monotherapy     250 125
#> 4     2 Combination       0 125
#> 5     3 Monotherapy     250  75
#> 6     3 Combination       0 175
#> 7     4 Monotherapy     250  50
#> 8     4 Combination       0 200
#> 9     5 Monotherapy     250  50
#> 10    5 Combination       0 200
```

[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
follows each year’s starters as a cohort of the model, from its start,
and adds up the cohorts. The costs are not discounted, because the
budget holder pays them in the year they fall, and the model must run
for at least as many years as the budget. The results come from the base
case.

``` r

bi <- pex_budget_impact(res)
bi
#> Budget impact, undiscounted (GBP)
#>  Year Current mix    New mix Budget impact Cumulative impact
#>     1   5,462,569  5,928,984       466,415           466,415
#>     2   7,425,153  8,036,163       611,010         1,077,425
#>     3   9,274,379  9,691,862       417,483         1,494,908
#>     4  10,860,413 11,431,204       570,791         2,065,699
#>     5  12,151,124 12,806,216       655,092         2,720,791
#> Cost categories: medical, drug
pex_plot_budget_impact(bi)
```

![](pexeasy_files/figure-html/unnamed-chunk-75-1.png)

`bi$by_strategy` and `bi$by_category` break the costs down by strategy
and by cost category. `categories` keeps only some of the categories,
such as the costs that one budget pays. Combination therapy raises the
drug costs and lowers the costs of medical care:

``` r

pex_budget_impact(res, categories = "medical")$years
#>   year cost_current cost_new     impact cumulative_impact
#> 1    1      3206902  3151554  -55348.22         -55348.22
#> 2    2      4665241  4488766 -176474.42        -231822.63
#> 3    3      6087025  5849859 -237165.34        -468987.97
#> 4    4      7327668  7059959 -267709.84        -736697.80
#> 5    5      8347673  8077750 -269922.92       -1006620.72
```

The PSA of a model with a budget table also keeps each sample’s costs in
the years of the table, so
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
of the PSA gives the budget impact of each sample: each year’s mean over
the samples with its 95% interval, the probability that the new mix
costs more, and the interval of the cumulative impact. Each sample’s
results are in `psa_bi$samples`.

``` r

psa_bi <- pex_budget_impact(psa)
psa_bi
#> Budget impact, undiscounted (GBP): means over 1,000 PSA samples, with 95% intervals
#>  Year Current mix    New mix Budget impact, mean (95% interval)
#>     1   5,466,169  5,929,753       463,584 (116,989 to 736,637)
#>     2   7,458,059  8,060,293    602,234 (-392,830 to 1,209,717)
#>     3   9,339,485  9,743,622  404,137 (-1,034,380 to 1,200,656)
#>     4  10,955,458 11,508,750  553,292 (-1,240,565 to 1,539,963)
#>     5  12,272,156 12,906,184  634,028 (-1,405,046 to 1,767,904)
#>  Cumulative impact, mean (95% interval) Probability the new mix costs more
#>            463,584 (116,989 to 736,637)                              0.992
#>       1,065,818 (-229,757 to 1,942,500)                              0.938
#>     1,469,955 (-1,283,397 to 3,126,831)                              0.844
#>     2,023,248 (-2,421,908 to 4,670,971)                              0.859
#>     2,657,276 (-3,814,475 to 6,439,335)                              0.863
#> Cost categories: medical, drug
pex_plot_budget_impact(psa_bi)
```

![](pexeasy_files/figure-html/unnamed-chunk-77-1.png)

[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
of a scenario analysis gives the budget impact of the base case and of
each scenario, each with the costs of its own model and the people of
the budget table: each year’s impact, the total and its change from the
base case. A scenario whose time horizon is shorter than the budget is
not computed, and says why. Giving lamivudine for three years rather
than two raises the budget impact; the other two scenarios change the
time horizon and the discount rates, which leave the undiscounted costs
of the five years unchanged.

``` r

sc_bi <- pex_budget_impact(sc)
sc_bi
#> Budget impact of each scenario, undiscounted (GBP)
#>  Scenario                Year 1  Year 2  Year 3  Year 4  Year 5     Total
#>  Base case              466,415 611,010 417,483 570,791 655,092 2,720,791
#>  Time horizon 10 years  466,415 611,010 417,483 570,791 655,092 2,720,791
#>  Lamivudine for 3 years 466,415 611,010 863,971 756,251 949,299 3,646,947
#>  Discount rates 3.5%    466,415 611,010 417,483 570,791 655,092 2,720,791
#>  Change from the base case
#>                          0
#>                          0
#>                    926,156
#>                          0
#> Cost categories: medical, drug
pex_plot_budget_impact(sc_bi)
```

![](pexeasy_files/figure-html/unnamed-chunk-78-1.png)

In the app, the *Budget impact* card of the Results page has the budget
table, which can be pasted from a spreadsheet, and boxes to choose the
cost categories. The table is saved with the model and changes no other
result, so it can be edited after a PSA; a table with more years than
the PSA kept needs the PSA to be run again. The PSA tab shows the budget
impact of its samples, and the Scenarios tab that of each scenario.

## Saving and sharing

Models are saved as JSON, the format of the app’s *Save* and *Open*
buttons. JSON files hold text and numbers only, never code, and every
formula is checked again when a model is opened.

``` r

path <- tempfile(fileext = ".json")
pex_write_json(m, path)
identical(pex_read_json(path), m)
#> [1] TRUE
```

A model file also keeps the choices made on the analysis pages, so a
model can be built and analyzed over several visits: the number of PSA
samples and the seed, the highest threshold of the acceptability curves,
the parameters, strategy and ranges of the threshold and two-way
analyses, the population of the value of information and the cost
categories of the budget impact
([`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)).
Opening the file shows them again. They change no result. While the
model has changes that are not saved, the *Save* button at the top of
the app is marked with a dot, opening another model asks first, and the
browser asks before the page is closed or reloaded.

``` r

m3 <- m
m3$analysis_settings <- pex_analysis_settings(
  psa_samples = 5000, threshold_parameter = "rr_comb", threshold_low = 0.3,
  threshold_high = 0.8)
pex_write_json(m3, path)
pex_read_json(path)$analysis_settings$threshold_parameter
#> [1] "rr_comb"
```

[`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
lists what one version of a model changes from another, for a record of
the changes or a review of them: the settings, and each row added,
removed or changed, with the old and the new values. In the app, the
*Changes* card of the *Save and export* page lists what the current
model changes from the model as it was opened, or from a saved model
chosen in the card.

``` r

m2 <- m
m2$parameters$value[m2$parameters$name == "rr_comb"] <- 0.45
m2$settings$n_cycles <- 30
pex_changes(m, m2)
#> 2 changes from 'HIV: combination versus monotherapy' to 'HIV: combination versus monotherapy':
#> 
#> Settings
#>   changed Number of cycles: 20 -> 30
#> 
#> Parameters
#>   changed rr_comb: Value 0.509 -> 0.45
```

The web version also shares models as links: *Share as a link* on its
*Save and export* page creates a link that holds the whole model,
compressed, after `#model=`. Browsers do not send that part of a link to
the web host, so the model is stored only in the link, and anyone with
the link can open it, with any patient data it holds. The app says so
with each link, before it can be copied: a link has no password, does
not expire, and stays in browser histories and in the emails and chats
it is sent in. Opening the link opens the model in the app, checked as a
model file is.
[`pex_to_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
writes such a link in R, given the address of the web app, and
[`pex_from_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
reads the model back.

``` r

link <- pex_to_link(m, "https://example.org/pexeasy/app/")
nchar(link)
#> [1] 3538
identical(pex_from_link(link), m)
#> [1] TRUE
```

[`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
writes R code that rebuilds and runs the model, for review, version
control or further work in R. Its last lines are the sensitivity
analyses, commented out, with the analysis settings saved with the
model.

``` r

script <- strsplit(pex_to_r_script(m3), "\n")[[1]]
cat(head(script, 12), sep = "\n")
#> # PEx Easy model: HIV: combination versus monotherapy
#> # Exported from PEx Easy 1.0.0.
#> 
#> library(PExEasy)
#> 
#> model <- pex_model(
#>   name = "HIV: combination versus monotherapy",
#>   description = "Zidovudine monotherapy versus zidovudine plus lamivudine in HIV (Chancellor et al. 1997), as in Briggs, Claxton and Sculpher (2006). Transition probabilities come from counts of annual transitions (sampled as a Dirichlet distribution in the PSA). Lamivudine is given for 2 years, during which combination therapy reduces the risk of progression. Effects are life years (utility 1 in every living state). Costs and SEs of the cost parameters are illustrative for the PSA, and so is the budget table (the people who start each strategy each year).",
#>   settings = pex_settings(
#>     cycle_length = 1,
#>     cycle_unit = "years",
#>     n_cycles = 20L,
cat(grep("^# (threshold|psa) <-", script, value = TRUE), sep = "\n")
#> # threshold <- pex_threshold(model, "rr_comb", "Combination", range = c(0.3, 0.8))
#> # psa <- pex_run_psa(model, n_sim = 5000, seed = 12345)
```

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
writes a report for readers who will not open the model: one web page
with the model in full (settings, states, strategies, parameters and
every formula), its checks and results, and the sensitivity analyses it
is given. It works offline and prints to PDF from the browser. The app’s
*Save and export* tab downloads the same report, with the analyses that
are up to date.

``` r

report <- tempfile(fileext = ".html")
pex_report(m, report, dsa = dsa, scenarios = sc, psa = psa, threshold = th)
```

[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
writes the methods of the model in the words and equations of a methods
section, to adapt for a paper, a protocol or a submission: the type of
model and its structure, the time horizon, the within-cycle correction
and the discounting, the equations by which the costs, QALYs and life
years of each cycle were counted, every input and formula, how each
sensitivity analysis it is given was run, the base-case results and the
references of the methods used. Every sentence and equation follows from
the model and the analyses by fixed rules, so the same model and
analyses always give the same text: nothing is written freely. What a
model does not record, such as the decision problem, the perspective and
the price year of the costs, is left for the authors to add (the CHEERS
2022 checklist lists what to report). The Markdown file has the
equations in LaTeX, for Quarto, R Markdown or pandoc, which turns it
into a Word document; the web page has them in HTML and pastes into a
word processor. The *Methods* card of the *Save and export* tab
downloads both, with the analyses that are up to date.

``` r

methods <- pex_methods(m, dsa = dsa, scenarios = sc, psa = psa, threshold = th)
lines <- strsplit(methods, "\n")[[1]]
start <- match("## Key points", lines)
cat(lines[start:(start + 8)], sep = "\n")
#> ## Key points
#> 
#> - A Markov cohort model with 4 health states (CD4 200-500, CD4 below 200, AIDS and Death) compared 2 strategies: Monotherapy (the comparator) and Combination.
#> - The model ran 20 cycles of 1 year, a time horizon of 20 years.
#> - No within-cycle correction was applied: people were counted in the state they were in at the end of each cycle.
#> - Costs were discounted at 6% per year and QALYs and life years at 0% per year, each cycle from its end.
#> - Outcomes: costs in GBP (cost categories: medical and drug), QALYs and life years; the willingness to pay was GBP 20,000 per QALY.
#> - Sensitivity analyses: one-way, threshold, scenario and probabilistic.
#> - Budget impact: the costs of the people starting each strategy over 5 years.
pex_methods(m, tempfile(fileext = ".html"), dsa = dsa, psa = psa)
```

## The app and R

Everything the app does, R can do, and nearly everything the R functions
do is in the app. This table shows where each task is in the app and
which functions do it in R:

| Task | In the app | In R |
|----|----|----|
| Build a model | *Build*, steps 1 to 8, with diagrams of the states, events or tree | [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md), [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md), [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md) |
| Standard errors from a confidence interval | 5\. Parameters | [`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md) |
| Correlations between parameters | 5\. Parameters, *Paste a matrix* (expert view) | [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md) |
| Sets of samples for the PSA | 5\. Parameters, *Samples for the PSA* (expert view) | [`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md) |
| DSA ranges from the distributions | 5\. Parameters | [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md) |
| Survival curves | 6a. Fit survival curves | [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md), [`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md), [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md), [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md) |
| What each event of a simulation changes | 7\. Reactions and outcomes | [`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md) |
| Resources the patients of a simulation share | 3\. Events; *Patients share the resources* in 2. Settings | `pex_model(resources = )`, `pex_settings(constrained = TRUE)` |
| Checks | *Status*, *Next steps*, *Changes* | [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md), [`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md), [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md) |
| Base-case results | *Results* | [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), [`summary()`](https://rdrr.io/r/base/summary.html), [`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md), [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md), [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md), [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md), [`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md), [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md) |
| Budget impact, of the base case, a PSA or each scenario | *Results*; *Sensitivity*, *Probabilistic* and *Scenarios* | [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md) |
| Monte Carlo error of a simulation | *Results*, *Repeated runs* | [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md) |
| One-way, threshold and two-way analyses | *Sensitivity* | [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md), [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md), [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md), [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md) |
| Scenarios and subgroups | *Sensitivity*; subgroups also with *Paste a table* | [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md), [`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md), [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md) and their `pex_compare_*()` |
| PSA, of the base case or a scenario | *Sensitivity*, *Probabilistic* | [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md), [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md), [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html), [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md), [`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md) |
| Expected loss and the value of information | *Sensitivity*, *Probabilistic* (expert view) | [`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md), [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md), [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md), [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md), [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md), [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md) |
| Files | *Save and export*; *Share as a link* in the web version | [`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md), [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md), [`pex_to_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md), [`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md), [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md), [`pex_to_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md), [`pex_from_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md), [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md), [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md), [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md) |

Each analysis has its plot in the app and in the report (`pex_plot_*()`
in R). In the app, a plot of curves has a line under it that reads the
curves where the pointer is, with the values the model computed at the
nearest point of the horizontal axis: on the HIV example’s cohort trace
of combination therapy, pointing at 10 years shows *At 10 years: CD4
200-500 5.4%; CD4 below 200 6.6%; AIDS 27.1%; Death 60.9%*. The plots of
curves are the cohort trace, survival and results over time (*Results*),
a partitioned survival model’s curves (step 6), the threshold analysis
and the PSA’s curves (*Sensitivity*), and the curves of step 6a. Plots
of points and bars read the point or bar nearest the pointer instead: on
the HIV example’s efficiency frontier, pointing at combination therapy
shows *Combination: QALYs 8.937; cost 50,602; on the frontier, ICER
6,276 against Monotherapy*, and a bar of the tornado diagram gives the
result at the parameter’s low and high values. Every other plot of the
app has this line but the cost-effectiveness plane.

A few things need R, for these reasons:

- **Fitted flexsurv models**
  ([`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)):
  a fitted model is an R object, which a web page cannot receive. Step
  6a fits the same distributions to patient data or to published curves,
  and a model built in R with
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  opens in the app.
- **The model of one scenario**
  ([`pex_apply_scenario()`](https://pexeasy.ipen.page/reference/pex_apply_scenario.md)),
  for its one-way, threshold or two-way analyses: the app runs each
  scenario and the PSA of one; for the other analyses, make the
  scenario’s values the base case.
- **Running patient-level simulations**: the web version builds, checks
  and saves them, and *Run simulation* gives the files and the lines of
  R that run them on your computer; to run them itself, the web version
  would first download WARDEN, about 80 MB, into the browser.
- **WARDEN’s code statements and functions, and Sobol points**
  (simulations written partly in R code, quasi-random numbers): the
  first are planned for the app’s simulations, and Sobol points need a
  package that PEx Easy does not use. WARDEN’s articles show both in R.
- **WARDEN’s own functions**: those a formula can use are on the app’s
  list of functions, and WARDEN runs the app’s simulations. Its other
  functions, such as the event queues and the debug mode, are for
  programmers; the R script of a simulation is WARDEN code that can use
  them.
- **[`print()`](https://rdrr.io/r/base/print.html) and
  [`summary()`](https://rdrr.io/r/base/summary.html)**: the R console’s
  view of what the app shows on its pages.

## How the results are calculated

- The trace is `m[t] = m[t - 1] %*% P[t]`, where `P[t]` is the
  transition matrix of cycle `t`. Every matrix is checked in every cycle
  (and every PSA sample): probabilities must lie between 0 and 1 and
  each row must add up to 1, otherwise the run stops and says where.
- Within-cycle correction: the trapezoidal method (default) counts the
  average of the cohort at the start and end of each cycle; `"start"`
  and `"end"` count it at one point.
- Discounting: cycle `t` of length `h` years is discounted by
  `(1 + r)^-((t - 1) h)` (`discount_timing = "start"`, default: the
  first cycle is not discounted) or `(1 + r)^-(t h)` (`"end"`).
- One-off entry values apply to people who move into a state during a
  cycle.
- Partitioned survival: the curves are evaluated at the cycle boundaries
  `0, h, 2h, ...`, and the trace is the difference between the curve of
  each alive state and the curve of the state before it (the dead state
  has 1 minus the last curve). Correction and discounting are then those
  of a Markov model, and one-off values on the dead state apply to the
  change in its share.
- Time in a state: when a formula of a state uses `cycle_in_state` or
  `time_in_state`, the cohort in that state is split by the number of
  cycles spent there. People who arrive start in cycle 1, those who stay
  move on by one cycle (the last cycle tracked keeps those who stay) and
  anyone who leaves and comes back starts again from cycle 1. The trace
  shows each state’s total.
- Decision trees: the share of a strategy’s people who reach a node is
  the product of the probabilities on its path, checked at each chance
  node as a row of a transition matrix is. The costs, QALYs and life
  years add up each node’s values times that share, without discounting.
- The incremental analysis removes dominated and extendedly dominated
  strategies before calculating ICERs along the efficiency frontier.

The engine reproduces the published results of the HIV model (ICER of
GBP 6,276 per life year gained) and the total hip replacement model (GBP
2,199 per QALY gained) from *Decision Modelling for Health Economic
Evaluation* (Briggs, Claxton and Sculpher, 2006); both are part of the
package tests. The article [PEx Easy: checks against published models
and other R
packages](https://pexeasy.ipen.page/articles/pexeasy_validation.md) also
compares PEx Easy with the Sick-Sicker tutorial, WARDEN’s discrete event
simulation engine, heemod, hesim, flexsurv, mgcv, dampack, BCEA and
rdecision, including partitioned survival models in heemod and hesim,
survival curves fitted to data in flexsurv and decision trees in
rdecision.

Formulas are evaluated in a restricted environment that only allows
arithmetic, comparisons and a short list of functions, so a model file
cannot run arbitrary code.
