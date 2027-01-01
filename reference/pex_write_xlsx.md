# Write a PExEasy model and its results to an Excel workbook

Writes the model's inputs and results to an Excel workbook (.xlsx), for
review, for the tables of a dossier or for further work in a
spreadsheet. The first sheet, About, lists the others: the settings; one
sheet for each part of the inputs that has rows, named as the model's
sections (`states`, `parameters`, ...); the base case (each strategy's
results, the comparison with the comparator, the full incremental
analysis, the costs by category, the results by state, the cohort trace
and each cycle's results, or a decision tree's paths, or a simulation's
patients); its checks; and the DSA, the scenarios, the PSA samples, the
PSA of every scenario or subgroup and the distributional analysis when
they are given.

## Usage

``` r
pex_write_xlsx(
  model,
  file,
  dsa = NULL,
  scenarios = NULL,
  psa = NULL,
  psa_scenarios = NULL,
  psa_subgroups = NULL,
  dcea = NULL,
  template = FALSE,
  price_curve = NULL,
  headroom = NULL,
  implementation = NULL,
  mdp = NULL,
  live = FALSE,
  evsi = NULL,
  twoway = NULL,
  threshold = NULL,
  subgroups = NULL
)
```

## Arguments

- model:

  A PExEasy model (see
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)), a
  system dynamics model (see
  [`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md)),
  a network (see
  [`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md))
  or a result of
  [`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md).

- file:

  Path of the workbook to write, usually ending in `.xlsx`.

- dsa, scenarios, psa:

  Optional results of
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  and
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  on this version of the model.

- psa_scenarios, psa_subgroups:

  Optional results of
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  and
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
  on this version of the model: each run's means, net benefits and
  probabilities of being the most cost-effective at the threshold.

- dcea:

  Optional result of
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) for
  this model: its summary and its groups.

- template:

  `TRUE` for a template of the model's inputs (see Details).

- price_curve, headroom, implementation:

  Optional results of
  [`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md),
  [`pex_headroom()`](https://pexeasy.ipen.page/reference/pex_headroom.md)
  and
  [`pex_implementation()`](https://pexeasy.ipen.page/reference/pex_implementation.md)
  for this model, each on a sheet.

- mdp:

  Optional result of
  [`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md),
  [`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md) or
  [`pex_rl()`](https://pexeasy.ipen.page/reference/pex_rl.md) for this
  model: its tables, and with `live = TRUE` Live MDP for
  [`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md)'s, Live
  RL for [`pex_rl()`](https://pexeasy.ipen.page/reference/pex_rl.md)'s
  and Live POMDP for
  [`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md)'s
  (see Details).

- live:

  `TRUE` to add the live sheets, which compute the model with Excel
  formulas (see Details).

- evsi:

  Optional result of
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) on
  `psa`, for the live workbook: its study, as Live EVSI computes it (see
  Details).

- twoway, threshold:

  Optional results of
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  and
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  on this model, for the live workbook: run again on Live two-way and
  Live threshold (see Details).

- subgroups:

  Optional result of
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  on this version of the model: its results on a sheet, and for the live
  workbook run again on Live subgroups (see Details).

## Value

`file`, invisibly: the name it was written to, an .xlsm for a workbook
with macros.

## Details

With `template = TRUE`, the workbook is a template to fill in and read
back with
[`pex_read_xlsx()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md):
the About and Settings sheets and one sheet for every part of the inputs
that this type of model uses, empty ones with their column names, and no
results.

With `live = TRUE`, the workbook also has sheets whose cells are Excel
formulas that compute the base case as PExEasy does (D384): Live
parameters (each parameter's value used, linked to its input on the
parameters sheet), Live calculations, Live tables, Live cycles (each
cycle's time and discount factors, the general population's risk of
death and utilities by age), a sheet per strategy (its transitions or
survival curves, its values, the cohort's trace and each cycle's values,
or a decision tree node by node) and Live results. Change an input on
the parameters, tables or states sheet, a discount rate or the threshold
in Settings, and the live sheets follow; the formulas of the model are
fixed when the workbook is written. Each formula cell also holds
PExEasy's value, and the workbook is recalculated when it opens. The
formulas use Excel 2010's functions, which LibreOffice also has. This
version writes Markov models, with transitions as probabilities or
yearly rates (a sheet of matrices per strategy computes the matrix
exponential as PExEasy does, and the exact time in each state), states
that track the time spent in them (their people by cycle in the state,
and Live time in state), the general population's risk of death as the
lowest and utilities that fall with age, and cycles of several lengths;
partitioned survival models, with curves built cycle by cycle; and
decision trees. Every function of a formula has an Excel formula,
spline, generalised F and fractional polynomial curves included. It
refuses, with a message that names it, what it does not write yet (other
types of model); a model with confidential values is refused, as its
workbook would show them. A model's subgroups are left out: the live
sheets compute its base case, as
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) does.

A system dynamics model
([`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md))
gets a workbook of its own: its settings and tables, each strategy's
results (the net monetary benefit at
[`pex_sd_run()`](https://pexeasy.ipen.page/reference/pex_sd_run.md)'s
threshold of 20,000) and the values over time. With `live = TRUE` it
also has Live SD parameters (each parameter's value for each level and
strategy, linked to the parameters and strategies sheets), Live SD
tables, a sheet per strategy that solves the model as PExEasy does (a
row for each time of the solver, with each stage of Runge-Kutta's
method, or Euler's, a column for each level of a value, the delays and
smooths as stocks of their own, and the outcomes discounted continuously
at the rate in Settings) and Live SD results. The time grid, including
the times where a step, ramp or pulse changes, is fixed when the
workbook is written. A system dynamics model takes only `file` and
`live`.

A model that uses the non-central beta distribution
([`dbeta()`](https://rdrr.io/r/stats/Beta.html),
[`pbeta()`](https://rdrr.io/r/stats/Beta.html) or
[`qbeta()`](https://rdrr.io/r/stats/Beta.html) with `ncp`), which
Excel's functions lack, gets macro functions that compute it as R does:
the workbook is an .xlsm (a `file` ending in .xlsx becomes .xlsm, with a
message) with a VBA module, PExEasy, whose code is also on the sheet
Macro code, to paste in where macros do not load.

A patient-level simulation's live workbook is an .xlsm whose macro,
PEX_RunSimulation (module PExEasySim), runs the simulation again from
the workbook's inputs with WARDEN's event queue, reactions and
discounting: Random numbers holds every number PExEasy's run drew, with
its place in its distribution, and Simulation the means, the comparison
and each patient's totals, PExEasy's until the macro runs. With the
inputs as written the macro gives PExEasy's results; when an input
changes a draw's parameters, it makes the draw from the number's place
in its distribution, as R does for draws by inversion, and the draws a
patient makes past those of PExEasy's run (a patient who lives longer)
come from the patient's own stream of random numbers, kept on Random
numbers, as R makes them (stage 9a). A draw R makes by rejection (gamma,
beta, Poisson, binomial and negative binomial draws, WARDEN's
[`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md) and
[`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md),
[`sample()`](https://rdrr.io/r/base/sample.html)) whose parameters
change is made by the macro's copies of R's algorithms from R's state
before it, kept on Random numbers, and the rest of that part of the
patient's draws goes on with R's stream; seeded draws come from the
seed's stream, as R's [`set.seed()`](https://rdrr.io/r/base/Random.html)
makes it (D396). So with any input the macro gives what PExEasy gives
with the same seed, its status line counting any draw that comes from
elsewhere; event times of a Poisson-gamma process it takes only as
PExEasy drew them, and stops when an input changes their parameters or
seed. Patients who share resources run on one clock, as the constrained
engine runs them, with resources of units (pre-emptive ones and units
that change at set times included), group sessions, shared values and
linked patients, whose group functions and signals it runs as PExEasy
does (stage 7). Simulations with resources in a model that is not
constrained, or draws the macro does not make, are refused with a
message (D384, stages 6 and 7). With `psa`, Live PSA holds each sample's
costs and QALYs as PExEasy's PSA gave them (each sample with random
numbers of its own), with the mean net benefits, the probabilities of
being the most cost-effective, the acceptability curve and the EVPI as
formulas that follow the threshold; the macro PEX_RunPSA runs the
samples again (Live PSA runs), each with the base case's random numbers
made again from their places in the distributions, an alternative whose
results differ from PExEasy's PSA by chance, and Live PSA then uses them
(its cell `psa_use`, 2; 1 for PExEasy's). With `dsa`, Live DSA lists the
runs of the one-way analysis and the macro PEX_RunDSA runs each again
with the base case's random numbers, as PExEasy's analysis does, so that
it gives PExEasy's results (D384, stage 9a).

With `twoway`, Live two-way runs
[`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)'s
grid again: two cells give the two parameters their values (each its
input, which the grid replaces), and the best strategy and each
strategy's net benefit against the comparator at each point are two-way
data tables, or in a simulation the macro PEX_RunTwoway's runs with the
base case's random numbers; a two-way PSA's samples are left to
PExEasy's numbers, which follow. With `threshold`, Live threshold holds
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)'s
curve, a data table (in a simulation, the macro's runs), with where a
straight line between two values crosses 0, and the macro
PEX_RunThreshold finds the thresholds as pex_threshold() does, refining
each change of sign as R's uniroot() does (its Brent's method, step for
step); a cohort model's workbook then has the module PExEasyThreshold
and is an .xlsm (D384, stages 9b and 9c).

With `scenarios` or `subgroups`, Live scenarios and Live subgroups run
[`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)'s
and
[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)'s
runs again: a cell (scen_run, sub_run) picks the run, each parameter,
calculation, discount rate, time horizon, within-cycle correction and
discount timing or steps that the run changes takes its value in it (the
changes are inputs on the sheet; the cycles are written to the longest
time horizon, and each run counts its own), and each strategy's costs,
QALYs and life years in every run are data tables, with the net
benefits, the best strategy and the ICERs; a subgroup's weight gives its
share of the population. In a simulation the macros PEX_RunScenarios and
PEX_RunSubgroups run them with the base case's random numbers (D384,
stages 9d and 9e).

A result of
[`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md) gets
a workbook of numbers: the overall and regional access, each area's
assigned facility and travel time, the travel times to every facility
and the patient data for a simulation. With `live = TRUE`, Live places
holds its inputs (the speed, detour and threshold, the areas, the
facilities and the road network) and Live access computes it again: the
travel times along straight lines by formulas, each area's nearest
facility, its minutes, and the people, mean and 90th percentile of the
minutes and the share within the threshold, overall and by region; with
a road network or the facilities' capacities the macro PEX_RunAccess (an
.xlsm) computes the travel times along the roads and the people sent
within the capacities as PExEasy does (D384, stage 10a).

So does a Bayesian network or influence diagram
([`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md)):
its tables, a network's probabilities from
[`pex_network_query()`](https://pexeasy.ipen.page/reference/pex_network_query.md)
and an influence diagram's strategies, policy and paths from
[`pex_network_solve()`](https://pexeasy.ipen.page/reference/pex_network_solve.md)
(at its threshold of 20,000, which the live sheets read from Settings).
With `live = TRUE`: Live probabilities (each chance node's probability
of each state given its parents, linked to the probabilities sheet,
noisy-OR and noisy-MAX nodes included), Live values, Live joint (every
combination of states and options with its probability), and for a
network Live query, where evidence is a likelihood of each state (1 for
all: not observed; 1 and 0: a state seen), or for an influence diagram
Live tree (its equivalent decision tree rolled back, the chosen option
at each decision) and Live results (each strategy and the policy). The
nodes, states, links, restrictions and the order of the decisions are
fixed when the workbook is written; a joint table of more than 4,096
combinations is refused.

With `dsa` or `psa` too, the live workbook re-runs them with Excel's
data tables: Live DSA lists each run of the one-way analysis (its
parameter, bound and value, which can be changed) and Live PSA each
sample of the PSA (its values on Live PSA samples), with a cell
(`dsa_run`, `psa_run`) that sets the model to a run and a table of each
strategy's costs and QALYs at every run; a Dirichlet group's other
members are rescaled as PExEasy rescales them. Live PSA also gives each
strategy's mean net benefit and probability of being the most
cost-effective, the acceptability curve and the EVPI from 0 to twice the
threshold, and Live EVPPI the EVPPI at the threshold of every parameter
that varies in the PSA and of each parameter group, by the two of
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)'s
methods that formulas compute: binning (single parameters) and a linear
regression (D384, stage 8; the default smooth regression gives other
numbers). With `evsi`, a result of
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) on `psa`
for a study that informs one parameter, Live EVSI gives the study's EVSI
per person at the threshold for each of its sizes by the Gaussian
approximation (Jalal and Alarid-Escudero 2018) with a linear regression
of the incremental net benefits on the parameter (its logarithm for the
survival designs), the sizes and the study's standard deviation,
follow-up and rate as inputs, and PExEasy's own EVSI beside it: an
alternative to PExEasy's methods, which follow curves that a straight
line does not, so the two differ. The workbook calculates automatically
except its data tables, which Excel recalculates when F9 is pressed;
until then they hold PExEasy's own results.

A model with a budget table also gets Live budget: the budget impact of
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md),
from the people on the budget sheet (rows added in Excel count) and the
price changes on their sheet, with each strategy's costs, QALYs and life
years per person in each year after starting it, the costs in each year
by strategy and category, the life years, QALYs and people in each
state, and each scenario of the budget table. The people already in a
state at the start are counted as PExEasy's numbers, fixed when the
workbook is written.

A model whose analysis setting `general_qalys` is set gets Live
severity:
[`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md)'s
QALY shortfall, weight (NICE's weights, which can be changed) and
weighted incremental QALYs, ICERs and net benefits. With `dcea` (from
[`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) without
subgroups), Live DCEA shares each strategy's net health benefit among
the groups, whose numbers can be changed, and gives the inequality
before and after; the aversion at which the welfare change turns sign is
PExEasy's number.

With `mdp` (from
[`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md) on this
Markov model), the workbook has the policy and its values, and the live
workbook Live MDP: each strategy's cost and QALYs in each cycle per
person starting it in each state, from the strategies' live sheets; the
backward induction of
[`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md) (Q, the
chosen strategy with its tie rule, each state's value and the margin);
and the policy and each strategy followed throughout run forward from
the starting shares, with their costs, QALYs and net benefits.

With a result of
[`pex_rl()`](https://pexeasy.ipen.page/reference/pex_rl.md), the live
workbook has Live MDP with a choice in every state and the learned
policy run forward too, and Live RL: what the macro PEX_RunRL reads (the
seed, the people simulated, the batch, the chances of choosing at
random, and each strategy's cost, QALYs and transitions per cycle) and
writes (the learned strategy in each state and cycle, the people who met
each choice and the learning curve), with the values, the regret and the
agreement as formulas. The macro learns the policy again as
[`pex_rl()`](https://pexeasy.ipen.page/reference/pex_rl.md) does, with
R's random numbers (the Mersenne-Twister seeded as
[`set.seed()`](https://rdrr.io/r/base/Random.html) seeds it), so that it
gives PExEasy's own policy and, after a change, the policy PExEasy would
learn (D384, stage 10b); the workbook is an .xlsm.

With a result of
[`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md), the
live workbook has Live MDP (the best policy if the state were seen and
each strategy followed throughout) and Live POMDP: what the macro
PEX_RunPOMDP reads (the seed, the beliefs per cycle, the people
followed, the chances of what is seen in each state under each strategy,
and each strategy's cost, QALYs and transitions per cycle) and writes
(the policy's cost, QALYs and standard error, its first choice, the
value of its plan at the start, the share of the living on each strategy
and the trace), with the values and the value of knowing the state as
formulas. The macro works the policy out as
[`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md) does,
step for step and with R's random numbers (D384, stage 10c).

Numbers are written in full; missing values are left blank, and values
that a spreadsheet has no number for (`Inf`, `NaN`) are written as text.
The file is written in base R. A table with more rows or columns than a
sheet holds (1,048,575 rows below its header, 16,384 columns) is left
out, with a warning and a note on the About sheet, and text longer than
a cell holds (32,767 characters) is cut, with a warning.

## See also

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) for
a report of the model and its analyses,
[`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
for the model file that PExEasy opens again,
[`pex_read_xlsx()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md)
to read a workbook's inputs back.

## Examples

``` r
file <- tempfile(fileext = ".xlsx")
pex_write_xlsx(pex_example("hiv"), file)
```
