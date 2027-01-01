# Changelog

## PExEasy 1.0.0

- pex_fit_distribution() fits the gamma distribution by solving its
  likelihood equation, exact to about 1e-14 rather than 1e-8, so its
  parameters move in their eighth digit (D417).
- Fixed in the testing pass (D417): simulations on a clock in years
  discount at exactly the rate given (3% had become
  0.030000000000000027), so their results move in the last digits and
  WARDEN’s articles are reproduced exactly again; draws of rbeta() in a
  simulation’s formulas take R’s own random numbers for each run’s first
  patient, as for the others (a PSA could differ by a few per cent), and
  rgamma() with scale no longer stops; pex_add_life_table() works again
  since tables have a second key; a simulation’s R script runs on its
  own where its formulas use pick_value(); the guided builder no longer
  warns that a strategy makes a move more common when it makes a
  competing move rarer; results kept in a model file are read when they
  held a function; and the app’s accordions no longer share ids, which
  could make one panel’s header open another. R CMD check on Linux,
  Windows and macOS (D417) found more, fixed: results kept in a model
  file read back exactly on every system (on macOS they could come back
  one unit in the last place off); plots download as PDF on macOS
  without XQuartz, where SVG is then not offered; the twelve arguments
  without help (pex_evsi()‘s method, n_datasets, q and n_inner among
  them) have it; and the live workbook’s recording works with R 4.7’s
  random numbers. The browser check in three engines found that the
  website’s app did not start in Safari since it works offline (D327):
  its service worker gave the page, but not the app’s frame, the headers
  of cross-origin isolation, which Safari enforces; it no longer adds
  them; in Firefox the app works, with one error of the worker about
  R.wasm in the browser’s console (D418). The code and security reviews
  (D417) found more, fixed: a formula could call any function through
  outer() or kronecker(), which now take only their two matrices; names
  written into the live workbook’s macro could add code to it; the
  report wrote some names unescaped and showed confidential parameters’
  DSA ranges; five downloads wrote text that starts like a formula as
  is; a locked file may ask for at most 2 million rounds of its key, a
  formula written out with the model’s functions may have at most 20,000
  names and formulas may nest at most 200 levels; pex_km_tail() and the
  survival report take weights and entry times; the app’s tables show
  changes made elsewhere (the diagram, a merge, a restored version), and
  a PSA started before an edit no longer counts as current; simulations
  refuse stocks with a flow on clocks not in years, count yearly
  outcomes by years on any clock, no longer wait in a batch for the dead
  and refuse start events before arrival, and a first discount rate of 0
  takes the later rates; pex_evsi() on pex_psa_subset() draws new random
  numbers for the study, its moment matching no longer depends on the
  other sizes, and a PSA with its own generator, pex_pomdp() and
  pex_rl() without a seed draw new samples each time; pex_calibrate()
  runs IMIS and MCMC with bounds; pex_structural_psa() mixes scenarios
  with different time horizons; pex_nnt() heeds whether more of an
  outcome is better; pex_rpsftm() gives an end of its interval outside
  the search as NA; pex_convergence() gives antithetic samples the error
  of their pairs; and pex_methods() writes models with severity weights.
- rpoisgamma(): its count, time observed and repetitions given as text
  stop in plain words, as its rate and theta do.
- pex_enbs() takes log-normal study costs (costs = “lognormal”): each
  uncertain cost’s median is the cost given and its spread its
  interval’s width on the log scale, the ENBS at the costs’ means and
  the probability that a study is worth its cost from draws.
- pex_average_curves() gives its formulas for curves fitted without
  groups, or with groups from a column of any name (before, only a
  column named group), and pex_km_tail() takes the average of the fitted
  curves as its tail (distribution = “average”), fitted to all the data
  or again after the join; the fit page joins an average to the
  Kaplan-Meier curve.
- pex_eq5d() has the EQ-5D-5L value sets of 45 more countries, India’s,
  Canada’s and South Korea’s among them, and the EQ-5D-3L sets of 31
  more countries by time trade-off, such as the United States’ D1 model,
  and 11 by a visual analogue scale, 95 sets in all; a value set can
  have a start other than 1, further terms (counts of dimensions at a
  level, products and pairs of levels), a multiplicative form and states
  with fixed values, as some papers give them. pex_eq5d_value_sets()
  lists every built-in set with its country, version, the value of its
  worst state and its paper’s DOI, or the book or report that gives it;
  the app’s EQ-5D tool offers them all.
- Simulations discount at rates that change after some years
  (discount_after, discount_costs_after and discount_effects_after), as
  cohort models do: France’s 2.5% falling to 1.5% after 30 years or the
  Green Book’s steps, each value discounted exactly at its time, and
  pex_apply_preset() gives simulations the later rates too; in the live
  workbook’s macro as well, a scenario’s rate holding throughout.
- pex_rl() learns a simulation’s decisions (survey F08): a reaction’s
  formula leaves a choice to decide(state, options, default), which runs
  take as the default, and reinforcement learning finds each strategy’s
  best option in each state by simulating patients, the policy then
  checked with new patients and the same random numbers against each
  option taken always; the app’s sensitivity page learns them for a
  simulation, and the policy comes as tables for lookup().
- pex_network(): a row of probabilities or values can name several
  states of a parent, such as Severity = mild\|moderate, and for a
  parent whose states are numbers a range, such as Age \>= 65 or Age =
  40..64 (survey A18), so that each probability is written once; of the
  rows that hold, those naming the most parents win, then the row with
  the fewest of their states, and the live workbook follows.
- Linked subtrees: a tree whose template holds a node linked and opened
  earlier in the same pass is no longer refused by the checks (survey
  L13).
- pex_diagram_svg() draws a decision tree’s linked subtrees open level
  by level (open), each link left closed drawn with an arrow, and a
  Markov model with a tree in front as one picture, the tree’s end nodes
  leading into its states (front; survey L13): pex_tree_front() keeps
  the tree as joined, and the app’s Transitions page puts a saved tree
  in front of the model and draws it.
- pex_travel_table() turns travel times between places into a table with
  two keys, and simulations’ items and reactions read the model’s tables
  with lookup() and lookup_linear() (survey C38): patients move between
  places during a run, such as a transfer to a hospital by road; the
  page Access to care puts the facilities’ travel times into the model,
  and the live workbook’s macro reads the tables from the workbook.
- Simulations take resources of kind stock (survey C41): a level the
  patients share, such as a tank, a waiting list or a budget, fed by an
  inflow and drained by an outflow in proportion to it, exactly;
  stock_level() reads it in any formula, and in reactions stock_add()
  changes it, stock_flow() gives it another flow and time_to_stock() the
  years until it reaches a level, for an event; on one clock, also in
  the live workbook’s macro.
- Simulations take resources of batches that start when full (survey
  C31): the resource’s formula gives the patients in each batch, and a
  reaction’s action join adds a patient; when the batch is full, each of
  its patients has the event the join names at once, in the order they
  joined, and each goes on by itself from there; on one clock, also in
  the live workbook’s macro.
- pex_write_xlsx(live = TRUE): the live PSA gives each strategy’s 95%
  intervals of its costs, QALYs and net benefit by Excel’s PERCENTILE(),
  under the EVPI at the threshold (survey K14).
- pex_run_psa() takes draws (survey H37): in R, a function of the drawn
  samples that returns them, changed as it likes, before any sample
  runs, for values from distributions PExEasy does not have or from
  other code; model files never hold it.
- pex_profile() reports memory too (survey L52): the most of R’s memory
  the base case and the PSA used above what was in use before them, and
  the size of their results.
- pex_merge() merges two edited copies of a model against their common
  original (survey M29): each part row by row, a change made in one copy
  taken, the same change in both once, rows added in either added;
  different changes to one value, and a row removed in one copy but
  changed in the other, are listed as conflicts with the current copy’s
  kept; Save and export has the card Merge two edited copies, and Undo
  takes a merge back.
- pex_simulation_step() takes breakpoints (survey M14): at stops a run
  after the next event of the names it gives, and when after the next
  event at which a model formula of that patient’s values is true, such
  as cost \> 5000 & time \< 2, or both; the run’s results stay those of
  pex_run(); the card Run step by step has the event, the formula and
  Run to the breakpoint.
- pex_update_from_xlsx() updates parameters from the cells of the user’s
  own workbook (survey D19): the model’s new cell_links rows link a
  parameter’s value, standard error, minimum, maximum or DSA range to a
  cell such as Inputs!C5 or a name the workbook defines, read again
  whenever the workbook changes, with the value a formula last computed;
  the app’s Parameters page has the links’ grid and takes the workbook
  to update from, all in base R.
- pex_dossier() writes an interactive value dossier for payers (item
  256): one web page without scripts, which says at its top why (it
  opens in any browser, offline, even where scripts are blocked, and can
  be sent by email as it is), with the modeller’s text on the disease
  and its burden, the technology, the clinical evidence and the
  references around the parts the model fills (the economic model, its
  results, the analyses of uncertainty and the budget impact), and
  buttons, made of HTML alone, that switch the results between values of
  up to three inputs; the model keeps the dossier’s parts (pex_model()’s
  new dossier rows, the app’s page 8), and Save and export downloads it.
- pex_eq5d_map() maps EQ-5D-3L answers to the UK EQ-5D-5L value set of
  Rowen et al. (2026) by the NICE Decision Support Unit’s mapping
  (Hernández Alava, Pudney and Wailoo 2023; its April 2026 release), as
  NICE’s interim methods statement of 27 August 2026 asks where only
  EQ-5D-3L data exist, and EQ-5D-5L answers to the UK EQ-5D-3L value set
  for topics started before; each person’s answers by age band and sex,
  or a mean value as the DSU’s commands map it (Epanechnikov weights
  within a bandwidth), from the DSU’s own tables of April 2026, whose UK
  columns PExEasy ships unchanged (other countries’ from the DSU’s table
  given); the app’s EQ-5D tool maps too (L39).
- The builder’s simulations take moves given by fitted curves (step 4,
  in a section that opens on a click): a move’s curve of any
  distribution the Fit page fits (exponential, Weibull, Weibull PH,
  Gompertz, log-logistic, lognormal, gamma, generalised gamma,
  generalised F, poly-Weibull, or a spline on the hazard, odds or normal
  scale) with its parameters in years since the person arrived in the
  state and a share cured for a cure model, and the coefficients of the
  age when the curve starts and of each characteristic on its location
  parameter, as flexsurv reports them, so that each person’s curve is
  their own and not the curve at the average person; each strategy’s
  hazard ratio applies with its years and fading, and a characteristic
  gained changes the curve from then on, each person keeping their luck;
  Fill from the Fit page fills a move’s boxes from the curve chosen
  there, converted to years (L42, D399).
- Simulations’ formulas take qcurve() and hcurve(): the time to an event
  of a fitted curve (exponential, Weibull, Weibull in its proportional
  hazards form, Gompertz, log-logistic, lognormal, gamma, generalised
  gamma, generalised F, poly-Weibull, or a spline on the hazard, odds or
  normal scale, with a cure fraction of a mixture or non-mixture cure
  model), each person’s own where its parameters hold their covariates,
  with a hazard ratio that lasts some years and then fades away,
  exactly, and the cumulative hazard between two times, by which a time
  is drawn again when a ratio or a covariate changes, each person
  keeping their luck; the live Excel model’s macro computes both as R
  does (L42).
- The builder’s simulations take a place that people wait for (step 4):
  a state whose people each need one of a number of places, such as
  beds; with none free, people wait in turn where they are, their other
  moves, deaths and events still due, and the model counts the years
  waited, its patients sharing the places on one clock with each event’s
  own random numbers (L47, D398).
- Simulations can give each event random numbers of its own: with
  `pex_settings(event_streams = TRUE)` (in the app, Each event has its
  own random numbers), each patient’s reactions to an event draw from
  that event’s stream, the same in every strategy, so that a wait for a
  resource or a strategy that reorders a patient’s events changes no
  other event’s numbers; a constrained model that draws in reactions no
  longer needs its draws moved to patient items to keep common random
  numbers (D397).
- The checks no longer call the general population’s tables of the
  settings, or a parameter used only in the age at the start, unused
  (D393).
- Markov and partitioned survival models take a general population’s
  table by sex (a second key) for the risk of death and for utilities
  that fall with age, with the cohort’s shares at the start in the new
  setting `population_shares` (numbers or formulas of the parameters),
  which then follow those still alive; the live workbook mixes them too
  (D393).
- Simulations with resources must be constrained: a model whose patients
  do not share its resources (Patients share the resources off) is
  refused in plain words, where it ran with a warning and its queues
  never formed (D392).
- Simulation formulas take `hpiecewise()`, the cumulative hazard between
  two times of the rates that `qpiecewise()` takes, and
  `qpiecewise(hazard =)`, the time that uses up a cumulative hazard, to
  draw a time again when a hazard ratio changes (D390).
- Live workbooks of the builder’s simulations that use a life table can
  now be written: the macro computes `qpiecewise()`, and the new
  `hpiecewise()`, as R does (D390).
- The step-by-step builder’s simulations take characteristics that
  people gain during the simulation: of 100 people without one, how many
  gain it in a year, or an event at which they gain it; from then its
  ratios hold for them, and the times of the moves, deaths and events
  they wait for are drawn again from the new risks, each person keeping
  their luck (L47, D390).
- Simulations whose patients arrive over time: `next_event_time()` now
  gives the time of the patient’s next event since the patient arrived,
  as `time` and
  [`get_event()`](https://pexeasy.ipen.page/reference/get_event.md) do,
  in PExEasy and in the live workbook; it gave the time on the
  analysis’s clock, so `next_event_time() - time` was too large by the
  arrival time (D389).
- The builders’ step 8 writes average costs as the results do, with the
  currency before the amount (₹163,787 or EUR 163,787) where it came
  after.
- The acceptability curves reach past the model’s threshold: a threshold
  set in the app or by a builder above the curves’ highest threshold
  raises it to a round number at least twice the threshold, where it
  stayed at 100,000 and hid a threshold of 200,000; a model opened keeps
  its own.
- The fit page’s card for treatment switching offers the two-stage
  method and IPCW besides RPSFTM, and bootstraps the hazard ratio of the
  adjusted data; using an IPCW adjustment fits the curves to the
  weighted periods (L44).
- The app’s PSA page shows its summary table again: the one-page summary
  plot used the table’s name and was drawn in its place, often as the
  error figure margins too large; the Prices card on the PSA page and
  the Present page each show their own text and plot again, and the
  microsimulation’s Run button on the results page no longer also starts
  Fit the moves on the fit page (they shared a name).
- The About card, the About article and the README now say that PExEasy
  was made by Claude under the ideas of the Lab of Pharmacoeconomics
  (Dr. Pradeep Dwivedi), Department of Pharmacology, All India Institute
  of Medical Sciences, Jodhpur, as IPEN.Page does (D383).
- PExEasy now writes UK English, with -ise (organise, analyse,
  modelling, colour, licence), in the app, its help and messages, the
  reports, the methods text and the website; the names of functions,
  arguments and columns are unchanged (D382).
- Simulations can change inputs at set times while they run, as an
  option: the part Changes at set times (under Items in the app,
  `timed_changes` in R) sets a parameter or an item to a formula’s value
  from a time on, for every patient still in the simulation; a change at
  time 0 is the same as editing the input, and a model without changes
  runs as before (item 258).
- The app has a menu More models with the pages Networks and influence
  diagrams, System dynamics and Access to care, each model written as
  tables or filled in from an example (items 144, 145).
- The app’s Save page can lock the saved model file with a password, and
  opening a locked file asks for it: the browser locks and opens the
  file and never sends the password to R, and keeps no copy of a model
  opened from a locked file (item 251).
- The parameters’ units take `"probability"`, `"ratio"`, `"utility"`,
  `"count"` and `"cost"` beside times and rates, and the checks warn of
  formulas whose units do not agree (item 250).
- Simulations have pre-emptive resources, ticked in the resources’
  column `preempt`: a patient who asks for a unit when none is free
  takes one from the patient using it with the lowest priority, who
  waits at the front of its priority and then goes on for the time it
  still needed (item 246).
- A simulation’s queue priorities now serve lower numbers first, as the
  help always said: the engine’s compiled queue serves larger numbers
  first, and PExEasy passed priorities to it unchanged, so a model with
  priorities served them in the reverse order (item 246).
- The app’s kept versions keep the name of who kept each, shown with how
  many rows changed from the version before, and the name is remembered
  by the browser (item 245).
- The app’s Present page can be designed for the model, in its new part
  Present page (Build \> 8. Check): words, sliders of chosen parameters
  with their own labels and ranges, buttons that run a PSA or switch a
  scenario on and off, and questions for stakeholders whose answers are
  saved to a file; Save and export gives a link that opens the Present
  page alone, without the build pages (items 218, 238, 239).
- The app’s results of a simulation animate its patients in each health
  state over time, and the event diagram shows what each event sets,
  with each rule in its hover text (items 240, 243).
- Simulations run on a clock in months, weeks or days,
  `pex_settings(time_unit =)`, with parameters of a unit converted to it
  and the results in years, and every model takes a start date,
  `start_date`, which gives results by year their dates (item 221).
- Simulations have resources of group sessions, kind `"sessions"`:
  sessions at set times with a number of places, and `book_session()`
  books a patient the first session with a place free and gives its
  time, so that patients are seen in groups (item 222).
- The parameters page has a panel for a table of data, from a CSV file
  or pasted: each column’s summary, the correlations, a test of one or
  two columns, and a regression whose coefficients become parameters and
  whose prediction becomes a calculation (items 214, 228).
- Decision trees have logic nodes, kind `"logic"`, whose branches carry
  conditions, the first that holds taken and `C` for otherwise (item
  219).
- Markov models whose transitions are yearly rates take the within-cycle
  correction `"exact"`: each person’s time in each state during a cycle
  integrated exactly from the rates, so the results are those of
  continuous time at any cycle length (item 207).
- Simulation formulas take
  [`solve()`](https://rdrr.io/r/base/solve.html),
  [`det()`](https://rdrr.io/r/base/det.html),
  [`chol()`](https://rdrr.io/r/base/chol.html),
  [`crossprod()`](https://rdrr.io/r/base/crossprod.html),
  [`tcrossprod()`](https://rdrr.io/r/base/crossprod.html),
  [`outer()`](https://rdrr.io/r/base/outer.html),
  [`rowSums()`](https://rdrr.io/r/base/colSums.html),
  [`colSums()`](https://rdrr.io/r/base/colSums.html),
  [`kronecker()`](https://rdrr.io/r/base/kronecker.html) and
  `mat_pow()`, a matrix to a whole power (item 208).
- Parameters can have shifted gamma and lognormal distributions,
  `"shiftedgamma"` and `"shiftedlognormal"`, which start at `min` (item
  230); correlations can be Clayton, Gumbel or Frank copulas, the value
  Kendall’s tau, and the model’s setting `psa_copula = "t"` gives the
  correlations of normal scores Student’s t copula with `psa_copula_df`
  degrees of freedom (item 227); and the setting `psa_rng` chooses R’s
  random number generator for the cohort PSA (item 232).
- A guide for developers describes how the code is laid out, built,
  tested and extended (item 206).
- The app’s results page shows the cohort moving between the states
  cycle by cycle on the state diagram, with play, Previous and Next, and
  steps through a simulated patient’s events one at a time (items 196,
  200).
- The app’s tables tint formulas, uncertain inputs (parameters with a
  distribution) and results, with a key on the parameters page (item
  199).
- Every plot of the app zooms into a box dragged over it, and a
  double-click shows all of it again (item 204).
- The app’s Status panel can run the model only when Run is pressed, for
  large models, and has a watch window that keeps chosen parameters’
  values and each strategy’s cost and QALYs in view while editing (items
  197, 198).
- Simulations’ reactions can call `leave_queue(resource)`, which takes a
  waiting patient out of a resource’s queue, as a patient who stops
  waiting does, and returns whether the patient was waiting; the base
  case counts those who left (`left_queue` in the use of resources, item
  189).
- Lookup tables can have a second key in an optional column `by`, such
  as sex coded 0 and 1: `lookup(table, x, by)` and
  `lookup_linear(table, x, by)` read the table of that key’s value, and
  the app’s tables grid has the column (item 195).
- Decision trees have summation nodes, all of whose branches happen,
  each probability a multiplier (blank for 1), and label nodes, with one
  branch that everyone takes, chosen in the new Kind column of the
  tree’s nodes (item 185).
- The PSA draws antithetic pairs with `sampling = "antithetic"`: each
  uniform number followed by its mirror, for more precise means from the
  same number of samples (item 177); the app’s PSA card offers it.
- Formulas take fractional polynomial survival curves,
  [`tp_fp()`](https://pexeasy.ipen.page/reference/pex_survival.md) and
  [`surv_fp()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  from the coefficients and powers of a fractional polynomial network
  meta-analysis, their hazard summed by steps as those analyses derive
  survival (item 159), and
  [`apply_or_surv()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  an odds ratio applied to the odds of the event on a reference curve
  (item 165).
- Templates of one’s own kept in the browser: *Keep as a template* on
  the Changes card, offered under *Your templates* when a new model is
  started (item 130).
- A presenter view for meetings (the app’s new *Present* page): chosen
  inputs as sliders, with the results and the cost-effectiveness plot
  computed again as they move; the model keeps its values until *Keep
  these values* (item 129).
- Simulations with resources of units can give each patient a priority
  in the queue (`seize(beds, priority)`, lower numbers first), count the
  resources’ statistics after a warm-up (`pex_settings(warmup)`) and
  cost the resources per use, per unit in use per year and per unit per
  year (the resources table’s new columns), shown with the base case’s
  use of the resources (item 136).
- Linked subtrees in decision trees: a node that takes another node’s
  branches (the nodes table’s new column `link`, *Takes the branches of*
  in the app) gets a copy of them that stays in step with the original,
  and a value given for a copied node replaces the original’s there
  (item 106).
- A decimal comma for the app’s tables
  (`pex_analysis_settings(decimal_mark = ",")`), and
  `pex_read_csv(dec = ",")` for files with decimal commas separated by
  semicolons (item 135).
- The app keeps the current PSA, DSA, scenarios and simulation in the
  saved file and shows them again when it is opened, without running
  them again; they are written as data only and shown only for the same
  model (item 140).
- Cycles of different lengths in one Markov or partitioned survival
  model (`pex_settings(cycle_after, cycle_length_after)`), such as
  monthly cycles in the first year and yearly cycles after: formulas see
  each cycle’s own `cycle_length` and `time`, values count for each
  cycle’s length, and the checks point out probabilities and costs per
  cycle that do not change with the length (item 137).
- Models have a section `constraints`, pairs of parameters whose order
  every PSA sample keeps (`lower` at most `upper`), such as a worse
  state’s utility and a better one’s: a sample that breaks one is drawn
  again, so the samples come from the joint distribution restricted to
  the orders, and the PSA’s checks count the draws made again; a grid in
  the app (item 123).
- Strategies have a column `excluded`: a strategy kept in the model but
  left out of every analysis, its rows dropped from the runs, DSA, PSA,
  scenarios, one-, two- and multi-way analyses and subgroups, and in the
  app from the base case too; the comparator cannot be left out (item
  126).
- In a simulation, a resource of units can change its units at set times
  (*Units over time*, the column `schedule` of `resources`, such as
  `2: 700; 5: 600`): new units go to the patients in the queue, the
  first in line first, and units in use are lost only as they are
  released, so no patient loses a unit it holds. A schedule needs the
  patients to share the resources (constrained). Models without a
  schedule give the same results as before (item 117).
- In the app, the versions kept on the *Changes* card stay in the
  browser for later visits to the website: *Forget it* removes one, and
  the *Save the model* card’s button, now *Forget what this browser
  keeps*, removes them with the copy of the model and keeps nothing more
  for the visit (item 115).
- Formulas can use [`gamma()`](https://rdrr.io/r/base/Special.html),
  [`lgamma()`](https://rdrr.io/r/base/Special.html),
  [`digamma()`](https://rdrr.io/r/base/Special.html),
  [`beta()`](https://rdrr.io/r/base/Special.html),
  [`lbeta()`](https://rdrr.io/r/base/Special.html),
  [`choose()`](https://rdrr.io/r/base/Special.html),
  [`factorial()`](https://rdrr.io/r/base/Special.html),
  [`lfactorial()`](https://rdrr.io/r/base/Special.html) and the
  trigonometric and hyperbolic functions, as in R; their names stay free
  for parameters, so a model can still have a parameter called `beta` or
  `gamma` (item 116).
- The website opens on a page that shows PExEasy as a tool: the app’s
  results, how it works, the four kinds of model with links that open an
  example in the app, and what was checked. New pages list every feature
  (*Features*), show the 32 examples with a link that opens each in the
  app (*Examples*), and gather installation and use in R (*For R
  users*); a link to the app ending in `#example=` and an example’s name
  opens that example (item 110).
- A new article, *Run times*, gives how long every example’s base case,
  one-way analysis and PSA take in R, from `tools/pex_timings.R` (item
  103).
- Formulas take the density, distribution and quantile functions of the
  normal, lognormal, gamma, beta, Weibull, exponential, logistic,
  uniform, binomial and Poisson distributions, as in R
  ([`dnorm()`](https://rdrr.io/r/stats/Normal.html),
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html),
  [`qgamma()`](https://rdrr.io/r/stats/GammaDist.html) and so on, with
  their parameters), and `lookup_linear(table, x)`, which reads a lookup
  table between its keys by straight lines (items 94 and 95).
- On the website, a simulation’s PSA runs in several browser workers at
  once, one fewer than the computer’s cores and at most four, each with
  some of the samples, which keep their own random numbers, so the
  results are those of a run in one. A PSA that would take less than
  about 15 seconds, or a device with little memory, uses one, as does
  the rest of a visit after the workers fail (D331).
- PExEasy is a new, standalone package for health economic models
  without code: it builds, checks and analyses the decision models that
  health technology assessment needs, in the browser, free, with every
  result reproducible in R (D174). Its patient-level simulations run on
  PExEasy’s simulation engine, adapted from WARDEN 2.0.6 by Javier
  Sanchez Alvarez and contributors, whose code it includes (the discrete
  event simulation engine, helpers and datasets; WARDEN’s articles are
  on WARDEN’s website), credited as a contributor and copyright holder
  (D159), adapted as the bullets of its functions below say (its
  compiled code is also registered under PExEasy’s name);
  `system.file("COPYRIGHTS", package = "PExEasy")` lists the files and
  `citation("PExEasy")` cites both packages. Scripts exported by PExEasy
  load PExEasy, and WARDEN’s history of changes is in
  `inst/NEWS-WARDEN.md`.
- PExEasy is a new point-and-click browser app and R interface for
  building, checking and running Markov cohort (discrete-time,
  discrete-state) and partitioned survival cost-effectiveness models,
  with deterministic, one-way and probabilistic sensitivity analyses.
  `shiny` (\>= 1.11.0), `bslib` and `jsonlite` are new suggested
  packages, needed only by the app and for saving models; `graphics` and
  `grDevices` (part of base R) are now imported.
- PExEasy also runs in the web browser with nothing to install.
  `tools/build_pexeasy_web.R` builds it as a static web app with
  Shinylive and webR, and the pkgdown workflow publishes it at `app/` on
  the package website, linked from the menu. Its *Share as a link* card
  creates links that open a model in it. Its patient-level simulations
  run in the browser too: the site’s workflows build PExEasy’s
  simulation engine for the app’s version of webR and put it, with the
  packages it needs, in the app’s folder `wasm`
  (`tools/build_pexeasy_engine.R`), and the first *Run simulation* of a
  visit downloads it, about the size the app shows, from the site itself
  (D181). The browser runs simulations slower than R on a computer: a
  simulation of more than 500 patients first runs 100 of them, timed,
  and one estimated to take more than two minutes asks whether to run it
  in the browser or gives the files to run it in R on the user’s
  computer, which the dialogue of a long analysis also offers (D182).
- PExEasy installs from R-universe with one line of R, which the README
  and the web version’s dialogue for running a simulation give, with the
  packages its app needs from CRAN: a ready-made copy, which needs no
  compilers, for recent versions of R. Where R-universe has no
  ready-made copy (an older version of R, or Linux), R builds PExEasy,
  as installing it from GitHub with `remotes::install_github()` always
  does (D153).
- PExEasy no longer needs the flexsurv package: the Gompertz,
  log-logistic, Weibull (proportional hazards) and generalised gamma
  distributions that the simulation engine and simulation formulas use
  (`qgompertz()`, `rllogis()`, `qweibullPH()`, `rgengamma()` and the
  rest) are PExEasy’s own copies of flexsurv’s, with its
  parametrisations and the same draws for a seed, so installing PExEasy
  brings 22 other packages instead of 63 (flexsurv moves to Suggests, to
  read its fitted curves); two of flexsurv’s slips are corrected,
  `qllogis()` with `log.p = TRUE` and `rgengamma()` with `Q` of 0 for
  some draws only (D180).
- The new article *About PExEasy* on the package’s website gives the
  information a public release needs: how finished PExEasy is and its
  known limitations, how data is handled in the web version (nothing a
  visitor opens is sent anywhere; GitHub, which hosts the site, records
  visits’ IP addresses) and in R, what the results may be used for (they
  come with no warranty and should be checked by someone who knows the
  methods), where to report a problem (GitHub’s Issues, never with
  patient data or confidential models, or <support@ipen.page> for
  anything private), who made PExEasy (Claude, under the ideas of the
  Lab of Pharmacoeconomics, Department of Pharmacology, All India
  Institute of Medical Sciences, Jodhpur), the license, what PExEasy is
  built with, and how to run the app on a shared server, with a limit on
  the time and memory of each R process. The README gives each part in
  short, and the repository’s forms for problems and ideas ask that no
  patient data or confidential model be posted.
- The new article *PExEasy: checks against published models and other R
  packages* compares PExEasy, number by number, with the published HIV,
  hip replacement and Sick-Sicker analyses, with WARDEN’s discrete event
  simulation engine (as a cohort and as microsimulations, one of them
  with a risk that depends on the time spent in a state) and with heemod
  (including its `state_time`, survival curves, partitioned survival
  models and open cohorts for the budget impact), hesim (including a PSA
  with correlated parameters and partitioned survival models), flexsurv
  (survival curves read from its fits and fitted by PExEasy), mgcv (the
  EVPPI regression), dampack, BCEA and rdecision (decision trees, with
  their one-way and threshold analyses, and Markov models with their
  PSAs: Sonnenberg and Beck’s prosthetic heart valve, the HIV model and
  Dong and Buxton’s knee replacement), and explains the conventions that
  make tools disagree. `tools/pex_crossvalidate.R` reruns every
  comparison.
- In the PExEasy app, “Add a copy” on the Strategies page copies any
  strategy, with all its transitions and values, under a new name, to
  model a new treatment that resembles an existing one.
- In the PExEasy app, the new step 6a *Fit survival curves* fits
  survival curves without code, to patient data read from a CSV or
  tab-separated file or to patient data rebuilt from a published
  Kaplan-Meier curve whose points and numbers at risk are pasted in. It
  lists the curves by AIC with a plot of the curves or of their hazards
  to the end of the time horizon, or of the groups’ log cumulative
  hazards, and adds the chosen curve’s parameters and correlations to
  the model, with or without its formula as the curve of a state or as a
  transition. It names the line of the file or of the pasted text that
  it cannot read, and it refuses numbers written with a decimal comma.
- In the PExEasy app, step 6a *Fit survival curves* also fits mixture
  and non-mixture cure models, in both views (D111): with *Cure
  fraction* set to one of them, it fits each distribution as a cure
  model, whose curve levels off at its cure fraction, and the table
  under *Add to the model* gives each group’s cure fraction with its 95%
  interval.
- In the PExEasy app, step 6a *Fit survival curves* also fits
  Royston-Parmar spline curves, in both views (D112): under *Spline
  curves*, the hazard, odds and normal scales, and under *Internal
  knots*, 1 to 5 knots (1 and 2 at first). Each scale ticked is fitted
  with each number of knots ticked, beside the distributions ticked;
  with a cure model, which splines do not have, the choices are hidden.
- In the PExEasy app, step 6a *Fit survival curves* has a new card *A
  curve from its parameters*, in both views (D121): it makes the curve
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  makes from parameters a publication gives, with the distribution’s
  survival function written beside its boxes, a mixture or non-mixture
  cure fraction with its link, a spline’s knots and coefficients, and an
  optional covariance matrix pasted in, or standard errors typed as
  names and numbers. Its note gives the curve’s median and its survival
  at the end of the time horizon, to check against the publication, and
  its plot runs to the end of the time horizon. The curve is then the
  first choice under *Add to the model*, beside the fitted curves.
- In the PExEasy app, step 6a *Fit survival curves* also gives another
  strategy the curve with a hazard ratio, in both views (D215): under
  *Add to the model*, a strategy, a hazard ratio and optionally its 95%
  interval make that strategy’s curve the same curve with proportional
  hazards, its survival raised to the power of the hazard ratio in a
  partitioned survival model or its transition probability through
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  in a Markov model, and add the hazard ratio as a parameter, lognormal
  from its interval (which is also its range in the one-way analysis) or
  fixed without one.
- In the PExEasy app, the pages with a table for each strategy
  (transitions and starting shares, survival curves, values in each
  state, one-off values on entering a state and at the start, and a
  tree’s probabilities and values) have a box *Make my edits in every
  strategy* under the strategy’s select, in both views: each cell
  changed in the strategy shown is then set the same in every other
  strategy, or cleared in all, so a number that the strategies share is
  typed once; the other cells keep each strategy’s own formulas, and one
  undo takes the edit back (D217).
- In the PExEasy app, step 6a *Fit survival curves* reads a published
  Kaplan-Meier curve off its figure, in both views (D128): under *A
  published Kaplan-Meier curve*, the figure’s image is chosen, dropped
  on the page or pasted as a screenshot, and stays in the browser. Four
  clicks set the axes, on the time axis at two times and on the survival
  axis at two survivals typed in boxes, and a slanted scan reads right;
  the time and survival at the pointer show under the figure, to check
  them. Clicks at both ends of each drop of the curve, which can be
  removed and undone, then go into the box of points in order, rounded
  to what a pixel of the figure can tell, with points just outside the
  axes moved onto them and *Percentages* ticked when the survival axis
  goes to 100; a point far outside the axes is refused and shown in red.
  The figure can be zoomed from 25% to 800%.
- In the PExEasy app, step 6a *Fit survival curves* traces a published
  Kaplan-Meier curve off its figure with one click, in both views
  (D128): once the axes are set, *Trace a curve* shows the part of the
  figure it looks at as a dashed box, and a click on a curve there
  follows it by its colour, both ways, across marks of censoring and
  where other curves cross it, and adds both ends of each drop as one
  change that *Undo* takes back; a last drop to the time axis, where it
  lies at survival 0, ends at survival 0. Its note gives the times
  traced and the drops and points added, and, where the curve is lost,
  where to click on. Tracing needs an upright figure, within half a
  degree. Curves drawn in dashes, or in the colour of another curve, are
  best read by clicking their points, and a curve beside one of a close
  colour, such as black beside grey, is worth checking where they meet.
- In the PExEasy app, step 6a *Fit survival curves* takes the first line
  of pasted points as a header only when none of its values begins like
  a number (a digit, or a sign or a decimal point before one), in every
  version of R: a first point mistyped in both columns, such as
  `1e 0.9o`, is refused with its line’s number, where R 4.4.1 and later,
  which read `1e` as missing, had it dropped as a header. A header whose
  first name begins with a digit is refused the same way, to be deleted.
- In the PExEasy app, a model file now brings back the whole session, so
  a model can be built and analysed over several visits: *Save*, at the
  top of every page, saves the model with the choices made on the
  analysis pages (the PSA’s number of samples, seed, highest threshold
  and scenario, the parameters, strategy and ranges of the threshold and
  two-way analyses, the population of the value of information, the cost
  categories of the budget impact and the number of runs and numbers of
  patients of a simulation’s repeated runs), and opening the file shows
  them again. While the model has changes that are not saved, the button
  is marked, opening another model asks first and the browser asks
  before the page is closed.
- In the PExEasy app, a model opened just after the app starts, or while
  the app is busy (as the web version often is), is no longer marked as
  changed, with steps of *Undo* through broken versions of it, and the
  app’s own choices on the analysis pages are no longer saved with it as
  the user’s: the app no longer takes the browser’s late reports of the
  values it put on the page for edits. Nor is a model with a line break
  in its name or description marked as changed when opened, and the box
  of the patients’ weight now follows *Undo* and *Redo* made in quick
  succession (D118).
- In the PExEasy app, a guided view and an expert view show the same
  pages: the expert view shows every option, and the guided view adds
  notes on what to enter at each step and how to read each result, and
  hides a few advanced options (correlations between parameters, the
  expected loss and value of information analyses, the R script and, in
  patient-level simulations, values that accrue over time counted
  backward). Both views build the same models and give the same results:
  a model that uses a hidden option keeps it, and the Status panel says
  so. The first visit asks for a view, which the browser remembers, and
  *Guided* and *Expert* at the top of the page switch between them at
  any time.
- In the PExEasy app, the Help page has a card *About PExEasy*, in both
  views: the version and the kinds of model, who made PExEasy, how that
  version handles data, that the results come with no warranty, where to
  report a problem (GitHub’s Issues, or <support@ipen.page> for anything
  private), and the licence notice with a link to the licence. The web
  version’s welcome adds that models stay on the computer.
- In the PExEasy app, *Build a model step by step*, in the *Start from*
  card of *1. Start*, builds a Markov model from questions in plain
  words, for researchers new to these models, in both views (D124):
  eight steps ask for the strategies, the health states (from a common
  shape), the age at the start and death from other causes, the time
  horizon and the cycle, the moves between states as numbers of 100
  people a year, the hazard ratio of each strategy on each move, the
  yearly costs, the quality of life in each state and the threshold.
  *Next* refuses answers that cannot make a model, and the last step
  runs the model and says what it implies for each strategy (the years
  lived, when half of the people have died, the share alive at the end,
  the years in each state and the average cost) above prompts on unusual
  answers. *Create* opens the model, whose parameters hold the questions
  and answers and whose formulas convert them to the cycle. The model’s
  description names the age at the start, which is a parameter only with
  death from other causes, the one formula that uses it.
- In the PExEasy app, *Build a model step by step* also builds a
  patient-level simulation from the same questions, in both views
  (D162): step 3 asks how the model follows the people (as one group, in
  cycles, or one person at a time) and, for a simulation, the number of
  people to simulate (1,000 by default) and the standard deviation of
  the ages at the start, if they differ (each person then draws an age
  between 0 and 100). The simulation turns each yearly number of step 4
  into the rate of its move, so that without death from other causes the
  same number of 100 people move within a year, and draws each person’s
  moves at random times, the same in every strategy until their paths
  part; a hazard ratio multiplies the rate of its move, and death from
  other causes doubles every 8 years of each person’s own age. The moves
  out of a state must then add up to less than 100 of 100, and death
  from other causes too. On the desktop, the last step runs the
  simulation with up to 10,000 people and says, for each strategy, the
  years lived, the shares who die of the disease or of other causes and
  who are alive at the end, and the average cost, with a prompt to
  simulate more people when the difference in QALYs could be chance; the
  website does the same with up to 1,000 people once its simulation
  engine is installed, and until then says how long a stay in each state
  lasts on average, with a button that installs the engine and runs the
  simulation (D181). *Create* opens the simulation, whose parameters
  hold the questions and answers, whose calculations turn them into
  rates and whose reactions say what each move changes; *Run simulation*
  runs it, or on a copy of the website without the simulation engine
  gives the files to run it in R. The simulation keeps each person’s
  health state, by its name, in an item `state`, so that its results by
  health state and its patients in each health state are shown (D176,
  D232).
- In the PExEasy app, *Build a model step by step* also asks for one-off
  costs and drops in quality of life, for both kinds of model (D163):
  step 6 asks what each strategy costs once at the start, such as an
  operation, and what arriving in each state that people reach costs in
  every strategy, such as the acute care of a stroke or the care at the
  end of life; step 7 asks for drops in quality of life that last some
  weeks, with each strategy at the start and on arriving in each living
  state. A drop counts in full when it starts, as its size times its
  weeks (a drop of 0.2 for 13 weeks loses 0.05 QALYs); it is from 0 to 1
  and lasts at most 52 weeks. A Markov model holds the answers as
  one-off values at the start and when people enter a state, with the
  costs in a cost category *one_off*; a simulation counts them once, at
  the start or at each move, discounted to that time.
- In the PExEasy app, *Build a model step by step* also asks for events
  that happen again and again while people stay in a state, such as an
  exacerbation, a fall or a stay in hospital, for both kinds of model
  (D164): step 2 takes a list of events, step 4 how many times a year
  each happens to a person in each living state, step 5 each strategy’s
  rate ratio for each event, step 6 the cost of each event and step 7 a
  drop in quality of life for some weeks at each event. An event does
  not change the state: the deaths it causes go in step 4’s moves to
  death. A Markov model counts each state’s events by their yearly
  rates, with their costs in a cost category *events* and their losses
  of QALYs taken from the state’s quality of life; a simulation draws
  each person’s events at random times at their rates in the state the
  person is in, counts them in outcomes `n_<event>` and counts their
  costs in *events* and their drops when they happen. A simulation takes
  at most 52 events a year; step 8 tells the events per person,
  simulates fewer people when events are frequent and shows a progress
  bar while it runs the model.
- In the PExEasy app, *Build a model step by step* also asks, in step 4,
  for the moves that differ in the first year after people arrive in a
  state, such as a high risk of death soon after a stroke or an
  operation, for both kinds of model (D165): a section that opens on a
  click holds a table like the table of moves, of how many of 100 people
  who have just arrived in a state (or start there) are in another state
  a year later. A blank box is the same as in the table of moves, which
  then holds for the years after the first, and 0 means that nobody
  makes the move in the first year; a move can also happen in the first
  year alone, and a hazard ratio of step 5 changes it in both periods. A
  Markov model’s move is then `ifelse(time_in_state < 1, ...)`, with the
  time in the state tracked for a year’s cycles plus one; a simulation
  draws the moves out of such a state at their first-year rates on
  arriving, and again at their later rates a year later, at an event
  `year_in_<state>`. Step 8 checks both periods, and the website’s
  average stay in a state takes both rates.
- In the PExEasy app, *Build a model step by step* also asks, for a
  simulation, for characteristics other than age that change the risks,
  such as sex, smoking or another disease (D166): step 3 takes a list of
  yes-or-no characteristics, and step 5 how many of 100 people have each
  at the start and, for each, a hazard ratio of each move of step 4 and
  of death from other causes and a rate ratio of each event (a blank box
  is 1). Each person has each characteristic or not, by chance,
  independently of their age and their other characteristics, in a
  patient item `has_<characteristic>` that the patient table shows; the
  numbers of steps 3 and 4 are those of the people with none of the
  characteristics, whose ratios multiply each other and those of the
  strategies in items `hr_person_<from>_<to>`, `hr_person_other_death`
  and `rr_person_<event>`. Step 8 checks that no event happens more than
  52 times a year for the people whose characteristics raise it most,
  counts the events of the average person to choose how many people it
  simulates, and asks about a characteristic that nobody has, that
  everybody has or that changes no risk. A Markov model, which follows
  one group, refuses characteristics: subgroups (D87) model groups that
  differ.
- In the PExEasy app, *Build a model step by step* also asks how long
  each strategy’s effect and its yearly costs last, for both kinds of
  model (D167): step 5 asks for how many years from the start each
  strategy’s hazard ratios and rate ratios hold, as when a treatment
  stops or its effect wanes, and step 6 for how many years each
  strategy’s yearly costs last, as when a treatment is given for some
  years (a blank box is the whole time). After its effect ends, a
  strategy’s people have the risks of the people of the first strategy,
  and after its yearly costs end the care goes on. A Markov model
  weights the hazard ratios, the rate ratios and the yearly costs by
  calculations `effect_share_<strategy>` and `cost_share_<strategy>`,
  the share of each cycle before the end, so that the cycle in which an
  effect ends counts each part at its own rate; a simulation draws each
  move of such a strategy from one number of an exponential distribution
  of rate 1 (item `hazard_draw`), the cumulative hazard at which it
  happens, with the hazard ratio until the end and without it after,
  keeps an event’s rate ratio until the end, and stops the yearly costs
  at an event `treatment_end`. The checks refuse years that are not
  above 0 and, in a Markov model, moves out of a state that add up to
  more than 100 of 100 in the cycle in which an effect ends; the review
  asks about years that change nothing and counts a Markov model’s
  events with each strategy’s rate ratios only while its effect lasts.
- In the PExEasy app, *Build a model step by step* also asks over how
  many years each strategy’s effect fades away after it lasts in full,
  for both kinds of model (D173): step 5’s table of years gains a second
  column, and while the effect fades its hazard ratios and rate ratios
  move evenly to 1, as WARDEN’s
  [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) of
  type “linear” (a blank box is no fading: the effect stops at once;
  years in full may then be 0, for an effect that fades from the start).
  The answers are parameters `years_fade_<strategy>`; a Markov model’s
  `effect_share_<strategy>` becomes the exact average of the effect left
  over each cycle, and a simulation draws each move by inverting its
  cumulative hazard exactly, still from one random number per move
  (items `effect_share` and `fade_draw`), and keeps an event’s draw with
  the rate ratio of the effect left at its time. The checks refuse
  fading years that are not above 0 or that come without years in full
  and, in a Markov model, moves out of a state that add up to more than
  100 of 100 in a cycle in which an effect fades; the reviews name the
  fading years.
- In the PExEasy app, *Build a model step by step* can use a country’s
  life table itself for death from other causes, year by year of age, in
  place of the risk at the start and the years in which it doubles
  (D237): step 3’s box *Use the life table itself* puts the table in the
  model (ages 0 to 100), whose Markov model reads the cohort’s age in it
  each cycle (`lookup(life_table, age)`) and whose simulation draws each
  person’s time to death from it with `qpiecewise()`. A partitioned
  survival model can keep each curve’s risk of death at least the
  general population’s, from the same life table (step 3’s box, the
  settings `mortality_table` and `start_age`, D225).
- In the PExEasy app, screen readers and keyboards are better served
  (D240): each table of inputs is named after its section, its headers
  label their columns and a number cell that R cannot read says so
  (`aria-invalid`); the left and right arrow keys move to the cell
  beside from the start or the end of a cell’s text, as the up and down
  keys and Enter already moved between rows; every plot has a text that
  says what it shows; the app’s notifications are read as they appear;
  and the delete button of a row has the contrast that WCAG asks of
  text.
- In the PExEasy app, *Paste a matrix* matches the names of a pasted
  covariance or correlation matrix that are not parameters of the model,
  such as flexsurv’s `shape` and `scale`, to parameters: a list for each
  such name, with a guess where one parameter has that name in other
  letter cases or ends in it (D244), in place of asking for the names to
  be edited in the pasted text.
- In the PExEasy app, *Build a model step by step* asks in step 3 also
  for the years of age in which the risk of death from other causes
  doubles (a blank box is 8, as before), and *Fill in* fills in both
  numbers from a country’s life table of 2023 for men, women or both,
  from the age at the start: a Gompertz curve fitted to the table that
  keeps its years lived to age 100, with a note comparing the shares
  alive 20 years on (D192).
- In the PExEasy app, *Build a model step by step* makes the yearly
  numbers of a state with two or more ways out a cycle’s probabilities
  together, with
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  so that the ways compete and cycles shorter than a year give the
  yearly numbers back (D142): a strategy’s hazard ratio applies to its
  way’s probability alone before
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  combines the ways, as in the simulations it builds, so that a strategy
  that slows one way leaves more people to take the others, and in the
  first year in a state whose moves differ then, every move out of it
  takes the first year’s ways. Its tests changed with it (D143).
- In the PExEasy app, *Build a model step by step* also builds a
  partitioned survival model, the third choice of step 3, for trials
  that report survival curves such as progression-free and overall
  survival (D195): step 4 asks how many of 100 people with the first
  strategy are still in each state’s curve (alive in it or a better
  state; the last curve is overall survival) at one or two times, as
  read off Kaplan-Meier curves, and the model draws a Weibull curve
  through the two numbers, or an exponential one through one, as
  calculations from the answers; step 5 asks each strategy’s hazard
  ratio of each curve, which holds for its years of effect, if given,
  after which the curve falls as fast as the first strategy’s; costs,
  quality of life, one-off costs at the start and at death, and events
  that happen again and again are asked as for a Markov model, and step
  8 says when a curve rises above the curve of the next state, which the
  model lowers it to.
- In the PExEasy app, *Build a model step by step* asks in step 7 how
  much higher or lower each number could be (20% either way unless
  changed) and gives every parameter that range as a beta-PERT
  distribution and as the DSA’s low and high values, so that the
  sensitivity analyses run at once; the ages, death from other causes,
  the horizon, the times at which curves are read and the durations stay
  fixed, and the tops of the ranges are pulled in where they would let
  the moves out of a state add up to more than 100 of 100 or an event
  happen more often than the answers allow (D200).
- In the PExEasy app, *Build a model step by step* also builds a
  decision tree, for what happens once, such as the result of a test, an
  operation or a short treatment (D202): step 2 asks whether the
  decision changes what happens over time or once, and for a tree takes
  its branches as lines, a line indented under another being a branch
  that follows it; step 4 asks, at each point of the tree, how many of
  100 people who reach it take each branch with each strategy, the last
  branch taking the rest; step 6 asks what each strategy costs per
  person and what reaching each branch costs, and step 7 the QALYs of a
  person at each end of the tree and the threshold, while steps 3 and 5
  ask nothing. Every number is a parameter with the range of step 7 (the
  siblings’ tops pulled in so that they never add up to more than
  everyone), the last branch of each point is the rest (`C`), and step 8
  runs the tree and gives each strategy’s cost and QALYs per person and
  the share of its people at each end. The review of the other models
  now says that the numbers vary within their ranges when step 7 gives
  them.
- In the PExEasy app, a plot of curves has a line under it that reads
  the curves at the pointer, in both views (D123): each curve’s value at
  the nearest point of the horizontal axis that the model computed, such
  as *At 10 years: CD4 200-500 5.4%; CD4 below 200 6.6%; AIDS 27.1%;
  Death 60.9%* under the HIV example’s cohort trace of combination
  therapy, with the strategy that is optimal on average marked on the
  acceptability and expected loss curves. The plots of curves are the
  cohort trace, survival and results over time (*Results*), a
  partitioned survival model’s curves (step 6), the threshold analysis,
  the PSA’s acceptability, expected loss, value of information and
  convergence curves (*Sensitivity*), and the curves of step 6a. Plots
  of points and bars have the line too, which reads the point or bar
  nearest the pointer, such as *Combination: QALYs 8.937; cost 50,602;
  on the frontier, ICER 6,276 against Monotherapy* on the HIV example’s
  efficiency frontier: the efficiency frontier, budget impact,
  calibration plot and repeated runs (*Results*), and the tornado
  diagram, two-way analysis, scenarios and their budget impact,
  subgroups, and the PSA’s cost-effectiveness plane, budget impact and
  EVPPI (*Sensitivity*); on the cost-effectiveness plane, the line reads
  the sample nearest the pointer, or the mean of the samples, with its
  incremental QALYs, incremental cost and incremental net monetary
  benefit.
- In the PExEasy app, the Results page of a Markov or partitioned
  survival model has a new card *Calibration* (D101): the calibration
  targets, which a block copied from a spreadsheet can fill, the
  comparison of the base case with them and its sum of squared
  differences, a plot of the model’s shares over time with the targets,
  the parameters to calibrate with their bounds and starts, the choice
  of method, the button *Calibrate*, the result with its warnings and
  each search, and the button *Use the calibrated values*, which makes
  them the base case in one step that *Undo* takes back. The report and
  the methods downloaded from the app include the calibration while it
  is current.
- In the PExEasy app, the cards *Value of information by parameter* and
  *Value of a study* (expert view) have a box *Standard errors (slower)*
  (D108): ticked, the EVPPIs, or the study’s EVSI at *Estimate*, come
  with their standard errors, in the plots, in the tables (the EVPPI
  card now has one) and, with the ENBS of the study, in the card *Net
  benefit of a study*, and the report and the methods include them. The
  boxes are not saved with the model; the guided view’s *Status* says
  when the EVPPI box is ticked, as the downloads follow it. *Run PSA*
  now refuses a random seed that is not a whole number:
  [`set.seed()`](https://rdrr.io/r/base/Random.html) drops its decimals,
  and the standard errors refuse it.
- In the PExEasy app, the card *Net benefit of a study* (expert view)
  takes the 95% interval of each cost when it is uncertain (D109): the
  card then gives the standard deviation of each size’s ENBS and the
  probability that a study of that size is worth its cost, and draws
  bands around the cost and the ENBS; the report and the methods give
  the intervals and how the probability is worked out. Both boxes of an
  interval are given, or neither; like the costs, they are not saved
  with the model.
- In the PExEasy app, the panel *Samples for the PSA* of 5. Parameters
  (expert view) adds a set of samples, such as the posterior samples of
  a network meta-analysis, from a CSV, tab-separated or text file with a
  row per sample and a column per parameter named after it, and removes
  a set; each is a change that Undo takes back (D127). The file’s note
  says which columns are taken and which are left out, a value that is
  not a number or is missing is named by its line, the base case keeps
  the parameters’ values or takes the means or medians of their samples,
  and a set of the same name is replaced, naming the parameters it no
  longer has, which become fixed. The correlations no longer offer the
  parameters of sets, deleting a parameter removes its samples, and the
  PSA tab lists the sets with fewer samples than the PSA, for the base
  case and a scenario.
- In the PExEasy app, the PSA’s page has a new panel *A PSA made
  elsewhere*, in both views (D137): it reads the samples of a PSA made
  in a spreadsheet, in TreeAge or with another R package from CSV,
  tab-separated or text files (each sample’s costs and effects of each
  strategy and, optionally, its parameters’ values), leaving out a first
  column of the rows’ names or of the samples’ numbers, and shows the
  PSA that [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md)
  makes from them in the page’s cards until *Run PSA* runs the model’s
  or another model is opened. The report and the methods describe the
  model, so they leave it out. The strategy box of the
  cost-effectiveness plane now lists the strategies of the PSA shown, so
  a PSA run before a strategy was renamed keeps its plane.
- In the PExEasy app, *Model type* also offers patient-level
  simulations, with examples: the steps *3. Events*, *6. Items* and *7.
  Reactions and outcomes* take the places of the health states,
  transitions and values, choices are shown in words, and renaming an
  event, item or strategy follows into the reactions and formulas that
  use it (a strategy’s name also where a formula compares `strategy`
  with it). A simulation runs when *Run simulation* is pressed, as it
  takes seconds or minutes; its results stay while the inputs they
  depend on are unchanged, follow changes of the threshold, currency or
  comparator without a new run and come back with Undo. *Results \>
  Simulated patients* shows the Monte Carlo errors, the events and
  outcomes per patient and the run time and downloads each patient’s
  totals; one-way analyses, scenarios and the PSA run as for cohort
  models, and one estimated to take more than two minutes asks first. In
  the desktop version, the PSA and *Repeated runs* cards have a *Cores*
  box, to run the samples or runs on several of the computer’s cores
  with the same results; while such a run lasts, PExEasy has R ignore
  SIGPIPE, the signal of a failed write to one of the cores, which could
  crash R on a Mac (D86). The desktop app opens without starting an R
  session for each of the computer’s cores, as it counts them with
  parallelly’s `availableCores()`, the count of future’s multisession
  plan, and a run on several cores starts its sessions once (D86).
  *Start a new model* builds the outline of a simulation from its
  events, strategies and number of patients. The web version runs
  simulations in the browser once it has installed the simulation engine
  (see the web version’s bullet); a copy of the web version without the
  engine, or one that cannot install it, builds, checks and saves
  simulations, and there *Run simulation* and the buttons of the
  analyses give the model file, an R script that runs the base case with
  PExEasy (it also runs with WARDEN from CRAN, which draws other random
  numbers and refuses large seeds), and the lines that run them in R on
  the user’s computer (D146).
- In the PExEasy app, *3. Events* also lists the resources the patients
  of a simulation share, such as beds or a count of patients, and
  renaming one follows into the formulas and reactions that use it;
  *Patients share the resources (constrained)* in *2. Settings* runs
  WARDEN’s constrained engine, the reactions offer *Release a resource*,
  *Help* lists the functions that use resources, and *Start* offers
  WARDEN’s resource constrained example. The tables of what formulas can
  use, in *Help*, now fit their cards, with each example under its
  meaning. Editing only a description no longer makes a simulation’s
  results out of date.
- In PExEasy’s results (the app, the report, the methods file and the
  printed results), QALYs and life years too small for 3 decimals, such
  as a decision tree’s QALYs per attack (0.00114 and 0.00055, which both
  showed as 0.001), are shown with the decimals that give the smallest
  value of each column two significant digits, and so are the increments
  in the summary’s sentences, the QALYs of a PSA and the QALYs and life
  years of the report’s table of a decision tree’s paths; a value below
  a hundredth of the largest of its column does not add decimals, and a
  value that rounds to zero shows as 0 rather than -0.000 (D120).
- In PExEasy, text is read as a number only in decimal notation (digits,
  a point for decimals and e for powers of ten), as the app’s tables
  already marked it (D133). R also reads “1e” as 1 and “0x1A” as 26, so
  a cost typed as “1e” on the way to “1e5” was used as 1 although its
  cell was marked *Not a number*. The tables of a model (in the app, in
  model files and links, and given in R), the values of scenarios and
  subgroups, the files of patient data and of samples and the text
  pasted into the app now take such text as not a number, and the app’s
  tables also mark a number too large to be finite, such as 1e999.
- In PExEasy, model files, links and models given in R that cannot be
  read are refused in plain words, and nothing in them is lost without a
  word (D134):
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  says when a file is missing, empty, a folder or unreadable, as does
  the app’s *Open*; text that is not a number, such as “1,5”, where a
  blank means “not given” (a parameter’s SE, bounds and DSA range, the
  most cycles in a state, observed survival, the budget table,
  calibration targets and bounds) is refused with its column and row, as
  the app’s tables refuse it, where it was read as a blank (a limit on
  the cycles in a state written “three” was dropped and changed the
  results); a column of text written “NA”, such as state values, comes
  back as written, where it came back blank and its errors were lost,
  and a model whose budget counts a cost category named “NA”, “NaN” or
  “Inf” opens again once saved; a byte order mark is dropped in any
  locale, without jsonlite’s warning or R’s message; and a version,
  type, name, description, setting or section given in R that is not
  data, such as a function, is refused in PExEasy’s words.
- In PExEasy, costs show cents when the largest cost of their column is
  below 100, such as a decision tree’s costs per attack, 22.06 and 4.71,
  which showed as 22 and 5 beside an ICER computed from the exact values
  (D120, D143): the tables of costs, increments, costs by category and
  by health state, a PSA’s means and intervals, subgroups and scenarios
  in the app, the report and the printed results, and the summary’s
  sentence on the difference in costs. ICERs, net benefits, thresholds
  and budgets keep whole units.
- In PExEasy, the warnings of the checks come with a line saying that
  each needs to be read in the light of the model, as it may point to a
  mistake or to something intended (D67, D143): in the app’s *Check*
  step, the report and the checks printed in R.
- In the PExEasy app, Ctrl+Z and Ctrl+Y (Cmd on a Mac, and Ctrl+Shift+Z)
  undo and redo changes of the model when no cell or box is being
  edited, as *Undo* and *Redo* do (D38, D143); in a cell, the browser’s
  own undo of the typing still applies.
- In the PExEasy app, the welcome that asks for a view can be closed
  without choosing, with its close button, Escape or a click beside it
  (D85, D143): the page keeps the expert view, and the next visit asks
  again until a view is chosen.
- In the PExEasy app, saved model files also keep what each table, plot
  and analysis shows (the strategy of a trace, the outcome of a tornado
  and so on), the calibration’s method, the *Value of a study* card’s
  boxes and the standard errors of the value of information, and page
  6a’s data, rebuilt curves and choices; opening the file brings them
  back and fits page 6a’s curves again (D83, D77, D143). A file that
  holds page 6a’s patient data says so when it is saved and opened. R’s
  readers of models leave this part out, and links never carry it. The
  figure of the digitiser stays in the browser, and its readings are
  kept as the pasted points.
- In the PExEasy app, the browser keeps a copy of the model being worked
  on, without page 6a’s data, and offers it on the *Start* page when the
  app opens again; the copy is not replaced until the offer is answered,
  and *Forget the copy in this browser* (*Save and export*) removes it
  and keeps none for the rest of the visit (D83, D143). The desktop app
  opens at a new address each time R starts it, so there the copy is
  offered only when the page is reloaded.
- In the PExEasy app, every number cell of the tables refuses text that
  is not a number, such as “0,5”, and shows the model’s value again, as
  the cells whose blank means “not given” already did (D37, D143): text
  in another number cell, such as a share at the start or a parameter’s
  value, was kept as a missing value that the checks reported as an
  error. A blank cell is still taken.
- In PExEasy, text is read and written as UTF-8 whatever the session’s
  locale (D135). In the C locale (R run with no locale set, as in many
  containers), a model’s accents were lost when it was saved, shared as
  a link, given as JSON text or written as a report, methods or R script
  (“Café” became “Caf”), and the app’s CSV downloads wrote “\<U+00E9\>”;
  in a Windows-1252 session those downloads were not UTF-8. Text that is
  not UTF-8, such as that of a spreadsheet saved on Windows and read by
  [`read.csv()`](https://rdrr.io/r/utils/read.table.html) without its
  encoding, is read as Windows-1252 rather than stopping every function
  with “input string 1 is invalid UTF-8”, also as the group labels of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  and the app reads its data files by the same rule, so that a
  spreadsheet’s quotes, dashes and euro sign are no longer control
  characters. A run whose strategies’ names have accents no longer warns
  in the C locale. PExEasy installed in the C locale and run in another
  no longer warns, the first time it reads a data file, that a string
  “cannot be translated from ‘ANSI_X3.4-1968’ to UTF-8”.
- In PExEasy, the helpers that formulas use take a value within 1e-9 of
  a limit it may take as that limit, as the engine takes a transition
  probability (D148). `1 - 0.32 - 0.68`, which a computer works out as
  -1.1e-16, was refused by
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  and the other helpers of probabilities, and `0.34 + 0.56 + 0.1`, just
  above 1, with the message “but 1 was given”; rates, hazard ratios and
  times a rounding step below 0 were refused too. Values further out are
  still refused, and the message shows them in full.
- In the PExEasy app, *Start a new model* also opens templates of common
  decision problems, with illustrative values to replace with one’s own
  (D210): a chronic disease with a treatment that prevents it (Markov),
  screening with a test that finds a disease early (decision tree),
  vaccination with protection that wanes (Markov) and a cancer drug with
  progression-free and overall survival curves (partitioned survival).
- Every plot of the app can be downloaded as a PNG (300 dots per inch),
  an SVG (where R can write one) or a PDF, from the links under it, at
  its size on the screen, so that it looks as it does in the app (D257).
- Formula cells in the app help while you type: a mistake (text that
  cannot be read, or a name the model does not have) is underlined and
  explained in a box under the cell, which also shows the formula’s
  value in the first cycle with the base values and suggests the model’s
  names and functions that start with the word being typed (D308).
- Every term in the app’s glossary now gives its source (a guideline,
  task force report, textbook or methods paper, with its link), and “i”
  buttons beside the main settings (cycle length, time horizon,
  within-cycle correction, discount rate, willingness to pay), the PSA’s
  number of samples and the value-of-information cards open the term’s
  definition and source (D309).
- The app has a dark mode (the sun and moon switch in the navigation
  bar; plots and diagrams keep a white background) and fits phones and
  tablets better: tables scroll sideways inside their cards and boxes
  fit the screen (D311).
- The website works offline after the first visit: its service worker
  keeps every file of the app, so it starts and runs without a
  connection, and a new version replaces the kept files at the next
  visit (D327).
- [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`apply_or()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`apply_rr()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`odds_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`prob_to_odds()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`prob_to_rate()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  and
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  are new helpers to convert rates, probabilities and odds and to apply
  relative effects. They can also be used in PExEasy formulas.
- [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md),
  [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md),
  [`extract_psa_result()`](https://pexeasy.ipen.page/reference/extract_psa_result.md),
  [`summary_results_det()`](https://pexeasy.ipen.page/reference/summary_results_det.md),
  [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
  and
  [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md),
  WARDEN’s summaries of simulation results as PExEasy includes them, are
  corrected (D116, D172).
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) counts
  in each simulation the arm with the largest net benefit, whatever its
  sign, where WARDEN counted a simulation only if its largest net
  benefit was above 0, so that one simulation whose net benefits were
  all 0 or below gave every arm 0 at that threshold; it gives NA at a
  threshold where a net benefit is missing, where WARDEN gave 0.
  [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
  and
  [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
  give as the ICER and ICUR the ratio of the mean increments, with no
  interval, where WARDEN gave the mean of the simulations’ ratios and
  their percentiles, which mean nothing where an increment can be 0 or
  change sign, and NA as the reference arm’s ICER, ICUR and INMB, where
  WARDEN showed “NaN (NA; NA)”. The summaries refuse an `arm` that is
  not one of the results’ arms with a message that names them, where
  WARDEN stopped with an unclear error; they skip a simulation that did
  not run (`continue_on_error`) wherever it is, where WARDEN stopped if
  it was the first and
  [`extract_psa_result()`](https://pexeasy.ipen.page/reference/extract_psa_result.md)
  numbered the rest as if it had not been there, and
  [`summary_results_det()`](https://pexeasy.ipen.page/reference/summary_results_det.md)
  says that the simulation asked for did not run;
  [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
  summarises each analysis over its own simulations, where WARDEN used
  the first analysis’s number of simulations for all;
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) and
  [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md) take a
  single threshold and give the thresholds as given, and
  [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md) gives
  one row per threshold, where WARDEN gave one per threshold, simulation
  and arm. PExEasy’s own analyses do not use these functions, so its
  results do not change; WARDEN’s articles show other ICERs and
  acceptability curves. PExEasy no longer needs tidyr, which moves to
  Suggests for the articles.
  [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) and
  [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md) say
  that they need dplyr where it is not installed, and the ICER cells
  hold the ratio alone, without “(NA; NA)” (D232).
- [`combine_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  combines independent probabilities of one event, 1 - (1 - p1)(1 -
  p2)…, in any formula (item 131).
- [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  and
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  are new helpers for a state with two or more ways out, such as
  progression and death, that can also be used in PExEasy formulas
  (D142). `competing_prob(p1, p2, ...)` takes each way’s probability
  alone, such as one from a survival curve fitted with the other ways
  censored or from
  [`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  and gives the probability of leaving by the first way in a cycle while
  the others compete: it shares the cycle’s probability of leaving by
  the ways’ cumulative hazards, where the probabilities used as they are
  count twice the people who would leave by both and can add up to more
  than 1. `rescale_competing(q1, q2, ..., from, to)` takes the shares of
  a cohort that left by each way over a period and gives the probability
  of leaving by the first way in a cycle;
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  of each share on its own ignores that the ways compete, which in
  Gidwani and Russell’s tutorial (2020) leaves 23 of 124 candidates for
  a heart transplant still waiting after 3 years instead of the
  study’s 9. Both are exact for constant hazards, as the validation
  article shows against hesim’s matrix exponential, and
  `rescale_competing(alone = TRUE)` gives a way’s probability alone, to
  apply a hazard ratio to it before
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md).
- [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md),
  WARDEN’s draws of times to events as PExEasy includes them, has no
  effect of `beta_tx` when it is left out, for every distribution (D170,
  D232): WARDEN’s default of 1 subtracted 1 from the mean of the normal
  distributions (“norm” and “mvnorm”), so that their draws were 1 lower
  than `coef1`, while the other distributions took its log, 0. The app’s
  help of simulation formulas says what `beta_tx` does for each
  distribution, and its example gives a hazard ratio to a Weibull curve
  on the proportional hazards scale (“weibullPH”), where it multiplies
  the hazard.
- [`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md)
  (the simulation engine’s) reads reactions that define a function, such
  as [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)’s
  `function(.time)`, where it stopped with an error (L25).
- [`level_at()`](https://pexeasy.ipen.page/reference/level_at.md),
  [`time_to_level()`](https://pexeasy.ipen.page/reference/level_at.md)
  and [`mean_level()`](https://pexeasy.ipen.page/reference/level_at.md)
  follow a value that changes continuously between a simulation’s
  events, such as a biomarker, by a linear, exponential or logistic law:
  its level after a time, the time it reaches a level, for an event that
  a reaction schedules or moves, and its mean over a time; the example
  `ckd_sim` follows eGFR to dialysis with them (item 145).
- [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) and
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md),
  WARDEN’s helpers as PExEasy includes them, are corrected (D115, D171).
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) takes
  the time left to the event from the start of each step, where WARDEN
  took it from the previous step’s, so that its time is that of the
  curve whose parameters change at the steps for every distribution, not
  only “exp” (WARDEN’s were off by about 1% of the mean time with
  `dt = 1`); its steps end at `start_time` plus whole multiples of `dt`,
  where WARDEN’s sums of `dt` drifted, so that with `dt = 0.1` a change
  at a whole year came a step late or early; a time after `max_time`
  comes back as `max_time` also within the first step, with the luck of
  `max_time`, so that two calls chained at `max_time` give the time of
  one; and it refuses, with a message, what it cannot take: a `dt` of 0
  or below, with which WARDEN’s never ended, a luck, `start_time` or
  `max_time` out of range, a distribution other than “exp” without
  `b_fun`, and a value of `a` or `b` that is not one finite number of
  its distribution’s range, for which WARDEN gave a time the curve does
  not give, or none. It computes with the log of the survival, so that
  its normal, lognormal and gamma curves give times far into their
  tails, where WARDEN’s formula gave no event about 8 standard
  deviations past a curve’s mean, as after a mean that drops below the
  time. [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)
  refuses survivals of a length other than 1 or the luck’s, which WARDEN
  read past their ends. Its Gompertz curve takes a shape of 0, the
  exponential distribution, or below 0, with which some patients never
  have the event (D232). PExEasy’s examples and articles, which use
  “exp” with whole-year steps, give the same results as before.
- [`median_to_rate()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  gives the yearly rate of an exponential curve with a given median time
  to an event, also in formulas (D258). The app’s parameters page has a
  card *Converter*: a rate to a probability over a time and back, a
  probability to another period, a hazard ratio, relative risk or odds
  ratio applied to a probability, a median to a rate, and odds to a
  probability and back, with the formula that gives the result, to paste
  into a calculation.
- [`pcond_gompertz()`](https://pexeasy.ipen.page/reference/pcond_gompertz.md),
  [`qcond_gompertz()`](https://pexeasy.ipen.page/reference/qcond_gompertz.md),
  [`rcond_gompertz()`](https://pexeasy.ipen.page/reference/rcond_gompertz.md)
  and
  [`rcond_gompertz_lu()`](https://pexeasy.ipen.page/reference/rcond_gompertz_lu.md),
  [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md),
  [`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md) and
  [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md),
  and
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  and
  [`rpoisgamma_rcpp()`](https://pexeasy.ipen.page/reference/rpoisgamma_rcpp.md),
  WARDEN’s distribution helpers as PExEasy includes them, are corrected
  (D114, D170): the conditional Gompertz helpers take a shape of 0, the
  exponential distribution, and with a shape below 0 give Inf to the
  share of patients that never has the event, where WARDEN gave NaN or
  drew only among those who have it; a standard error of 0 gives the
  mean, where
  [`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md) and
  [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md) gave
  0.5 and
  [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md)
  warned; and the Poisson-gamma draws set the seed before drawing each
  one’s rate, so that a seed gives the same draws, give the rate as each
  one’s rate without `theta`, where WARDEN stopped with an error or gave
  `NA`, and
  [`rpoisgamma_rcpp()`](https://pexeasy.ipen.page/reference/rpoisgamma_rcpp.md)’s
  table with the rates is a data frame. Draws of
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  given both `seed` and `theta` differ from WARDEN’s; those of
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md), which
  sets its seed itself, do not. The help of
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) says
  what `beta_tx` does for each distribution.
- [`pex_aalen_johansen()`](https://pexeasy.ipen.page/reference/pex_aalen_johansen.md)
  estimates the share of people in each state over time from multi-state
  data,
  [`pex_check_multistate()`](https://pexeasy.ipen.page/reference/pex_aalen_johansen.md)
  sets a fitted multi-state model’s occupancy beside it and
  [`pex_cumulative_incidence()`](https://pexeasy.ipen.page/reference/pex_aalen_johansen.md)
  gives the chance of leaving a state by each way out over time (item
  169).
- [`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md),
  with
  [`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md),
  [`pex_road_network()`](https://pexeasy.ipen.page/reference/pex_road_network.md),
  [`pex_assign_facilities()`](https://pexeasy.ipen.page/reference/pex_assign_facilities.md),
  [`pex_locate_facilities()`](https://pexeasy.ipen.page/reference/pex_locate_facilities.md),
  [`pex_regions()`](https://pexeasy.ipen.page/reference/pex_regions.md)
  and
  [`pex_access_example()`](https://pexeasy.ipen.page/reference/pex_access_example.md),
  measures access to care: travel times along road networks (shortest
  paths) or straight lines and great circles, each area’s facility, the
  nearest or within the facilities’ capacities (solved exactly), the
  people within a travel time by region, the sites that serve people
  best (every set of sites tried when feasible), a map, and the areas’
  travel times as a simulation’s patient data (item 145).
- [`pex_add_adverse_event()`](https://pexeasy.ipen.page/reference/pex_add_adverse_event.md),
  [`pex_add_waning()`](https://pexeasy.ipen.page/reference/pex_add_adverse_event.md)
  and
  [`pex_add_background_mortality()`](https://pexeasy.ipen.page/reference/pex_add_adverse_event.md)
  add ready-made pieces to a Markov or partitioned survival model in one
  step: an adverse event at the start (shares per strategy, its cost,
  and the QALYs lost by a drop in utility for some weeks, counted once
  at the start), a hazard ratio whose effect wanes
  ([`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md),
  put in place of the ratio in a Markov model’s formulas), and a
  country’s life table as the least risk of death at each age. The app’s
  *Pieces* button, beside *Replace*, adds them; a piece that would give
  the model errors is refused (item 114).
- [`pex_add_combined_distribution()`](https://pexeasy.ipen.page/reference/pex_add_combined_distribution.md)
  gives a parameter a distribution made of others, a mixture, sum,
  splice or compound sum of distributions from
  [`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md),
  kept as its set of samples for the PSA (item 231).
- [`pex_add_curve_scenarios()`](https://pexeasy.ipen.page/reference/pex_add_curve_scenarios.md)
  adds a scenario for each curve of an average of fitted curves, in
  which that curve has all the weight, for the scenario analyses of the
  extrapolation that HTA bodies ask for;
  `pex_average_curves(weights = "best")` makes the curve with the lowest
  AIC the base case. Page 6a offers “The curve with the lowest AIC, the
  others as scenarios” and a box to add the scenarios with an average
  (D254).
- [`pex_add_curve_scenarios()`](https://pexeasy.ipen.page/reference/pex_add_curve_scenarios.md)
  takes several averages of curves, such as of progression-free and
  overall survival, and adds a scenario for every combination of their
  curves (item 167).
- [`pex_add_dalys()`](https://pexeasy.ipen.page/reference/pex_add_dalys.md)
  adds disability-adjusted life years to a Markov or partitioned
  survival model as an outcome counted in its own units: each year in a
  state counts its disability weight and each year after death counts 1
  to the end of the time horizon, so
  [`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
  gives the cost of each DALY averted; the costs page has a panel for
  it. The Global Burden of Disease disability weights are not included,
  as IHME’s agreement is for non-commercial use (D279).
- [`pex_add_discount_scenarios()`](https://pexeasy.ipen.page/reference/pex_add_discount_scenarios.md)
  adds scenarios in which costs and health effects are both discounted
  at other rates, by default 1.5% and 0%, the discounting scenarios HTA
  bodies often ask for (D47, D188). Adding them again changes nothing,
  and a rate the model already uses for both is left out. In the app,
  the Scenarios tab has a button *Add discounting scenarios* with a box
  for the rates.
- [`pex_add_discount_scenarios()`](https://pexeasy.ipen.page/reference/pex_add_discount_scenarios.md),
  and every scenario that changes a discount rate, discount at that rate
  for the whole time horizon: rates of the base case that change after
  some years are left out (D261).
- [`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  adds a country’s life table to a model’s lookup tables, and
  [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  gives it: the yearly probabilities of death by age in 2023 for men,
  women, or both in a given share at a given age (each later age
  weighted by who survives), from the United Nations’ World Population
  Prospects 2024, for 237 countries and areas, which
  [`pex_life_table_countries()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  lists (D191). In a formula,
  `rescale_prob(lookup(life_table, age), 1, cycle_length)` is a cycle’s
  probability. In the app, the lookup tables’ panel has a form to add
  one, also on the website.
- [`pex_add_note()`](https://pexeasy.ipen.page/reference/pex_add_note.md)
  adds a reviewer’s note to a row of a model, kept in the model’s new
  `review_notes` section with its reply, status (open or resolved) and
  author. Notes are saved in model files, links, workbooks and R
  scripts, change no result, and are listed in the report; the app edits
  them on Build \> 8. Check (D325).
- [`pex_add_screening()`](https://pexeasy.ipen.page/reference/pex_add_screening.md),
  [`pex_add_stopping_rule()`](https://pexeasy.ipen.page/reference/pex_add_screening.md)
  and
  [`pex_add_tunnel()`](https://pexeasy.ipen.page/reference/pex_add_screening.md)
  add three more ready-made pieces, also in the app’s Pieces dialogue: a
  screening programme that sets where each strategy’s patients start and
  counts the tests, a treatment stopped at a set time for all but a
  share who continue, and a state left after at most some cycles (item
  237).
- [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  and
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  turn a survival curve fitted with flexsurv (`flexsurvreg()` with any
  of eight distributions, or `flexsurvspline()`) into PExEasy inputs: a
  parameter for each estimate, on the scale flexsurv estimated it on,
  with the standard errors and correlations of the fit, so that the PSA
  draws them as flexsurv’s `normboot.flexsurvreg()` does, and the
  formulas of the curve for each covariate pattern, such as each
  treatment arm, as a survival for partitioned survival models and as a
  probability per cycle for Markov models. The formulas give flexsurv’s
  survival exactly, and a refitted curve replaces a model’s parameters
  of the same names without changing its formulas. They also give the
  fit’s log-likelihood, AIC and BIC, which
  [`print()`](https://rdrr.io/r/base/print.html) shows.
- [`pex_add_wide_table()`](https://pexeasy.ipen.page/reference/pex_add_wide_table.md)
  adds a table with several value columns as one lookup table per
  column, named after it (item 225).
- [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  collects the analysis settings saved with a PExEasy model (the new
  `analysis_settings` argument of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)),
  the choices of the app’s analysis pages, which change no result. Model
  files and links keep them,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  lists those that changed, and
  [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
  writes the sensitivity analyses with them as commented lines, such as
  the threshold analysis of the saved parameter over the saved range, or
  the PSA of the saved scenario (`psa_scenario`). `replicate_runs` and
  `replicate_patients` keep the number of runs and the numbers of
  patients of a simulation’s repeated runs (D83).
- [`pex_apply_preset()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)
  gives a model the reference case of an HTA body, its discount rates,
  currency and, where the body names one, threshold per QALY, and
  [`pex_hta_presets()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)
  lists the bodies with the documents the values come from: NICE, SMC,
  CDA-AMC, ICER, PBAC, HAS, IQWiG, ZIN, TLV and C2H (D190, D248). In the
  app, the settings’ discounting card has *Reference case of* with a
  button *Use*, which also puts the body’s scenario rates in the
  Scenarios tab’s box.
- [`pex_apply_scenario()`](https://pexeasy.ipen.page/reference/pex_apply_scenario.md),
  [`pex_compare_scenarios()`](https://pexeasy.ipen.page/reference/pex_compare_scenarios.md)
  and
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  run scenario analyses of PExEasy models: named sets of changes to
  parameters, calculations, discount rates, the time horizon, the
  half-cycle correction or the discount timing, each run as its own
  model and compared with the base case.
- [`pex_average_curves()`](https://pexeasy.ipen.page/reference/pex_average_curves.md)
  averages curves of
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  into one whose survival is their weighted mean, with Akaike (AIC)
  weights by default, BIC weights or weights given; it keeps every
  curve’s parameters (renamed with their distribution), distributions
  and correlations, so the PSA varies each curve, and the weights are
  fixed parameters.
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) of the fits
  draws it with `average =`, and page 6a offers the average of the
  fitted curves among the curves to add and draws it (D253).
- [`pex_best_policy()`](https://pexeasy.ipen.page/reference/pex_best_policy.md)
  runs every policy of a tree’s decisions and gives, for each strategy,
  the best one at a threshold with its choice at each decision node;
  `pex_diagram_svg(reduce = TRUE)` draws the reduced tree with the
  chosen branches only (item 183).
- [`pex_best_strategy()`](https://pexeasy.ipen.page/reference/pex_best_strategy.md)
  gives the strategy with the most net benefit among those within a
  budget per person and above a minimum of QALYs, in the base case or in
  each PSA sample (item 182).
- [`pex_bootstrap_fit()`](https://pexeasy.ipen.page/reference/pex_bootstrap_fit.md)
  gives a fitted curve’s uncertainty by resampling patients (within
  groups), beside the normal approximation: the parameters over the
  resamples are a set of samples that
  [`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)
  adds to the model, so the PSA draws the curve’s parameters together;
  page 6a resamples the chosen curve and adds the curve with its
  resamples (D303).
- `pex_bootstrap_fit(also =)` refits other endpoints of the same
  patients on each resample, such as overall survival beside
  progression-free survival, so that the PSA keeps their correlation
  (item 179).
- [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  estimates what adopting a new technology would cost the budget in each
  year, following the ISPOR good practice guidelines (Sullivan et
  al. 2014): from a budget table of the people who start each strategy
  in each year without and with the technology (the new `budget`
  argument of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)), it
  follows each year’s starters as a cohort of the model and gives the
  undiscounted costs of each year by strategy and cost category, with
  the budget impact and its running total.
  [`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the costs of each year with both mixes,
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) results
  keep the costs of each cost category in each cycle (the new
  `cycles_by_category` element),
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about budget rows it cannot use,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  shows the table and the budget impact, and the app’s Results page has
  a *Budget impact* card where the table can be entered or pasted and
  the cost categories chosen. The table changes no other result, so
  editing it keeps earlier analyses current.
- [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  also takes a PSA from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  and gives the budget impact of each of its samples: each year’s budget
  impact and the cumulative impact as means over the samples with 95%
  intervals, the probability that the new mix costs more in each year,
  and each sample’s results. The PSA of a model with a budget table
  keeps each sample’s undiscounted costs per person in the years of the
  table (the new `costs_by_year` element of
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  results): the table can still be edited after the PSA, but a table
  with more years needs the PSA to be run again.
  [`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws each year’s mean with its interval, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md),
  the R script and a new *Budget impact* card on the app’s PSA tab show
  them.
- [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  also takes a scenario analysis from
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  and gives the budget impact of the base case and of each scenario,
  each with the costs of its own model and the people of the budget
  table: each year’s impact, the total and its change from the base
  case, as in the ISPOR guidelines’ scenario analyses (Sullivan et
  al. 2014). A scenario whose time horizon is shorter than the budget is
  not computed and says why. The scenario analysis of a cohort model
  keeps each run’s undiscounted costs per cycle (the new
  `costs_by_cycle` element of
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  results).
  [`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws each run’s total, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md),
  the R script and a new *Budget impact* card on the app’s Scenarios tab
  show them.
- [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md),
  [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md),
  [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md),
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  and
  [`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md)
  also take the base case of a patient-level simulation (D168), as do
  the app’s cards *Survival*, *Results by time horizon* and *Budget
  impact*, the report and the methods; the app also gives each year’s
  results of a simulation (*Results by year*), with the share of the
  patients in each health state at the end of the year when the setting
  `state_item` is set (D177). The survival curve is the share of the
  simulated patients whose simulation has not ended, a step curve with
  its median and the area under it (the mean time until a simulation
  ends), compared with observed survival up to the end of the last
  simulation; the time horizons are whole years; and the budget impact
  takes, for each year after starting a strategy, the simulated
  patients’ mean undiscounted cost in that year of the simulation, by
  cost outcome, and 0 after the last event. The PSA and the scenario
  analysis of a simulation, which keep no yearly costs, give no budget
  impact. In every type of model, the curve of overall survival in the
  observed survival may also be written “Alive (overall survival)”, as
  the survival tables name it.
- [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  also gives the life years and QALYs of each year with both mixes,
  undiscounted (`outcomes`; the life years of a year are the mean number
  of people alive in it), counted from the life years and QALYs per
  person in each year after starting as the costs are, and, for Markov
  and partitioned survival models, the people in each state at the end
  of each year (`states`), from each strategy’s trace (D206). The print
  method, the report, the methods and the app’s *Budget impact* card
  show them; a PSA’s budget impact does not give them.
- [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  applies price changes by year (the new `price_changes` section of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) and
  argument of
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)):
  from a year of the budget on, the costs of a cost category in a
  strategy are multiplied by a number, such as 0.5 when a patent ends,
  whichever year people started in, for the base case, a PSA’s samples
  and each scenario of a scenario analysis; the cost-effectiveness
  results keep the model’s prices. It also gives the budget impact of
  each scenario of the budget table (the new `budget_scenarios` section:
  rows that replace the table’s rows of the same year and strategy, such
  as a faster uptake), with each scenario’s yearly impact, total and
  change from the base case, for a base-case run (`scenarios`).
  [`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md)
  gains `scenario`, which fills a scenario’s rows from eligible people
  and market shares.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks both sections, and files, links, the R script,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and the app’s *Budget impact* card take them (D214).
- [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  counts the people already in a state at the start of the budget in a
  Markov model, such as people already treated (the new
  `budget_prevalent` section of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) and
  argument `prevalent` of
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md);
  D222): each strategy’s people in each state, with the current and the
  new mix, follow the model from that state, from its first cycle and
  without the values counted at the start, and their costs, life years,
  QALYs and people in each state are added to each year’s (`prevalent`
  gives their part of the costs). Only the budget impact of a base case
  counts them: that of a PSA or a scenario analysis is refused while the
  model has some.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks the rows, and files, links, the R script,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and the app’s *Budget impact* card take them.
- [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)
  breaks the results of a PExEasy model down by health state: the QALYs,
  life years or costs of each strategy in each state, with the
  increments against the comparator and totals equal to the summary, as
  health technology assessment submissions report them. The values come
  from the new `by_state` element of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) results,
  and the app’s Results page and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  show them.
- [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)
  also breaks down the results of a patient-level simulation, by the
  values of the item that
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)’s
  new `state_item` names as each patient’s health state (D176): a time
  between two events counts for the state the patient is in during it,
  and a value counted at an event for the state after the event, so a
  cost of dying appears in the death state and the states add up to the
  summary. The base case of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) gives
  them in `by_state`; the app’s simulation settings choose the item, and
  its Results page,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  show them. An item that does not hold one number, text or TRUE/FALSE
  after every event, or takes more than 50 values, gives a warning and
  no table. The examples `thr_sim` and `sick_sicker_microsim` set it.
- [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)
  also gives each state’s share of the absolute increments with
  `shares = TRUE`, as in NICE’s tables of results by health state (“%
  absolute increment”) (D197): a column after each increment, 100 in the
  Total row.
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  includes them in its three tables by health state, and the app’s
  *Results by health state* shows them with its new box *Each state’s
  share of the absolute increment (%)*, in both views.
- [`pex_by_year()`](https://pexeasy.ipen.page/reference/pex_by_year.md)
  adds up the results of a model with cycles shorter than a year, such
  as weekly cycles that capture early events, by year of the time
  horizon, with the trace at each year’s end; the app’s results by cycle
  can be added up by year (D291).
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  calibrates parameters of a PExEasy Markov or partitioned survival
  model to targets, each the share of one strategy’s cohort in one state
  at a time, such as survival or the share free of progression (D101).
  It looks for the values that minimise the weighted sum of squared
  differences between the model’s shares and the targets with
  [`stats::optim()`](https://rdrr.io/r/stats/optim.html)’s default
  settings, as heemod’s `calibrate_model()` does: by default Nelder-Mead
  for two or more parameters and Brent’s method for one, or BFGS or
  L-BFGS-B, from one or several starts and within bounds, with a warning
  when a search does not converge or a calibrated value lies at a bound
  or at the edge of the values that the parameter’s distribution and the
  model allow. The result holds the model with the calibrated values,
  the shares at the start and at the calibrated values, and each search.
  The results of heemod’s calibration vignette are reproduced exactly.
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  also calibrates, by default, the parameters to calibrate saved with a
  model to its calibration targets (the new `calibration_parameters` and
  `calibration_targets` of
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)),
  with the bounds and starts of the parameters’ rows, and its result
  also holds the warnings it gave and the cohort traces at the start and
  at the calibrated values (D101).
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  also calibrates the Bayesian way, with `method = "SIR"`
  (sampling-importance-resampling, Menzies et al. 2017; D205): the
  parameters’ distributions are the priors, each target’s share is
  normal around the model’s with a variance of 1 / weight, so the
  weights are 1 / SE^2, and the posterior is a set of samples
  (`posterior`) with its means as the calibrated values and its 2.5% and
  97.5% percentiles.
  `pex_set_samples(cal$model, cal$posterior, "Calibration")` puts it
  into the model, so that the PSA draws the calibrated parameters
  together from it and includes the uncertainty of the calibration. The
  app’s Calibration card offers the method, with a box for the number of
  prior samples, and its *Use the calibrated values* button then also
  puts the posterior into the model; the report and the methods describe
  it.
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)’s
  Bayesian calibration also gives each target’s 95% posterior predictive
  interval, the 2.5% and 97.5% percentiles of the model’s share over the
  posterior samples (`targets$low`, `targets$high`), and keeps the prior
  samples (`prior`);
  [`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
  draws the intervals at the targets and, with `show = "parameters"`,
  each parameter’s prior and posterior (D207). The app’s Calibration
  card and the report show both, and the methods describe the interval.
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  takes calibration targets given as counts: a target’s new column `n`,
  the people its share was observed in, has it fitted by its binomial
  deviance instead of its squared difference, in the search and in the
  Bayesian calibration’s likelihood (D250). The app’s targets table,
  [`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md),
  the report and the methods show the counts.
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  gains two Bayesian methods beside SIR: `method = "IMIS"` (incremental
  mixture importance sampling, Raftery and Bao 2010), which adds rounds
  of samples around the best ones and needs far fewer model runs when
  the targets are precise, and `method = "MCMC"` (chains of an adaptive
  Metropolis algorithm, Haario et al. 2001, run side by side, with
  acceptance rates and R-hat); both take correlated priors through the
  PSA’s Gaussian copula, and the app, report and methods offer and
  describe them (D298).
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  calibrates patient-level simulations: the targets are the shares of
  patients in the states of the state item at given times, read from the
  simulation’s state trace, with the same patients at every step of the
  search (Nelder-Mead, or Brent’s method for one parameter).
  [`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md)
  and
  [`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
  take simulations too, and the app’s Calibration card is open to them
  (D326).
- [`pex_carbon_footprint()`](https://pexeasy.ipen.page/reference/pex_carbon_footprint.md)
  turns each strategy’s costs into greenhouse gas emissions by emission
  factors per unit of currency for each cost category, with the
  difference from the comparator (item 191).
- [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md),
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) and
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
  compute cost-effectiveness acceptability curves (with the
  acceptability frontier), the expected value of perfect information and
  the expected value of partial perfect information of each parameter
  from a PExEasy PSA, per person or for everyone the decision affects.
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) uses
  the regression method of Strong, Oakley and Brennan (2014) on the PSA
  samples, with base R only.
- [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  lists what one version of a PExEasy model changes from another: the
  name, description and type, each setting and analysis setting, and
  each row added, removed or changed in every section, with the old and
  the new value of each field. Rows are matched by what identifies them
  (the name of a state or parameter, the strategy and states of a
  transition, and so on) and numbers are compared exactly. In the app, a
  *Changes* card on the *Save and export* page lists what the current
  model changes from the model as it was opened, or from a saved model
  file.
- [`pex_chart()`](https://pexeasy.ipen.page/reference/pex_chart.md)
  draws any variable of a table of results against another as lines,
  points or bars, and
  [`pex_chart_data()`](https://pexeasy.ipen.page/reference/pex_chart_data.md)
  gives the tables (each cycle, the trace, the totals, a PSA’s samples);
  the app’s results page has a chart builder (item 201).
- [`pex_check_expected()`](https://pexeasy.ipen.page/reference/pex_check_expected.md)
  and
  [`pex_set_expected()`](https://pexeasy.ipen.page/reference/pex_check_expected.md)
  keep the results a model is expected to give in its new `expected`
  table and check them, as automated tests of the model; in the app on
  the Check page, checked at every run (item 128).
- [`pex_check_units()`](https://pexeasy.ipen.page/reference/pex_check_units.md)
  carries the parameters’ units through every formula of a cohort model
  or a tree and lists the formulas whose units do not agree, such as a
  cost added to a probability (item 250).
- [`pex_cheers()`](https://pexeasy.ipen.page/reference/pex_cheers.md)
  lists the 28 items of the CHEERS 2022 reporting checklist, each with
  what the model gives for it (the comparators, time horizon, discount
  rates, outcomes, structure, inputs and sensitivity analyses) and what
  the authors add, such as the perspective, the population and the price
  year (D189).
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  ends with the checklist, and the app’s Save tab has a card *CHEERS
  2022 checklist* with the table and a CSV download.
- [`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md)
  lists what a PExEasy model needs before its results are used: a name,
  two or more strategies, the source and the uncertainty of each
  parameter, a utility in each alive state, costs, no errors, the
  warnings reviewed and, for a model with survival curves, observed data
  to compare them with. Each task is done, to do or to check, with what
  was found and the step of the app where it is done. The app’s Status
  panel lists the tasks left as *Next steps*, its Check step shows them
  all, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  has a checklist section.
- [`pex_cohort_mix()`](https://pexeasy.ipen.page/reference/pex_cohort_mix.md)
  makes the subgroups of a cohort whose ages and sexes differ: one
  weighted subgroup per age (and sex) with the age and sex parameters
  set and, if asked, a time horizon to a given age, which
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  runs and pools; the subgroups page has a panel for it (D289).
- [`pex_combine_relative()`](https://pexeasy.ipen.page/reference/pex_combine_relative.md)
  turns a relative survival curve (from `pex_fit_survival(background =)`
  or a flexsurv fit with `bhazard`) into a curve of all deaths: its
  survival formulas are multiplied by the population’s survival from a
  life table of the model, and its probabilities combined with the
  population’s risk of death in each cycle, at the age at the start plus
  the time since (L43).
- [`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)
  and [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)
  compare strategies with a comparator (incremental results, net
  monetary benefit and the quadrant of the cost-effectiveness plane) and
  run a full incremental analysis with strong and extended dominance.
- [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md)
  compares the survival curves of a PExEasy model with observed survival
  saved with the model, such as the Kaplan-Meier estimates of the trial
  the curves were fitted to: for each curve and strategy, the largest
  difference between the model and the observed points and where it is,
  which catches a curve whose parameters are in other units or another
  parametrisation than its formula expects.
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  takes the points in its new `observed` argument,
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws them over the curves,
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about rows it cannot use,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  shows the points and the comparison, and in the app *Compare with
  observed survival* on the Results page enters them. The data change no
  result, so editing them keeps earlier analyses current.
- [`pex_compare_subgroups()`](https://pexeasy.ipen.page/reference/pex_compare_subgroups.md),
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  and
  [`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md)
  run subgroup analyses of PExEasy models of every type: each subgroup,
  such as the patients of one age and sex, changes parameters or
  calculations and is run as a model of its own, and the population’s
  costs, QALYs and life years are the subgroups’ results weighted by
  their shares of the population, so that its ICER reflects how the
  outcomes differ between the subgroups rather than those of a patient
  with average characteristics (Zaric 2003).
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  takes the subgroups in its new `subgroups` and `subgroup_values`
  arguments,
  [`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md)
  writes both from a table with a row per subgroup and a column per
  input,
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about rows it cannot use,
  [`pex_plot_subgroups()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws each subgroup’s result and the population’s,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take the results in their new `subgroups` argument, and JSON files,
  links, R scripts and
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  keep them. In the app, *Sensitivity \> Subgroups* enters the
  subgroups, or pastes them as a table from a spreadsheet, runs them,
  and passes the results to the report and the methods. The results of
  heemod’s vignette on heterogeneity are reproduced exactly.
- [`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md)
  compares a PExEasy model’s results with its calibration targets: the
  model’s share at the time of each target, joined by straight lines
  between the cycle boundaries as
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  does, and the difference from the target (D101).
  [`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
  draws the shares over time with the targets, a panel per state, for
  the base case or for a calibration at its start and at the calibrated
  values.
- [`pex_compare_versions()`](https://pexeasy.ipen.page/reference/pex_compare_versions.md)
  puts two versions’ results side by side (each strategy’s costs, QALYs
  and net benefit, and the changes); the app’s Changes card keeps
  versions under names, compares the current model with one (inputs and
  results) and goes back to one, which Undo reverses (D307).
- [`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md)
  shows whether a PExEasy PSA has enough samples: the mean incremental
  net monetary benefit of each strategy after each sample, with its 95%
  Monte Carlo interval.
  [`pex_plot_convergence()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws it, and the app’s PSA page and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  show it.
- [`pex_copy_subtree()`](https://pexeasy.ipen.page/reference/pex_copy_subtree.md)
  copies a branch of a decision tree, a node with the nodes below it and
  each strategy’s probabilities and values, under another node; the
  app’s page *3. Tree* has a form to do it (item 105).
- [`pex_cost_benefit()`](https://pexeasy.ipen.page/reference/pex_cost_benefit.md)
  compares each strategy with the comparator in money: the investment in
  the programme’s cost categories, the savings in the others, the health
  gained valued at a value per QALY, the net benefit, the benefit-cost
  ratio, the return on investment and the payback year; the results page
  has a card *Return on investment* (D280).
- [`pex_cycle_matrices()`](https://pexeasy.ipen.page/reference/pex_cycle_matrices.md)
  gives each cycle’s matrix of transitions of a Markov model, as the
  model used it, its trace and each calculation’s value by cycle; a card
  in the app (item 128).
- [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) runs
  an aggregate distributional cost-effectiveness analysis (Asaria et
  al. 2016; Love-Koh et al. 2019; D229): each strategy’s net health
  benefit over the comparator is shared among groups of the population,
  from the worst off to the best off, as the QALYs its patients gain
  less the QALYs its extra costs would have bought elsewhere, and the
  groups’ lifetime health before and after gives its effect on health
  inequality (the gap, the slope index of inequality, the Atkinson and
  Kolm indices) and its net health benefit weighted for equity.
  [`pex_dcea_england()`](https://pexeasy.ipen.page/reference/pex_dcea_england.md)
  gives England’s population by deprivation fifth, with its
  quality-adjusted life expectancy and its shares of the health lost
  when the NHS spends more, and
  [`pex_plot_dcea()`](https://pexeasy.ipen.page/reference/pex_plot_dcea.md)
  draws the equity-efficiency impact plane. The app’s Results page has a
  card *Who gains and who loses*.
- [`pex_dcea_groups()`](https://pexeasy.ipen.page/reference/pex_dcea_groups.md)
  builds the groups of a distributional analysis for any of the 237
  countries’ life tables: each group’s quality-adjusted life expectancy
  from the life table with its mortality ratio and the utilities by age
  with its utility ratio; the app’s distributional card can fill its
  groups this way (D283).
- [`pex_dcea_psa()`](https://pexeasy.ipen.page/reference/pex_dcea_psa.md)
  repeats the distributional analysis over the samples of a
  probabilistic analysis: the means and 95% intervals of the net health
  benefit, of the change in equally distributed health and of the
  reduction in inequality, and the share of samples in each quadrant of
  the equity-efficiency plane; the app’s distributional card shows them
  when a PSA has run (D285).
- [`pex_decision_rules()`](https://pexeasy.ipen.page/reference/pex_decision_rules.md)
  ranks a tree’s strategies by the worst outcome on any path (maximin),
  the best (maximax), the largest regret (minimax regret) and, with a
  risk tolerance, the certainty equivalent of an exponential utility;
  the app’s tree page has a Decision rules card (item 184).
- [`pex_describe_data()`](https://pexeasy.ipen.page/reference/pex_describe_data.md)
  summarises each column of a table and the correlations of its columns
  of numbers, and
  [`pex_test_data()`](https://pexeasy.ipen.page/reference/pex_test_data.md)
  runs a standard test of one or two columns, chosen from their types
  with `test = "auto"`: t-tests, rank-sum, analysis of variance,
  Kruskal-Wallis, chi-squared, Fisher, Pearson, Spearman and
  Shapiro-Wilk (item 228).
- [`pex_diagnostic_tree()`](https://pexeasy.ipen.page/reference/pex_diagnostic_tree.md)
  builds a decision tree of diagnostic test strategies from each test’s
  sensitivity, specificity and cost and the prevalence: one test or
  several in a row that confirm positives (`rule = "all"`) or believe
  any positive (`"any"`), ending in true and false positives and
  negatives with their costs and QALYs, every number a parameter; the
  start page has a dialogue *Build diagnostic test strategies*, and the
  tree can start a Markov model with
  [`pex_join_tree()`](https://pexeasy.ipen.page/reference/pex_join_tree.md)
  (D290).
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  draws the state-transition diagram of a PExEasy model as SVG,
  labelling the states in which the time spent is tracked. For a
  patient-level simulation it draws the events of a strategy instead:
  the start, each event and the end, with an arrow for each event that
  the start or another event schedules, changes the time of or removes,
  dashed when every reaction it stands for has a condition, an arrow
  labelled “next in the queue” from an event that releases a resource to
  the event the release gives the next patient waiting for it, and hover
  texts with the reactions and the items each event sets. The app shows
  it on *7. Reactions and outcomes*, with a table of what the start and
  each event change, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  after the reactions.
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  draws larger text (state and event names at 15 pixels, arrow labels at
  13, at the image’s natural size) in larger boxes, and gives the image
  a `width` and a `height`, its natural size; arrow labels are cut after
  18 characters rather than 20, with the full text on hover as before.
  The image widens for names and loop labels wider than their boxes,
  such as names in Chinese or Japanese, and arcs that span four boxes no
  longer reach into the row below or above. The app shows a diagram
  between 80% and 125% of its natural size and scrolls sideways in a
  narrower window, rather than shrinking the text further. Arrowheads
  are triangles drawn with each arrow, no longer markers shared by id,
  so the app’s event diagram keeps its arrowheads after the state
  diagram has been shown (D96).
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  also draws a decision tree, one strategy at a time, from left to right
  (D119): a square for the decision, a circle for each chance node and a
  triangle for each end node, each branch with the name of the node it
  leads to and the formula of its probability, grey and dashed where the
  probability is missing or 0. Hovering over a node shows its
  description and its values in the strategy.
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  takes `values = TRUE`, which writes each node of a decision tree’s
  diagram with its expected cost and QALYs; page *3. Tree* has a box for
  it (D270).
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  gains `interactive`, which marks each state and arrow of a Markov
  model’s diagram with its name; in the app, the model can be drawn with
  the mouse on 6. Transitions: a click on an arrow opens its probability
  (in this strategy or every one), a click on a state and then on
  another draws an arrow between them, and *Add a state* adds one; the
  tables still do the same from the keyboard (D312).
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  collapses the branches of chosen nodes of a tree (`collapse`), hides
  branches with probability 0 (`reduce`) and writes descriptions on the
  branches (`labels = "description"`), where
  [name](https://github.com/christopherkenny/name) shows a parameter’s
  value; the app’s tree diagram has the same options (item 186).
- `pex_diagram_svg(shares =)` writes each state’s share of the cohort
  under its name and fills its box from the bottom (item 196).
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  writes under each event of a simulation the items its reactions set,
  `rules = TRUE` (item 243).
- [`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md)
  makes a parameter’s distribution from what a source reports: its value
  and standard error, a mean and standard deviation, an estimate with
  its confidence interval, a median and quartiles, events out of a
  number of people or in a time at risk, or a minimum, most likely value
  and maximum (D256). It gives the distribution in PExEasy’s terms with
  its mean, standard deviation and the quantiles the PSA draws;
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws it from
  the PSA’s own quantiles, with the middle 95% shaded, and
  [`pex_set_distribution()`](https://pexeasy.ipen.page/reference/pex_set_distribution.md)
  gives it to a parameter. The app’s parameters page has a card
  *Distribution calculator* that draws it as the numbers are entered and
  applies it to the parameter chosen.
- [`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md)
  takes a `prior`, a beta or gamma distribution it made, and updates it
  with new data: events out of a number of people give Beta(a + events,
  b + n - events), events in a time at risk Gamma(k + events, r + time)
  (D259). The app’s *Distribution calculator* has the choice “The
  parameter’s distribution updated with new data”.
- [`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md)
  takes sample data (`data`): the distribution of their mean with the
  standard error sd / sqrt(n); in the app’s distribution calculator,
  “Sample data” also shows the families fitted to the values with
  formulas for a simulation’s draws (item 121).
- [`pex_drug_cost()`](https://pexeasy.ipen.page/reference/pex_drug_cost.md)
  gives a drug’s cost per administration and per cycle from its dosing:
  a dose per kilogram, per square metre or flat over the spread of the
  patients’ sizes, the cheapest vials that hold each dose with the rest
  wasted (or vial sharing), dose intensity, the doses per cycle and the
  cost of each administration; the app’s parameters page has a card
  *Drug cost from dosing* that adds the cost per cycle as a parameter
  (D274).
- [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md),
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  and
  [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md)
  run one-way sensitivity analyses of PExEasy models and summarise them
  for tornado diagrams.
- [`pex_ecea()`](https://pexeasy.ipen.page/reference/pex_ecea.md) gives
  an extended cost-effectiveness analysis by income group: the health
  gained, the out-of-pocket spending averted and the cases of
  catastrophic health spending averted when the share of costs paid out
  of pocket changes with the strategy, with incomes spread log-normally
  within groups if asked; the results page has a card for it (D284).
- [`pex_elicit()`](https://pexeasy.ipen.page/reference/pex_elicit.md)
  pools experts’ judgements into a distribution for the PSA, as the
  Sheffield Elicitation Framework does: each expert’s percentiles (or
  chips in bins) are fitted with a normal, lognormal, beta or gamma
  distribution, the experts are pooled with equal or given weights, and
  one distribution is fitted to the pool;
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) shows each
  expert, the pool and the fit (D260). The app’s *Distribution
  calculator* takes one line per expert under “Experts’ judgements,
  pooled”.
- [`pex_eligible()`](https://pexeasy.ipen.page/reference/pex_eligible.md)
  gives the people eligible for a budget impact in each year from a
  population, the fractions of it that are eligible (such as the
  prevalence, the share diagnosed and the share treated) and its yearly
  growth; the app’s dialogue *Fill from market shares* fills the
  eligible people from it (D268).
- [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) weighs
  the value of a study against its cost (D107): the expected net benefit
  of sampling (ENBS) of each size estimated by
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) is the
  population EVSI minus the study’s cost, a setup cost plus a cost per
  person in the study (in both groups of a trial), as in voi’s `enbs()`.
  It gives the size with the highest ENBS and the smallest and largest
  sizes whose ENBS is within 5% of it, and says when no size is worth
  its cost;
  [`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the population EVSI, the cost and the ENBS against the size.
  Each number agrees exactly with voi’s (see the validation article).
- [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) gains
  `setup_cost_range` and `cost_per_person_range`, the 95% intervals of
  uncertain costs (D109): each cost is then taken as normal, with a
  standard deviation of its interval’s width over 2 x 1.96, and the
  result adds the standard deviations of each size’s cost and ENBS
  (which adds the population EVSI’s standard error, where there is one)
  and the probability that a study of that size is worth its cost, as
  voi’s `enbs()` works them out (they agree exactly; see the validation
  article). Its print gives the intervals and the probability for the
  best size, a probability near 1 or 0 shown as “\>99%” or “\<1%”, and
  [`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws bands 1.96 standard deviations either side of the cost and of
  the ENBS. Known costs give the same results as before.
- [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md)
  smooths the ENBS over the sizes with `smooth = TRUE` (D213), as voi’s
  `enbs(smooth = TRUE)` does: a penalised cubic regression spline of the
  ENBS on the logarithm of the size gives the best whole number of
  people between the sizes estimated, and the sizes near it, through the
  noise of the EVSI’s estimates. Its print, plot, report and methods
  show the smoothed ENBS, and the app’s *Net benefit of a study* card
  has a box to smooth it.
- [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) also
  takes an EVSI estimated elsewhere (D221), such as by voi’s `evsi()`
  with moment matching or importance sampling: a data frame of the sizes
  `n` and the EVSI per person `evsi`, with standard errors `se` if
  known, together with `wtp`, the threshold it was estimated at (voi’s
  column `k` of several thresholds is filtered by it), and `groups`, the
  number of groups of `n` people in the study;
  [`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the result, which
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  do not take as it cannot be checked against their PSA.
- [`pex_eq5d()`](https://pexeasy.ipen.page/reference/pex_eq5d.md) gives
  the utility (index value) of EQ-5D health states such as `"11223"`
  from a value set: the UK’s EQ-5D-3L (Dolan 1997) and England’s
  EQ-5D-5L (Devlin et al. 2018) are built in, and any additive value set
  of another country can be given from its publication; the parameters
  page has a panel *Utilities from EQ-5D answers* (D287).
- [`pex_eq5d()`](https://pexeasy.ipen.page/reference/pex_eq5d.md) takes
  the UK’s EQ-5D-5L value set of 2026 (Rowen et al. 2026) as `"uk_5l"`,
  which NICE’s reference case uses for topics started after 27 August
  2026; the app’s EQ-5D tool lists it too (D394).
- [`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md)
  lists what the start and each event of a patient-level simulation
  change, in the form of WARDEN’s
  [`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md):
  one row per reaction, by event, with the type of change (item, event,
  resource or end), the item, event or resource changed, its formula and
  its condition. Read by WARDEN’s function, the code PExEasy writes for
  WARDEN’s twelve examples has the same rows, apart from removals and
  the release of a resource, which WARDEN’s function does not read.
- [`pex_evic()`](https://pexeasy.ipen.page/reference/pex_evic.md) gives
  the expected value of individualised care: what choosing each
  subgroup’s best strategy instead of one strategy for everyone is worth
  per person, with a subgroup PSA also with perfect information on the
  parameters; a line under the app’s subgroup results (item 127).
- [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) also
  estimates the EVPPI of groups of two to four parameters, such as those
  a single study would measure, by regression on the tensor product of
  the parameters’ splines, the regression voi fits with mgcv’s `te()`,
  written in base R. Groups are saved with a PExEasy model
  (`parameter_groups` in
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)) and
  checked by
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md);
  the app enters them under *Groups of parameters* in the *Value of
  information by parameter* card, the plot draws them in a second
  colour, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  lists them. The app and the report also say when an estimate is one
  the true value cannot have: above the EVPI, or a group’s below that of
  one of its parameters.
- [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) also
  estimates the EVPPI of groups of five or more parameters, by the
  Gaussian process regression of Strong, Oakley and Brennan (2014) with
  the voi package’s model, priors and optimiser, so its results are
  those of voi’s `evppi(method = "gp")`; it factors the matrices instead
  of inverting them, which makes it two to five times as fast. The fit
  uses the first 5,000 samples at most, the default of voi’s `gp()`, and
  such a group needs 512. The groups saved with a model also take five
  or more parameters, up to 100, in the app, the report and the methods
  as in R (D93).
- [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) give
  the standard error of each estimate with `se = TRUE` (D108), as voi’s
  `evppi()` and `evsi()` do: the standard deviation of the estimates
  from 1,000 draws of the regressions’ fitted values from their
  posterior. The draws follow the PSA’s seeded random numbers, so the
  standard errors can be reproduced, and leave the session’s random
  numbers as they were. A standard error shows how precisely the PSA
  samples determine the regression, not how far the estimate may be from
  the true value; a group of five or more parameters, fitted by a
  Gaussian process, has none (`NA`).
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) keeps
  the EVSI’s standard errors, for its population, and prints them. They
  agree with those of voi’s draws on mgcv’s fits within four Monte Carlo
  standard errors (see the validation article).
- [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
  takes `method = "linear"` (a linear regression) or `"binning"` (Strong
  and Oakley’s single-parameter estimate), offered on the app’s EVPPI
  card (item 171), and calculations that do not change over the cycles
  as inputs, as does `pex_psa_drivers(calculations =)` (item 173).
- [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) has
  three more methods, written in base R so that the website runs them
  too: `"mars"` (adaptive regression splines), `"bart"` (Bayesian
  additive regression trees) and `"inla"` (a Gaussian random field
  fitted by the SPDE approach, for large groups of parameters); the app
  offers them on the EVPPI card (item 148).
- [`pex_evppi_curve()`](https://pexeasy.ipen.page/reference/pex_evppi_curve.md)
  estimates the EVPPI of each parameter or group at each threshold of a
  range, with
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) at
  each, and
  [`pex_plot_evppi_curve()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the largest with the EVPI (D246): the value of learning a
  parameter peaks where the decision is most uncertain, and the
  parameters can rank differently at different thresholds; the app’s
  card Value of information by parameter estimates it on a button, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take it (`evppi_curve`).
- [`pex_evppi_nested()`](https://pexeasy.ipen.page/reference/pex_evppi_nested.md)
  estimates the EVPPI by nested Monte Carlo simulation, outer draws of
  the chosen parameters and inner draws of the others, the reference for
  the regression estimates, with a standard error (item 127).
- [`pex_evppi_variance()`](https://pexeasy.ipen.page/reference/pex_evppi_variance.md)
  gives the expected fall in the variance of an output, such as the
  incremental cost, from learning inputs: the value of information for
  an estimate rather than a decision (item 172).
- [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
  estimates the expected value of sample information (EVSI) of a study
  of a PExEasy model’s parameters for several numbers of people (D106):
  a study counting the people with an event (`"binary"`), a trial of two
  groups (`"trial_binary"`) or normal observations with a known standard
  deviation (`"normal_known"`), voi’s built-in designs. It uses the
  regression method of Strong, Oakley, Brennan and Breeze (2015) on the
  PSA samples, the default of voi’s `evsi()`, with the EVPPI’s
  regressions and no new runs of the model, and the study’s data follow
  the PSA’s seeded random numbers, so results can be reproduced. The
  result carries the EVPPI of the study’s parameters, which the EVSI
  approaches as the study grows, and
  [`pex_plot_evsi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws the EVSI against the number of people with the EVPPI as a
  reference line. With too few samples, the estimates for a small study
  of a rare event can be far too high; the help page says how to
  recognise them.
- [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) has
  three more study designs (D247): `"trial_normal"`, the means of a
  measurement in two groups; `"poisson"`, the number of events at a
  yearly rate among people followed for `followup` years each; and
  `"gamma_known"`, the mean of costs or other positive measurements with
  a known standard deviation. The app’s *Value of a study* card, the
  report and the methods describe them, and the R script writes the
  EVPPI, its curve over the thresholds and a study of the first
  probability.
- [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) values
  studies of a survival endpoint: `design = "survival"` for the event
  rate of people followed for `followup` years, and `"trial_survival"`
  for the hazard ratio of a two-group trial, with `rate`, the comparator
  group’s event rate per year; the app’s study card offers both (D296).
- [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) has
  three more methods (`method`): importance sampling (Menzies), the
  Gaussian approximation (Jalal and Alarid-Escudero, designs of one
  parameter) and moment matching (Heath and others, which runs the model
  again with posteriors drawn by sampling-importance-resampling); a
  choice in the app’s value of a study (item 142).
- [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) takes
  a study of one’s own design, a function of the PSA’s samples and the
  study’s size that simulates the summary of its data, its EVSI
  estimated by regression (item 233).
- `pex_example("cancer_sim")`’s PSA draws each survival curve’s
  coefficients, as the paper on hesim does: the log shapes and log
  scales log-normal and the effects normal, correlated by the covariance
  matrices of flexsurv’s fits to hesim’s data, with
  [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md);
  the base case is unchanged (D252).
- [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)
  returns thirty PExEasy models, each with a few illustrative scenarios,
  which the app lists by type, and each example’s help says where it
  comes from: the published study, where there is one, then the package
  whose documentation we took it from (D174). Markov models: the
  prosthetic heart valve of Sonnenberg and Beck (1993)
  (`"heart_valve"`), HIV combination therapy (`"hiv"`), total hip
  replacement, whose PSA draws the coefficients of its revision
  regression from their published multivariate normal distribution
  (`"thr"`), knee replacement with computer-assisted surgery after Dong
  and Buxton (2006), with the probabilities, utilities and costs of
  rdecision’s vignette (`"tkr"`), the Sick-Sicker model
  (`"sick_sicker"`) a Sick-Sicker model in which the risk of becoming
  Sicker grows with the time spent Sick (`"sick_sicker_time"`) and a
  template of a vaccine whose protection halves every few years, with
  made-up values (`"vaccination"`, D210). A partitioned survival model
  of a new cancer drug with Weibull curves of progression-free and
  overall survival (`"cancer_psm"`). Decision trees, from rdecision’s
  vignettes: a diet or an exercise programme, with two scenarios of its
  probabilities (`"diet_tree"`), a migraine attack treated with
  sumatriptan or caffeine/ergotamine after Evans et al. (1997), as in
  Briggs et al. (2006) (`"migraine_tree"`), and Tegaderm dressings for
  catheters after Jenks et al. (2016), with one-way ranges
  (`"tegaderm_tree"`); and a template of a one-off screening test, with
  made-up values (`"screening_tree"`, D210). Patient-level simulations:
  the Sick-Sicker-Dead model (`"ssd_sim"`); the Sick-Sicker
  microsimulation of Krijkamp et al. (2018), each year’s state drawn
  from a row of the transition matrix, whose results agree with the
  tutorial’s cohort model (`"sick_sicker_microsim"`); a Markov model run
  as a simulation, which counts each cycle’s costs and QALYs back to the
  previous event (`pex_settings(accumulate = "backward")`), as each
  cycle event sets those of the cycle that has just ended, where
  WARDEN’s article, counting forward, counted the starting cohort twice
  and left out the last cycle (4.90 instead of 4.00 undiscounted QALYs
  without the intervention; D45) (`"markov_sim"`); the hip replacement
  model patient by patient in continuous time, after hesim’s vignette
  (`"thr_sim"`); the oncology example of Incerti and Jansen (2021), the
  paper on hesim, with stable disease, progression and death, Weibull
  curves fitted to hesim’s data, a clock that restarts at progression
  and a second line that costs more in its first 3 months, whose results
  agree with hesim’s (`"cancer_sim"`, D175); exacerbations that recur at
  each patient’s own rate, drawn from a gamma distribution, and may be
  fatal, in which both strategies use each patient’s draws and whose
  results agree with their exact expected values (`"exacerbations"`,
  D131); early breast cancer, with first events that depend on the
  patient and adverse events that bring death forward (`"ebc_sim"`); a
  trial’s patients, whose sex and age it reads from the patient data
  (`"ipd_sim"`); the colon cancer model of Degeling et al. (2025),
  converted one to one from its first version (`"colon_sim"`) and
  reworked with costs per cycle and a PSA in which its items draw the
  inputs, including the coefficients of two fitted survival curves
  (`"colon_cycles_sim"`); the Scottish cardiovascular disease model of
  Lin and Briggs (2026), whose costs and utilities follow restricted
  cubic splines of the time and the age (`"scotcvd_sim"`); rates that
  change over time, with a yearly event (`"cycles_sim"`) and without it
  (`"no_cycles_sim"`); one-way ranges and scenarios (`"ranges_sim"`);
  random number streams and a luck adjustment (`"ssd_streams_sim"`);
  early breast cancer with utilities, costs and coefficients of the
  times to events that its items draw in each PSA sample
  (`"ebc_psa_sim"`); and the Sick-Sicker-Dead model in which the
  patients of each strategy share 650 beds, so that a patient who
  becomes sicker when no bed is free queues for one and dies sooner
  (`"beds_sim"`). The thirteen examples from WARDEN’s articles give
  exactly the results of the articles’ own code, and their earlier names
  (`"warden_ssd"` and the others) still work.
- `pex_example("tegaderm_tree")` has PSA distributions: those of Jenks
  et al.’s Table 4 as rdecision’s vignette gives them, with the two
  hazard ratios log-normal about the paper’s estimate as their median,
  so that its PSA, CEAC and value of information run (D251).
- `pex_example("chronic_sim")` is a template of a patient-level
  simulation with illustrative numbers, built as *Build a model step by
  step* builds one (age, a share of smokers, a recurring stay in
  hospital, death from other causes and ranges for the PSA), and *Start
  a new model* offers it among its templates (D243).
- `pex_example("tkr")`, the knee replacement model of Dong and Buxton,
  draws each row of its monthly transition matrix from a Dirichlet group
  (D183, D242), whose counts are 1,000 times the probabilities, in place
  of gamma counts divided by their total, the same distribution; its
  base case is unchanged.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  no longer says that a probability of a Dirichlet group changes no
  result when another member of its group is used, such as the rest of a
  row whose transition is the complement `C`.
- [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)
  has `"lines_psm"`, the partitioned survival model of hesim’s vignette:
  three strategies for a cancer treated in two lines, four states from
  three Weibull curves that depend on age, sex and strategy, and the
  vignette’s three patients as subgroups. It gives hesim’s results, and
  its probabilistic analysis draws the curves’ coefficients with their
  correlations (D333).
- [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)
  has `"cancer_severity"`: the illustrative cancer model with the
  analysis settings that NICE’s severity weight and a distributional
  analysis need (the general population’s QALYs of a UK cohort aged 65,
  half men, and 2,000 patients a year). The weight of 1.2 brings the new
  drug’s ICER under the threshold (D334).
- `pex_example("clinic_sim")` is an operations example: patients
  arriving at a clinic wait for its doctors, some leave unseen, and
  nurse triage is compared with usual care, with a scenario of four
  doctors (item 205).
- [`pex_exercises()`](https://pexeasy.ipen.page/reference/pex_exercises.md),
  [`pex_exercise()`](https://pexeasy.ipen.page/reference/pex_exercises.md)
  and
  [`pex_check_step()`](https://pexeasy.ipen.page/reference/pex_exercises.md)
  give guided exercises for courses: each step has a declared check (a
  setting, rows that must exist, a parameter’s value, a model that runs,
  or a number that must match a result within 1%), so an exercise file
  from a teacher never runs code; three exercises come with PExEasy, and
  the app’s Start page has *Exercises for courses*, which opens an
  exercise’s example and checks it step by step (D310).
- [`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md)
  gives the expected loss curves of a PExEasy PSA (Alarid-Escudero et
  al. 2019): the net monetary benefit given up on average by choosing
  each strategy rather than the best one in each sample, whose lowest
  value at each threshold is the EVPI, per person or for everyone the
  decision affects.
  [`pex_plot_expected_loss()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws them, on a log scale by default, and the app’s PSA page and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  show them.
- [`pex_export_curves()`](https://pexeasy.ipen.page/reference/pex_export_curves.md)
  writes a curve’s survival at chosen times with draws of its
  parameters, as a table, a CSV file or a workbook for a model built
  elsewhere (item 161).
- [`pex_fill_template()`](https://pexeasy.ipen.page/reference/pex_fill_template.md)
  fills text of one’s own with the results through placeholders such as
  `{icer:Strategy}` and `{param:name}`; the app’s Save and export page
  has a card for it (item 202).
- [`pex_fit_competing()`](https://pexeasy.ipen.page/reference/pex_fit_competing.md)
  fits Larson and Dinse’s mixture model for competing risks to data with
  each event’s cause: each cause’s share and a distribution of its
  times, with formulas of each cause’s probability in a cycle among
  those alive, its cumulative incidence and the overall survival,
  parameters that
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  adds to a model, and a plot of the data’s and the fitted cumulative
  incidences (item 226).
- [`pex_fit_copula()`](https://pexeasy.ipen.page/reference/pex_fit_copula.md)
  fits the Gaussian, t, Clayton, Gumbel and Frank copulas to two
  variables by Kendall’s tau and ranks them by AIC (item 227).
- [`pex_fit_distribution()`](https://pexeasy.ipen.page/reference/pex_fit_distribution.md)
  fits the normal, lognormal, gamma and beta distributions to sample
  data by maximum likelihood and compares their AIC, BIC and
  Kolmogorov-Smirnov distances, with a plot of the fits on the data’s
  histogram (item 121).
- [`pex_fit_distribution()`](https://pexeasy.ipen.page/reference/pex_fit_distribution.md)
  takes a data frame of several series, fits each and gives their rank
  correlations, and
  [`pex_set_rank_correlations()`](https://pexeasy.ipen.page/reference/pex_set_rank_correlations.md)
  puts such correlations in a model, so that the PSA keeps the data’s
  dependence (item 168).
- [`pex_fit_estimates()`](https://pexeasy.ipen.page/reference/pex_fit_estimates.md)
  lists the parameters of fitted survival curves with their 95%
  confidence intervals, found on the log scale for parameters that must
  be positive; the app’s fit page shows them under the table of fits
  (item 119).
- [`pex_fit_mlogit()`](https://pexeasy.ipen.page/reference/pex_fit_mlogit.md)
  fits a multinomial logistic regression of the next state on
  characteristics for each starting state, as hesim’s cohort models do,
  and
  [`pex_add_mlogit()`](https://pexeasy.ipen.page/reference/pex_add_mlogit.md)
  writes its transitions into a Markov model with the coefficients’
  covariance for the PSA (item 194).
- [`pex_fit_multistate()`](https://pexeasy.ipen.page/reference/pex_fit_multistate.md)
  fits every move of multi-state data of any structure, in the long form
  of mstate’s `msprep()`, with the clock reset (time in the state, a
  semi-Markov model) or forward (time since the start, with delayed
  entry), and
  [`pex_multistate_model()`](https://pexeasy.ipen.page/reference/pex_multistate_model.md)
  builds the cohort model of the moves of lowest AIC, the ways out of
  each state competing within each cycle; on page 6a, the panel “Fit a
  multi-state model” does both (item 138).
- [`pex_fit_piecewise()`](https://pexeasy.ipen.page/reference/pex_fit_piecewise.md)
  fits a piecewise exponential curve, a constant hazard between chosen
  times, to the data of one group or each group, with gamma
  distributions of the hazards for the PSA, as a curve that
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  adds to a model; with groups it has
  [`pex_ph_test()`](https://pexeasy.ipen.page/reference/pex_ph_test.md)’s
  test. Page *6a. Fit survival curves* has a panel for both (D269).
- [`pex_fit_regression()`](https://pexeasy.ipen.page/reference/pex_fit_regression.md)
  fits linear, logistic and Poisson regressions to patient data by base
  R’s [`glm()`](https://rdrr.io/r/stats/glm.html), and
  [`pex_add_regression()`](https://pexeasy.ipen.page/reference/pex_add_regression.md)
  puts their coefficients into a model as correlated parameters for the
  PSA and their prediction as a calculation, such as a risk equation
  (item 214).
- [`pex_fit_residuals()`](https://pexeasy.ipen.page/reference/pex_fit_residuals.md)
  gives each person’s Cox-Snell residual under each fitted curve, and
  `plot(fits, type = "residuals")` draws their Nelson-Aalen cumulative
  hazard against the line of equality;
  `plot(fits, type = "hazard_ratio")` draws each group’s hazard ratio
  over time from each curve beside the data’s in three intervals. Both
  are plots of the app’s fit page (item 119).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits survival curves to individual patient data by maximum likelihood,
  in base R: the exponential, Weibull, Gompertz, log-logistic,
  lognormal, gamma and generalised gamma distributions, with flexsurv’s
  parameters, optionally with a group column, such as the treatment arm,
  that changes each curve’s location parameter. It lists the curves by
  AIC, with their BIC counting people (as flexsurv’s
  [`BIC()`](https://rdrr.io/r/stats/AIC.html)) and counting events
  (`bic_events`, also in
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)‘s
  statistics and in the app’s table of fits; D75, D143),
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws them
  over the Kaplan-Meier curve of each group, their hazards over the
  data’s (`type = "hazard"`: the shape that carries on beyond the data)
  or the groups’ log cumulative hazards (`type = "cloglog"`: parallel
  lines suggest that the groups can share a curve’s shape), and each
  curve goes into a model with
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md),
  with the standard errors and correlations of its estimates for the
  PSA. Its estimates agree with flexsurv’s within 1e-5 and its standard
  errors within 0.01% (see the validation article). The standard errors
  come from a numerical Hessian whose steps keep the log-likelihood’s
  rounding errors out of their first 7 digits on every platform, Macs
  with Apple processors included (D75).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  also fits mixture and non-mixture cure models with the logistic link,
  in base R, with `cure = "mixture"` or `cure = "non_mixture"` (D111): a
  group then changes each curve’s cure fraction as well as its location
  parameter, and each curve’s new element `cure_fraction` gives the cure
  fraction of each group with its 95% interval, which
  [`print()`](https://rdrr.io/r/base/print.html) shows. A fit whose
  likelihood keeps rising as a cure fraction falls towards 0, so that
  its best values have a cure fraction below 0.0001, is listed as not
  converged, with the group named. The parameters and formulas are those
  that
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  gives for the same model fitted with flexsurvcure, whose estimates,
  standard errors and log-likelihoods they match (see the validation
  article).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  also fits Royston-Parmar spline curves in base R, with `distributions`
  such as `"spline_2"`, `"spline_odds_2"` or `"spline_normal_2"`: a
  natural cubic spline of log time with 1 to 5 internal knots, placed as
  flexsurvspline places them, is the log cumulative hazard, the log
  cumulative odds or the probit of the event (D112). A group has a
  coefficient on `gamma0`, as in `flexsurvspline()`, and the parameters
  and formulas are those that
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  gives for the same model fitted with `flexsurvspline()`, whose knots,
  estimates, standard errors and log-likelihoods they match (see the
  validation article). A spline that rises between events at its best
  values, so that it is not a survival curve, or whose knots coincide is
  listed as not converged. The default is still the seven distributions.
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  refuses a group column named `survival`, `probability` or
  `cure_fraction`, the names of the columns that hold the formulas, and,
  in a cure model, one named `estimate`, `lower` or `upper`, the names
  of the columns that hold the cure fractions (D111).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)’s
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) with
  `type = "hazard"` and `smooth = TRUE` draws the data’s hazard smoothed
  with a kernel instead of in steps: the Nelson-Aalen estimate’s
  increments smoothed with the Epanechnikov kernel, with boundary
  kernels near time 0 and the last time so that the hazard does not fall
  towards them, to the last time at which 10 people are at risk;
  `bandwidth` sets the kernel’s half-width. The app’s page *6a. Fit
  survival curves* offers it as the plot *Hazard, data smoothed* (D216).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)’s
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) with
  `type = "cloglog"` and `fitted = TRUE` draws a panel per group with
  each fitted curve’s cumulative hazard over the Kaplan-Meier curve’s,
  to `max_time`, both axes on log scales: a Weibull curve is a straight
  line, and a curve whose line follows the data’s suits them. The app’s
  page *6a. Fit survival curves* offers it as the plot *Log cumulative
  hazard, with the curves* (D218).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)’s
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) writes the
  number of people at risk at each time on the axis under each group’s
  Kaplan-Meier curve, as survival figures usually show it;
  `at_risk = FALSE` leaves it out, and the app’s page *6a. Fit survival
  curves* shows it (D211).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  adjusts for patient characteristics: `covariates` names columns such
  as age or sex, as covariates on the location parameter (flexsurv’s
  default), for every distribution, spline and cure model; the curves’
  formulas take the covariates’ means or the values in `at`, and the
  coefficients become parameters that a simulation can use; page 6a has
  a covariates choice (D300).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  takes survival known from outside the trial in `external` (a
  registry’s survival at 10 years, or an expert’s range as a mean and
  standard error): each parametric fit and cure model is kept near it by
  a normal term in its likelihood, the reported log-likelihood and AIC
  staying those of the data; page 6a has a box for it (D301).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits relative survival: `background` names a column of each person’s
  general-population hazard at their time, and every parametric fit and
  cure model then estimates the excess hazard on top of it, as
  flexsurv’s `bhazard` does; the curves are marked as relative survival,
  to combine with the population’s survival in the model; page 6a has a
  background-hazard column choice (D302).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  has `standardize = TRUE`: with covariates, each group’s curve is the
  mean of the curves of every person’s covariates in the data (a
  standardised, or marginal, curve), as
  `pex_survival_fit(standardize =)` gives it for flexsurv fits, rather
  than the curve at average covariates (L42).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  places the internal knots of spline curves at chosen times with the
  new argument `knots` (the app’s *Knots at times*), in place of
  flexsurvspline’s quantiles of the log event times (item 134).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  takes case weights (`weights`), such as weights from matching, with
  robust (sandwich) standard errors (`robust`), and delayed entry
  (`entry`), each person counted from their entry time; the Kaplan-Meier
  curves and the data’s hazards in its plots are weighted and counted
  from entry too, and page 6a has both columns (item 122).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits the generalised F distribution (`"genf"`, when named), with
  [`surv_genf()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and [`tp_genf()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  in formulas and `pgenf()`, `qgenf()` and `rgenf()` in simulation
  formulas, all as flexsurv’s; where its likelihood rises without end as
  P falls to 0, the fit says to use the generalised gamma (item 141).
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits more kinds of curves, each as flexsurv or flexsurvcure fits it:
  with `on_shape`, the group or covariates also act on each curve’s
  shape (the shape, `sdlog` or `sigma`), so that a group’s hazard ratio
  can change over time (E19); cure models take the probit or log-log
  `link` and `cure_covariates` on the cure fraction (E16); `fixed` holds
  a parameter, the cure fraction or a coefficient at a value, and
  `start` gives starting values (E24); and `time_upper` fits events seen
  only between two visits as interval-censored (E21). Page 6a has the
  link, the covariates on the cure fraction, a box for the groups’
  effect on the shape and the upper time column.
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits poly-Weibull curves, `"polyweibull"`, two Weibull hazards added
  so that the hazard can fall and then rise, with the formula functions
  [`tp_polyweibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`surv_polyweibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  (item 209); distributions of one’s own from
  [`pex_survival_distribution()`](https://pexeasy.ipen.page/reference/pex_survival_distribution.md),
  given by a cumulative hazard formula (item 210); right-truncated data
  with `truncation` (item 211); and Bayesian fits with `bayes`, an
  adaptive Metropolis sampler with normal priors whose posterior medians
  are the curve’s values and whose draws become a set of samples for the
  PSA, with the DIC, R-hat and effective sample sizes (item 147).
- [`pex_forecast()`](https://pexeasy.ipen.page/reference/pex_forecast.md)
  projects a population or an uptake share from past years by a straight
  line, constant growth or a logistic curve, with prediction intervals,
  for the budget impact (item 193).
- [`pex_forecast()`](https://pexeasy.ipen.page/reference/pex_forecast.md)
  forecasts by Holt’s exponential smoothing (`"smoothing"`) and by a
  trend with ARIMA errors (`"arima"`), on the natural, log or logit
  scale (item 229).
- [`pex_formula_over_time()`](https://pexeasy.ipen.page/reference/pex_formula_over_time.md)
  and
  [`pex_plot_formula()`](https://pexeasy.ipen.page/reference/pex_formula_over_time.md)
  compute and draw a formula of a Markov or partitioned survival model
  in each cycle, with every parameter at its base value, such as a
  transition probability that changes with time or a calculation; the
  app’s *Build \> 8. Check* has the same as *A formula over time*, where
  a calculation can be picked from a list (item 112).
- [`pex_formula_parts()`](https://pexeasy.ipen.page/reference/pex_formula_parts.md)
  computes every part of a formula at a chosen cycle, also under the
  app’s formula over time, to find which part gives an unexpected value
  (item 244).
- [`pex_from_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
  and
  [`pex_to_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
  share PExEasy models as links to the web version: the link holds the
  whole model, compressed, after `#model=`, a part of the address that
  browsers do not send to the web host, so the model is stored only in
  the link. In the web version, *Share as a link* on the *Save and
  export* page creates a link to the current model and copies it, and
  opening a link opens its model, checked as a model file is. With each
  link, before it can be copied, the app says that anyone who has the
  link can open the model, with any patient data, that a link has no
  password and does not expire, and that it stays in browser histories
  and in the emails and chats it is sent in (D73).
- [`pex_from_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md),
  [`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  and
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  refuse a model whose JSON is nested more than 50 levels deep outside
  its strings, with a plain message before it is read, where text nested
  thousands of levels deep, which a crafted file or link can be, stopped
  R with an error about its stack; a model nests a handful.
- [`pex_from_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md),
  and the web version given a link, open nothing from a link whose model
  would unpack to more than 5 MB, or to more than the link says, and
  read no further: a crafted link of 50,000 characters could otherwise
  unpack to gigabytes, while a model’s link unpacks to far less.
- [`pex_general_survival()`](https://pexeasy.ipen.page/reference/pex_general_survival.md)
  gives the survival and hazard of a country’s general population from
  an age and a share of men, and
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) of fitted
  curves draws it with `general =`, as does page 6a (item 160).
- [`pex_hazard_table()`](https://pexeasy.ipen.page/reference/pex_hazard_table.md)
  turns a survival table into each interval’s hazard, raw or smoothed
  (item 164).
- [`pex_headroom()`](https://pexeasy.ipen.page/reference/pex_headroom.md)
  gives a strategy’s value-based price as the model has it and its
  headroom, the highest price that could ever be cost-effective, with
  some parameters at their best values (such as a hazard ratio of 0),
  for early health technology assessment; the app’s results have a card
  *Headroom* (D265).
- [`pex_health_displaced()`](https://pexeasy.ipen.page/reference/pex_health_displaced.md)
  gives the health a budget impact displaces elsewhere (each year’s net
  budget impact divided by a cost per QALY, by default the willingness
  to pay), the QALYs the new mix gains and the net health effect, and
  says whether NICE’s budget impact test of 20 million pounds in the
  first three years is met; the report’s budget impact and the app’s
  budget card show it (D267).
- [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)
  gives the results of a PExEasy model for every time horizon from one
  cycle to the model’s, exactly as a run with that horizon would, from
  one run: the costs, QALYs and life years of each strategy, the
  incremental results against the comparator and the strategy with the
  highest net monetary benefit.
  [`pex_plot_horizon()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws them, and the app’s Results page and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  say from which horizon a strategy pays off.
- [`pex_hta_presets()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)
  has the HM Treasury Green Book (2026) for UK public sector appraisal:
  3% for years 1 to 30, 2.5% to year 75 and 2.25% after, with health
  effects whose value rises 2% a year; the columns `after_years`,
  `after_costs` and `after_effects` are lists of each body’s changes
  (D261).
- [`pex_hta_presets()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)
  and
  [`pex_apply_preset()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)
  know nine more reference cases, each with the document its values come
  from: HIQA (Ireland), HTAIn (India), HITAP (Thailand), Conitec
  (Brazil), HIRA (South Korea), NOMA (Norway, with rates that fall after
  40 and 75 years), KCE (Belgium), AOTMiT (Poland) and IETS (Colombia)
  (D328).
- [`pex_hta_presets()`](https://pexeasy.ipen.page/reference/pex_hta_presets.md)
  follows the documents checked on 31 December 2026: C2H’s (Japan’s)
  reference case varies the discount rate from 0% to 4% in its
  scenarios, as its 2026 guideline asks, and TLV’s (Sweden’s) cites its
  guidelines of 2026 (D395).
- [`pex_hybrid()`](https://pexeasy.ipen.page/reference/pex_hybrid.md)
  runs a cohort model for some years and then a simulation of those
  still alive, each patient starting in a state drawn from the cohort’s
  shares, and adds the two parts’ results;
  [`pex_hybrid_example_sim()`](https://pexeasy.ipen.page/reference/pex_hybrid_example_sim.md)
  is its example (item 247).
- [`pex_implementation()`](https://pexeasy.ipen.page/reference/pex_implementation.md)
  gives the value of perfect implementation: the net monetary benefit of
  the strategy best on average minus that of the strategies in today’s
  shares, for a person or a population, beside the expected value of
  perfect information when given a probabilistic analysis; the app’s
  results have a card *Value of implementation* (D266).
- [`pex_import_inputs()`](https://pexeasy.ipen.page/reference/pex_import_inputs.md)
  copies chosen parameters, calculations and tables of another model
  into a model, replacing those of the same names; in the app, *Import
  inputs from another model* on the parameters page takes them from a
  file or from a template or version kept in the browser (item 130).
- [`pex_inflate()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  gives costs of one year in the prices of another, by the World Bank’s
  GDP deflator or consumer price index of 216 economies from 1990 or by
  your own index, such as the NHS cost inflation index (D228).
  [`pex_convert_currency()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  gives costs of one country in the currency and prices of another, as
  the CCEMG-EPPI-Centre cost converter does: first by the price index of
  the costs’ own country, then by the purchasing power parities (or
  exchange rates) of the year wanted.
  [`pex_price_index()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  and
  [`pex_price_index_countries()`](https://pexeasy.ipen.page/reference/pex_inflate.md)
  give the figures, the World Bank’s World Development Indicators (CC BY
  4.0). In the app, *A cost from another year or country* on the
  Parameters page converts a cost parameter’s value, standard error and
  ranges and says so in its description.
- [`pex_input_map()`](https://pexeasy.ipen.page/reference/pex_input_map.md)
  maps each parameter, calculation and lookup table to the formulas that
  use it, directly or through the calculations named in `via`, and lists
  the inputs that no formula uses; the app’s parameters page has a panel
  *Where each input is used* (D271).
- [`pex_insert_node()`](https://pexeasy.ipen.page/reference/pex_insert_node.md)
  puts a new node between a node and its branches, which keep their
  values; an *Insert* form on the app’s tree page (item 132).
- [`pex_ipcw()`](https://pexeasy.ipen.page/reference/pex_ipcw.md)
  adjusts for treatment switching by inverse probability of censoring
  weights (NICE DSU TSD 16): control patients are censored when they
  switch and the others weighted by a logistic regression of switching
  on time, their characteristics at the start and those measured during
  follow-up, with switching at the moment of becoming eligible (such as
  at progression) modelled apart; it gives the hazard ratio of the
  experimental arm against the control arm without switching, from a
  weighted Cox model with a robust interval, and the weighted data for
  fitting the curve without switching (L44).
- [`pex_ipd_accuracy()`](https://pexeasy.ipen.page/reference/pex_ipd_accuracy.md)
  checks patient data rebuilt from a published curve: the largest, mean
  and root mean square differences between the rebuilt Kaplan-Meier
  curve and the points read off, both medians, the numbers at risk and
  the events, with [`print()`](https://rdrr.io/r/base/print.html) and
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods; the
  app’s table of rebuilt curves shows the largest gap and the medians
  (item 120).
- [`pex_join_simulations()`](https://pexeasy.ipen.page/reference/pex_join_simulations.md)
  joins two simulations into one, such as two diseases a patient has at
  once: each one’s names take a prefix, an event that ends either ends
  the patient, costs add up and utilities multiply (item 223).
- [`pex_join_tree()`](https://pexeasy.ipen.page/reference/pex_join_tree.md)
  starts a Markov model from a decision tree: each end node of the tree
  starts people in a state, the starting shares and the tree’s costs and
  QALYs are written as formulas of the tree’s parameters (which join the
  model’s), so the analyses vary the tree too; the health states page
  has a panel that reads a tree’s file (D288).
- [`pex_km_tail()`](https://pexeasy.ipen.page/reference/pex_km_tail.md)
  joins the Kaplan-Meier curve of the data a curve was fitted to with
  the fitted curve at a chosen time (D184): the observed curve during
  follow-up and the fitted curve after it, scaled to meet it, as many
  submissions to NICE do (NICE DSU TSD 14). The Kaplan-Meier curve of
  each group becomes a lookup table, which
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  now adds to the model with the curve’s parameters, and the curve’s
  formulas for partitioned survival curves and Markov transitions follow
  the table before that time and the fitted curve from it on (in the
  cycle that crosses it, both). It takes curves from
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md),
  which keep their data, or one curve with its patient data, and refuses
  a time beyond a group’s follow-up or after its Kaplan-Meier curve
  reaches 0. In the app, *Add to the model* on page 6a has a box for
  that time.
- `pex_km_tail(fit = "after")` fits the tail again to the data after the
  chosen time only, as many appraisals do: the same distribution,
  groups, unit and cure model, fitted by
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  to the people still at risk then, in the time since then, so that the
  curve after it is the Kaplan-Meier curve’s value there times the
  tail’s survival (D236). Its parameters are named `<name>_tail_...`.
  Page 6a has a box *Fit the tail again to the data after that time
  only* under the Kaplan-Meier time.
- [`pex_lay_summary()`](https://pexeasy.ipen.page/reference/pex_lay_summary.md)
  writes a summary of the results in plain words for patients and the
  public: what was compared, how much longer and better people live on
  average, what it costs the health service, whether it is good value,
  how sure the results are (with a PSA) and what they cannot tell a
  reader; as Markdown, HTML or Word, and on the app’s Save and export
  page (D320).
- [`pex_league_table()`](https://pexeasy.ipen.page/reference/pex_league_table.md)
  ranks programmes along WHO-CHOICE’s expansion path (each step buys the
  programme, or the upgrade among a group’s alternatives, with the
  lowest cost per unit of health gained), marks what a budget buys and
  names the dominated programmes; the app’s Results page has it under
  *Priorities across programmes*, from a pasted table (D315).
- [`pex_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  and
  [`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md)
  take `cause_share`, the share of deaths due to the condition modelled
  (one number or by age), and leave it out of the hazard of death (a
  cause-deleted life table), so that a model’s own states do not count
  those deaths twice; the app’s life table card has a box for it (D286).
- [`pex_lifetime_horizon()`](https://pexeasy.ipen.page/reference/pex_lifetime_horizon.md)
  finds the time horizon at which the share of the cohort alive falls
  below a threshold in every strategy, and sets it with `set = TRUE`
  (item 187).
- [`pex_lifetime_horizon()`](https://pexeasy.ipen.page/reference/pex_lifetime_horizon.md)
  takes a stopping rule of one’s own, `condition`, a formula of the
  shares in the states, the share alive, time and cycle, such as
  `"Dead > 0.99"` (item 220).
- [`pex_mcda()`](https://pexeasy.ipen.page/reference/pex_mcda.md) scores
  options on several criteria with linear value functions and weights,
  ranks them, and gives the range of each weight over which the best
  option stays best; the app’s Results page has it under *Priorities
  across programmes* (D316).
- [`pex_mcmc_diagnostics()`](https://pexeasy.ipen.page/reference/pex_mcmc_diagnostics.md)
  gives the split R-hat and the effective sample size of each parameter
  of a Bayesian curve, an MCMC calibration or any array of chains (item
  216).
- [`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md) finds
  the best policy of a Markov cohort model, a strategy for each state
  and cycle at a willingness-to-pay threshold, as a Markov decision
  process solved by backward induction: its values against each strategy
  followed throughout, the trace under it, and a map of the policy, also
  in the app’s card *Best policy* for Markov models with a download of
  the policy (item 146).
- [`pex_metamodel()`](https://pexeasy.ipen.page/reference/pex_metamodel.md)
  fits each strategy’s net benefit against one or two inputs from the
  PSA, a one-way or two-way analysis without running the model again,
  and [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the
  curves or the best strategy over two inputs (item 174).
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  writes the methods of a PExEasy model as Markdown, with LaTeX
  equations, or as a web page: the type of model and its structure, the
  time horizon, the within-cycle correction and the discounting, the
  equations by which the costs, QALYs and life years of each cycle were
  counted, every input and formula, how each sensitivity analysis it is
  given was run, the base-case results and the references of the methods
  used. Every sentence and equation follows from the model and the
  analyses by fixed rules, so the same model always gives the same text;
  what a model does not record, such as the perspective and the price
  year, is left for the authors to add. The app’s *Save and export* page
  downloads both files with the analyses that are up to date. In a
  table, a formula that holds `|` is written as text in `<code>`, which
  GitHub and pandoc both show without a stray backslash (D84).
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  take a calibration from
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  with the new argument `calibration` (D101): the methods describe the
  parameters, the targets, the measure of fit, the search and its
  result, the report shows the calibrated values, the shares at the
  targets and a plot, and both say whether the base case uses the
  calibrated values. A calibration of another version of the model is
  refused, unless the model differs only in the calibrated values. The
  report also lists a model’s calibration targets and parameters to
  calibrate, and compares the base case with the targets.
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  take the expected value of sample information of one or more studies
  from [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
  with the new argument `evsi`, given with the PSA it was estimated from
  (D106): the report shows each study with its plot, a table of the EVSI
  and its share of the EVPPI, and notes on estimates that true values
  cannot have (below that of a smaller study, or above the EVPPI), and
  the methods give the regression, how each design’s data were simulated
  and a table of the studies. A result estimated from another PSA is
  refused. The app’s PSA tab has a new card *Value of a study* (expert
  view) that estimates the EVSI of a study of one or two parameters for
  the numbers of people given, per person or for the population, and
  passes it to the report and the methods while its PSA is current. Both
  files now write a PSA’s seed in full (100000, not 1e+05).
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  take the net benefit of one or more studies from
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) with
  the new argument `enbs`, given with the PSA its EVSI was estimated
  from and for the same population as their values of information
  (D107): the report shows each study’s costs, its best size and the
  sizes nearly as good, with a plot and a table, and the methods give
  the ENBS equation, how the best size was chosen and a table of the
  studies’ costs, describing each study’s EVSI with those of `evsi`. A
  result estimated from another PSA, for another population or for a
  population of 1 (a value per person) is refused. The app’s PSA tab has
  a new card *Net benefit of a study* (expert view) that weighs the
  study estimated under *Value of a study* against its cost to set up
  and its cost per person, for the population under *Value of
  information*, and passes the result to the report and the methods
  while its PSA is current.
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  take `evppi_se` (D108): with `TRUE`, the report estimates the EVPPIs
  with their standard errors, shown in its table and as lines across the
  bars, and the methods say how they were estimated. The standard errors
  of a study’s EVSI from `pex_evsi(se = TRUE)`, and of its ENBS, come
  with the result given as `evsi` or `enbs`: the report shows them in
  the study’s tables and plots, and the methods describe them with those
  of the EVPPIs, their table of studies saying which have them when only
  some do.
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  say that the EVPPI of a group of parameters was estimated by Gaussian
  process regression only when five or more of its parameters vary in
  the PSA’s samples, as
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
  decides: a group of five or more of which four or fewer vary, such as
  one with a column that a set of samples or a PSA made elsewhere holds
  constant, is regressed on the tensor product of its parameters’
  splines, with a standard error, and the methods now say so.
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  write Word documents (D212): with `format = "docx"`, or a file name
  ending in `.docx`, the report, its short summary and the methods file
  come as a .docx with the same headings, text and tables (header rows
  repeated on each page), the plots and diagrams as images and the
  methods’ equations as formatted text. They need nothing beyond base R,
  so the website writes them too; in the PExEasy app, the *Report* and
  *Methods* cards download them.
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
  take the PSA of every scenario (`psa_scenarios`, from
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md))
  and of every subgroup and their population (`psa_subgroups`, from
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md))
  and a distributional cost-effectiveness analysis (`dcea`, from
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md)), and
  the app passes them when it has run them (D235): the report shows each
  run’s means, net benefits and probabilities of being the most
  cost-effective with their acceptability curves, and each strategy’s
  and group’s health gained and lost with the equity-efficiency impact
  plane; the methods say how they were made, with their references; the
  workbook adds their tables. The full report now ends with the CHEERS
  2022 checklist,
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  describes the verification checks of
  [`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md)
  (`verify`), and the R script writes the calls of the PSA of every
  scenario and subgroup and of the distributional analysis.
- [`pex_microsim()`](https://pexeasy.ipen.page/reference/pex_microsim.md)
  runs a Markov model person by person: each person’s moves are drawn
  from their own state’s transition probabilities and formulas see their
  own time in a state, so risks that change with that time need no
  tunnel states; each strategy’s mean comes with its Monte Carlo
  standard error, and the results page has a card for it (D292).
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)‘s
  parameters have a column `source`, where each value comes from (a
  study, a database or an assumption), shown as *Source* in the app’s
  parameter grid (D234): the report’s and the methods’ tables of
  parameters show it when any parameter has one, the CHEERS checklist
  counts the parameters that have one,
  [`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md)
  lists those without one (it read the descriptions before), the R
  script writes the column when a parameter has a source, and a cost
  converted to other prices or another currency notes the conversion
  there rather than in its description. A source changes no result, so
  the app keeps its analyses while sources are typed. The examples give
  their sources; the templates leave them blank for the user’s own.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md),
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  create and check PExEasy models, including their scenarios and the
  correlations between parameters for the PSA. Formulas are evaluated in
  a restricted environment, and every transition matrix is checked in
  every cycle and PSA sample. Transitions and state values can depend on
  the time spent in the current state (`cycle_in_state`,
  `time_in_state`): the cohort in such a state is then followed by the
  number of cycles spent there, as tunnel states do, over the whole time
  horizon or up to the number of cycles in the states’
  `max_cycle_in_state` column. With `type = "psm"`,
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  creates a partitioned survival model: curves of the share of the
  cohort in each alive state or an earlier one, such as progression-free
  and overall survival, give the shares in the states instead of
  transitions, and a curve above the curve of a later state is lowered
  to it with a warning. A model edited in R works like one built with
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md):
  every function that takes a model reads it as
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  reads its arguments (missing columns get their defaults, numbers given
  as text become numbers, a row with a blank strategy applies to every
  strategy without its own row), and names that are not part of a model,
  such as a misspelled setting or column, are ignored with a warning,
  also by
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  itself and when a model file is opened.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) also
  builds patient-level simulations (discrete event simulations) with
  `type = "des"`, run by
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) of
  PExEasy’s simulation engine (adapted from WARDEN): items (what each
  run, patient or patient in a strategy has), events, reactions (what
  happens at the start and at each event: set an item, schedule an
  event, change its time or remove it, end the patient’s simulation, set
  the last number drawn from a random stream) and outcomes (costs, QALYs
  and other values, counted over time or once at an event, and costs and
  QALYs counted per cycle, with the simulation engine’s items for the
  cycles), with the parameters, calculations, correlations and scenarios
  of cohort models. A formula at the start can use the time of an event
  that rows above it schedule for every strategy its row is for. An item
  whose formula is `random_stream(n)` is a stream of random numbers for
  each patient, drawn from with `draw_n()` and read with `random_n()`.
  Formulas can also use flexsurv’s quantile functions `qgompertz()`,
  `qllogis()`, `qweibullPH()` and `qgengamma()`, which turn a random
  number into a time to event, as WARDEN’s article on colon cancer does,
  flexsurv’s `pgengamma()`,
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) (a
  time to event whose parameters are formulas of the time `at`),
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) (the
  average of a formula of `at`, weighted by the discounting; with
  `vectorized = TRUE` the formula is evaluated once for all the times,
  which is faster, and the code PExEasy writes checks that it gives one
  value for each time and no missing value), `next_event_time()` and the
  discount rates `discount_costs` and `discount_effects`, as well as
  [`paste0()`](https://rdrr.io/r/base/paste.html) and `NA`. The name
  `psa` is `TRUE` in the runs of a PSA, so an item can draw its own
  values there, as WARDEN’s articles do with `psa_bool`, for example
  with MASS’s `mvrnorm()`, which formulas can also use. A model’s
  patient data, values for each simulated patient such as the baseline
  characteristics of a trial’s patients, are read with
  `patient_value("variable")`: simulated patient i has the values of
  patient i, or the simulated patients are drawn from those of the
  patient data at the start of each run with
  [`replicate_profiles()`](https://pexeasy.ipen.page/reference/replicate_profiles.md),
  with or without replacement and weights (one-way analyses and
  scenarios draw the base case’s patients, and each PSA sample and
  repeated run draws its own). The app shows the patient data, and how
  the simulated patients take them, on the items page.
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  gains the number of patients, the simulation’s seed, how values
  accumulate over time and how the simulated patients are drawn from the
  patient data (`patient_rows`, `patient_weight`). Every formula is
  checked before the simulation engine runs it (a formula that compares
  `strategy` with text that is not one of the strategies is an error),
  and the code PExEasy writes for the engine stops a run with a missing
  outcome or a patient without an event, which the engine’s totals would
  leave out without a word.
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) adds the
  Monte Carlo standard errors of each mean and of each difference from
  the comparator, the outcomes, the events per patient, the costs, QALYs
  and life years of each year (each patient’s values shared between the
  years by PExEasy, because the engine’s own running totals by time move
  one time point earlier when no patient has an event at time 0) and the
  share of patients whose simulation has not ended over time; one-way
  analyses and scenarios simulate the same patients as the base case,
  each PSA sample simulates its own, and
  [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
  writes a script of
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) that
  gives the same base case. A simulation leaves the R session’s options
  and future plan as they were. Results by health state are not
  available for simulations, and the web version of the app builds them
  but does not run them (D146).
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) also
  builds decision trees with `type = "decision_tree"` (D119), from the
  new `nodes` (each with its `parent`, empty for the root) and
  `node_values`, by strategy: the probability of the branch into each
  node (`C` for one minus the other branches), a cost per person who
  reaches it in each cost category, and its QALYs and life years.
  Everyone in a strategy starts at the root and takes one branch at each
  chance node until an end node, and a strategy’s results add up the
  values of the nodes, each times the probability of reaching it,
  without discounting.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks the tree and its values; the one-way, threshold, two-way,
  scenario and probabilistic sensitivity analyses, the value of
  information, subgroups, the budget impact (with every cost in the year
  people start), reports and methods take trees, while
  [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md),
  [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md),
  the survival curves,
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  and
  [`pex_plot_trace()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  refuse them. The app opens, builds and runs them too, in both versions
  ([`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)).
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  gains `calibration_targets` and `calibration_parameters` (D101): the
  targets of a calibration, each the share of a strategy’s cohort in a
  state at a time with an optional weight, and the parameters to
  calibrate with optional bounds and starting values (several starts run
  several searches). They change no result, travel with the model in
  files, links and the R script (as commented lines that calibrate), are
  listed by
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  and follow renamed states, strategies and parameters in the app;
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about rows that cannot be used. The hip replacement example gets
  heemod’s illustrative targets and two parameters to calibrate.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  gains `initial_shares`: starting shares of the cohort for a strategy
  that does not start with the shares of the health states, such as one
  whose cohort a test or an operation changes before the model starts
  (D97). Each share is a number or a formula of the parameters and
  calculations, evaluated once for each run before the first cycle; a
  state without a row starts with no one, `C` is everyone else, and
  those who start in a state are not counted as entering it.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks the shares, a run stops with the strategy, state and run when
  they are not between 0 and 1 or do not add up to 1,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  give them, and JSON files, links, R scripts and
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  keep them. In the app, *6. Transitions* has a grid of the starting
  shares of the strategy chosen. Partitioned survival models and
  simulations do not use them. heemod, run from the shares of each
  strategy, gives the same results.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  gains `resources` for patient-level simulations: resources that the
  patients of each strategy share, each strategy its own copy. A
  resource of units, such as hospital beds, is taken with
  [`seize()`](https://pexeasy.ipen.page/reference/seize.md) in a formula
  and given back with the new reaction `"release"`, which can name the
  event the next patient waiting for a unit then has; a shared value,
  such as a count of patients, is changed with `shared_add()`. Formulas
  read resources with `n_free()`, `n_using()`, `utilization()`,
  [`queue_size()`](https://pexeasy.ipen.page/reference/queue_size.md),
  `had_to_queue()`, `queue_time()` and `shared_value()`. With
  `pex_settings(constrained = TRUE)`, WARDEN’s constrained engine
  processes the events of all the patients of a strategy in time order,
  so that a patient who asks for a unit when none is free joins its
  queue; otherwise the patients are simulated one after another, which
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  points out. It also checks that each resource is used through these
  functions and warns about random numbers drawn in the reactions of a
  constrained model, which depend on the order in which the engine
  processes the patients, about a resource of units that is taken but
  never given back and about a resource that nothing uses.
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  include the resources and the setting.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  gains `start_values`: one-off costs and QALYs counted once at the
  start for the people who start in each state of a strategy, such as
  the cost of an operation that starts the strategy, as heemod’s
  starting values are (D98). Each is a number or a formula of the
  parameters and calculations, evaluated once for each run, so the
  sensitivity analyses vary it; it is counted for the starting shares
  (at time 0 in a partitioned survival model), without discounting or
  within-cycle correction.
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) gives
  them as `start_values` and includes them in cycle 1 of its results by
  cycle, so every time horizon of
  [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)
  includes them;
  [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)
  counts them for the states where the cohort starts, and
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  puts them in the first year whatever the cycle length, for the base
  case, a PSA and each scenario
  ([`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  keeps them as `costs_at_start`).
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks them,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  give them, and JSON files, links, R scripts and
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  keep them. In the app, *7. Costs and utilities* has a grid of the
  values at the start of the strategy chosen. Simulations do not use
  them. heemod’s vignettes “An Introduction to heemod”, “Simple Markov
  Models (Homogeneous)” and “Time-varying Markov Models
  (Non-Homogeneous)”, run unchanged, give the same results as PExEasy.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md), and
  every function that takes a model, reads a section given as a list of
  its columns, such as `list(name = c("a", "b"), value = c(0.1, 0.2))`,
  by the columns of the section’s names, each with one value per row or
  one value for all rows (D71). States given so keep their `initial`
  shares, where the first state took the whole cohort. It refuses, where
  it read them without a word, a column with another number of values
  (two values for four parameters were repeated as 1, 2, 1, 2), a column
  that is a list, a data frame or a matrix of more columns (read as
  missing values), two columns of one name, in a list, in a data frame
  such as [`cbind()`](https://rdrr.io/r/base/cbind.html) gives or in a
  model file (the first was read, or the second ignored as `value.1`).
  It also refuses a list with a column without a name, which it ignored
  with a warning. An element `NULL` is no column, as in
  [`data.frame()`](https://rdrr.io/r/base/data.frame.html), where it
  stopped with R’s message, and a column it ignores no longer adds rows.
  States, strategies, cost categories, events and nodes given as a
  matrix of text with more than one column, such as
  `cbind(name = c("A", "B"), initial = c(0.4, 0.6))`, are read by their
  columns, where each cell became a name, and a subgroup weight given as
  text that is not a number, such as `"25%"`, is reported by the checks
  also when it is given once for all subgroups or in a matrix, where it
  meant equal weights. The columns of a section given as a matrix that
  are not part of a model, and those without names, are named in the
  warning about names that are ignored, as those of a data frame are.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  reads each table of `tables` given as a named list by its columns’
  exact names, `x` and `y`, and says which table it cannot read: one
  without both columns (a column such as `xx` is no longer taken for
  `x`), with no rows, or with `x` and `y` of different lengths. It
  refuses two tables of one name, of which it read the first twice, a
  table with two columns `x` (or `y`), of which it read the first, and a
  table whose `x` or `y` is not a vector, such as a list, which it read
  as missing values; it warns about the other columns of a table, which
  it ignores, as it does for the long form. A named list of the columns
  `name`, `x` and `y` is read as the long form, as every section’s list
  of columns is, where it was taken for a list of tables.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)’s
  patient-level simulations can use
  [`unlist()`](https://rdrr.io/r/base/unlist.html) in the formulas of
  their items, reactions and conditions. It gives the values of a list,
  such as the times of a patient’s recurring events that WARDEN’s
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) draws
  with “poisgamma” (as
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  does): `unlist(draw_tte(1, "poisgamma", rate, obs_time = 100))` is a
  vector of the times up to `obs_time`, none when no event happens
  before it, and `[[` gives one element of a list, such as the times of
  the one draw of `draw_tte(1, "poisgamma", rate, obs_time = 100)[[1]]`,
  and is refused where `[` is. Before, an item could hold the list but
  no formula could read it. The names of resources and random streams
  stay refused in it, and cohort models, decision trees and calculations
  do not take it.
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)’s
  `return_ind_rate` and `return_df`, which make it return the rates or a
  table with the times, are refused before the run, as they are in
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md), and
  so is a call of
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  that R cannot match, such as one with an argument it does not take,
  which stopped the run. An outcome that a reaction sets to a list now
  stops the run with PExEasy’s message (“an outcome is missing or not
  one number”), where it stopped in R’s words (D130).
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)’s
  cost categories gain `unit`, which says whether their costs in
  `state_values` are per cycle (`"cycle"`, the default, as before) or
  per year (`"year"`): Markov and partitioned survival models multiply a
  cost per year by the cycle length, so a cost a year typed into a model
  with monthly cycles is no longer counted 12 times when its category
  says per year. One-off costs and costs at the start are counted once
  whatever the unit, and decision trees and simulations ignore it;
  models and files written before read as per cycle.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  refuses other units, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md),
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  JSON files, links and R scripts give or keep the unit. In the app, the
  table of cost categories on *7. Costs and utilities* has a column
  *Costs in the states* (per cycle or per year), and each cost column of
  the state values says its unit (D10, D178).
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  gains `dirichlet` and the distribution `"dirichlet"` (D183): groups of
  probabilities that add up to 1, such as those of all the ways out of a
  state, drawn together in the PSA from a Dirichlet distribution, with a
  count for each parameter (such as the number of people who made that
  move in a study). The values are the means of the draws and the total
  of the counts their weight of evidence;
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
  draws each group from gamma quantiles of its own uniforms, divided by
  their sum, so that every sample adds up to 1, and
  [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
  fills a parameter’s range from its beta marginal. One-way, threshold
  and two-way analyses, scenarios, subgroups and calibrations that set
  some parameters of a group share what they leave among the others in
  proportion to their base-case values, and stop where the values they
  set add up to more than the group’s total.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks the groups (two or more parameters, values strictly between 0
  and 1 that add up to 1, counts above 0, each parameter in one group,
  no correlations) and warns where a value is not its count’s share.
  JSON files, links, R scripts,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  keep them, and the app’s Parameters page has their table,
  *Probabilities drawn together*, in both views.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)’s
  parameters take the distribution `"pert"`, a beta-PERT from `min` to
  `max` with its mode at `value`: the minimum plus the range times a
  beta variable of shapes 1 + 4 (mode - min) / (max - min) and 1 + 4
  (max - mode) / (max - min), whose mean is (min + 4 mode + max) / 6,
  smoother than the triangular distribution for estimates given as a
  lowest, most likely and highest value (D194).
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks its range and mode, and the app,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  include it.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)’s
  parameters take the distribution `"truncnormal"` (D209): a normal
  distribution with mean `value` and standard deviation `se`, cut at
  `min` and `max` (either left blank for none), such as models made with
  dampack or in spreadsheets give utilities; the PSA draws it through
  its quantile function, so it works with correlations and Latin
  hypercube sampling, and the DSA’s ranges, the report and the methods
  take it.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)‘s
  correlations take a `kind` (D208): `"normal"`, the default, a
  correlation between the parameters’ normal scores as before, or
  `"rank"`, a rank (Spearman) correlation such as spreadsheet tools for
  simulation take, which the PSA turns into the correlation of normal
  scores that gives it, 2 sin(pi rho / 6), so the pair has exactly that
  rank correlation whatever its distributions. The app’s correlations
  table has a *Kind* column, the report and the methods show it, and the
  app’s dialogue for a pasted covariance or correlation matrix also
  reads one triangle of it, as papers often print it.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)’s
  parameters take a column `unit`: a time typed in days, weeks or
  months, or a rate per day, week or month, as published, which the
  formulas receive in years or per year; the base case, the DSA, the PSA
  and every analysis use it, and the report shows the value with its
  unit (D262). The app’s parameters page has the column *Unit*.
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)’s
  parameters take two more distributions, `"truncgamma"` and
  `"trunclognormal"`: a gamma or lognormal distribution cut at `min`,
  `max` or both, drawn in the PSA through its quantile function.
  [`pex_distribution()`](https://pexeasy.ipen.page/reference/pex_distribution.md)
  makes them from the same information as the distribution they cut, and
  calibration priors, the report and the methods know them (D329).
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  takes `functions`: formulas written once with their arguments, such as
  `adj(p, hr)` for `1 - (1 - p)^hr`, and used in any formula of a
  Markov, partitioned survival or decision tree model, where each call
  stands for the function’s formula and is checked as written out; the
  app has a grid *Functions* under the calculations (item 99).
- [`pex_multistate_data()`](https://pexeasy.ipen.page/reference/pex_multistate_data.md)
  turns progression-free and overall survival times into multi-state
  data, a row per possible move, and
  [`pex_pfs_os_data()`](https://pexeasy.ipen.page/reference/pex_multistate_data.md)
  turns them back (item 162).
- [`pex_multiway()`](https://pexeasy.ipen.page/reference/pex_multiway.md)
  runs a multi-way sensitivity analysis: the model at every combination
  of a few values of three or more parameters, with the optimal strategy
  at each;
  [`pex_plot_multiway()`](https://pexeasy.ipen.page/reference/pex_plot_multiway.md)
  draws it as small multiples, and the app has a card *Multi-way* in
  Sensitivity (item 96).
- [`pex_nearest_correlation()`](https://pexeasy.ipen.page/reference/pex_nearest_correlation.md)
  replaces a correlation matrix that no parameters can have at once with
  the nearest valid one (item 176).
- [`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md)
  builds Bayesian networks and influence diagrams (probability tables,
  noisy-OR and noisy-MAX nodes, decisions that reveal a node, options
  that cannot be chosen);
  [`pex_network_query()`](https://pexeasy.ipen.page/reference/pex_network_query.md)
  and
  [`pex_network_cases()`](https://pexeasy.ipen.page/reference/pex_network_cases.md)
  give exact probabilities given hard or soft evidence,
  [`pex_network_solve()`](https://pexeasy.ipen.page/reference/pex_network_solve.md)
  the best policy and a comparison of the first decision’s options,
  [`pex_network_psa()`](https://pexeasy.ipen.page/reference/pex_network_psa.md)
  its PSA and
  [`pex_network_learn()`](https://pexeasy.ipen.page/reference/pex_network_learn.md)
  a network learned from data by hill climbing with the BIC or BDeu
  score (item 144).
- [`pex_nnt()`](https://pexeasy.ipen.page/reference/pex_nnt.md) gives
  each strategy’s absolute risk reduction against the comparator and the
  number needed to treat (or to harm) at chosen years, the risk being
  the share of the cohort in some states, by default the dead states, or
  an outcome counted in its own units, which is how a decision tree has
  it; the report has a section for the dead states and the app a results
  card *Number needed to treat* (D263).
- [`pex_oneway()`](https://pexeasy.ipen.page/reference/pex_oneway.md)
  runs a PExEasy model at values across the range of each of its
  parameters, one at a time, and finds the strategy with the highest net
  monetary benefit at each value and where it changes (D198): every
  strategy at once, where
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  follows one strategy against the comparator.
  [`pex_plot_oneway()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws a bar for each parameter coloured by the optimal strategy, or
  every strategy’s net benefit over one parameter’s range;
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take the result as `oneway`. In the app, the card *Optimal strategy
  over each range* (One-way (DSA)) runs it over every parameter with DSA
  low and high values.
- [`pex_optimize()`](https://pexeasy.ipen.page/reference/pex_optimize.md)
  finds the values of one to three parameters that are choices (a
  screening interval, a dose, a price) that give a strategy the most net
  monetary benefit or QALYs, or the least cost, within bounds and a
  budget, refined between the points of a grid; a card *Best value of a
  decision variable* on the Sensitivity page (item 139).
- `pex_optimize(psa =)` optimises the mean net benefit over PSA samples,
  and every result keeps the cost-QALY trade-off over the grid
  (`frontier`, `plot(type = "tradeoff")`; item 181).
- [`pex_optimize()`](https://pexeasy.ipen.page/reference/pex_optimize.md)
  keeps only values whose outputs meet `limits`, such as QALYs at least
  a number or an incremental cost at most another, beside the budget
  (item 213).
- [`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
  gives each strategy’s total of the outcomes a model counts in their
  own units, such as strokes, hospital stays or cases detected, with the
  cost of each one avoided or gained along its efficiency frontier, or
  from a PSA each total’s mean and 95% interval (D255). A model names
  them in its new section `natural_outcomes` (`name`, `description`,
  `unit`, `discount`, `better`) and counts them as it counts costs: in
  `state_values`, `entry_values` and `start_values`, and in a tree’s
  `node_values`. The results keep them as `natural_outcomes`, the PSA as
  each sample’s totals; the report and the workbook give a
  cost-consequence table and each outcome’s incremental analysis. The
  app names them under the cost categories and shows them in a card
  *Outcomes in their own units* of the results. The Tegaderm tree counts
  the infections each dressing avoids.
- Cost categories have a `perspective`, `"payer"` or `"societal"` (such
  as lost productivity, informal care and travel), and
  `pex_settings(perspective = )` chooses which costs the results and
  analyses of a cohort model or tree count;
  [`pex_perspectives()`](https://pexeasy.ipen.page/reference/pex_perspectives.md)
  gives each strategy’s costs and ICER from both perspectives side by
  side, the report and the results page show them, and the budget impact
  counts the payer’s categories (D278).
- [`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
  compares a simulation’s outcomes of kind “other” in their own units,
  such as events, with the cost of each one avoided or gained, when
  their new column `better` of the outcomes section says whether fewer
  or more are better; the results page shows them for simulations too
  (L34).
- [`pex_outcomes()`](https://pexeasy.ipen.page/reference/pex_outcomes.md)
  takes a simulation’s PSA, and
  [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md)
  and
  [`pex_compare_scenarios()`](https://pexeasy.ipen.page/reference/pex_compare_scenarios.md)
  its one-way and scenario analyses, for its outcomes of kind other with
  a direction (better fewer or more): the difference and the cost of
  each one avoided or gained, as for the other model types; the app’s
  DSA list and scenario table show them for simulations too (L34, D391).
- [`pex_patient_history()`](https://pexeasy.ipen.page/reference/pex_patient_history.md)
  follows one patient of a simulation’s base case step by step: each
  event’s time, the time to the next event, the discounted life years
  and each outcome from one event to the next (from the previous event
  to each event when outcomes accumulate backward), and the costs, QALYs
  and life years so far, which end at the patient’s results. The app
  shows it under *Simulated patients* (*Follow patient*), for the first
  50 patients of each strategy (item 111).
- [`pex_patient_spread()`](https://pexeasy.ipen.page/reference/pex_patient_spread.md)
  gives percentiles of each patient’s costs, QALYs and life years in a
  simulation or a microsimulation, not only their means; the app’s
  simulated-patients card shows them (D305).
- [`pex_patient_statistics()`](https://pexeasy.ipen.page/reference/pex_patient_statistics.md)
  summarises a simulation’s patients by the statistics one chooses:
  medians and other percentiles, spread, extremes and the share above or
  below values (item 190).
- [`pex_perspectives()`](https://pexeasy.ipen.page/reference/pex_perspectives.md)
  and the payer’s perspective cover patient-level simulations: a cost
  outcome can be of society’s perspective only (`outcomes$perspective`),
  and the payer’s perspective leaves it out of the total costs of every
  run, of each patient’s costs and of each year’s, while the costs by
  outcome keep it (L38).
- [`pex_ph_test()`](https://pexeasy.ipen.page/reference/pex_ph_test.md)
  tests whether the hazard ratio between groups stays the same over
  time: a likelihood ratio test of one hazard ratio per interval against
  one for all, in base R’s Poisson regression, with each interval’s
  hazard ratio (D269).
- [`pex_philips()`](https://pexeasy.ipen.page/reference/pex_philips.md)
  and
  [`pex_advishe()`](https://pexeasy.ipen.page/reference/pex_philips.md)
  fill in, beside CHEERS 2022, the Philips framework for the quality of
  decision-analytic models and AdViSHE’s 13 questions on how a model was
  validated, each item with what the model gives and what the authors
  add; the app’s checklist card (formerly CHEERS 2022 only) switches
  between the three (D319).
- [`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_ce_plane()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_convergence()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_evpi()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_evppi()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_evsi()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_expected_loss()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_frontier()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_horizon()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_replicate()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_scenarios()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_subgroups()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_threshold()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_tornado()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_trace()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  and
  [`pex_plot_twoway()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  plot PExEasy results with base graphics;
  [`pex_plot_frontier()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  shows each strategy’s costs and QALYs with the efficiency frontier.
  Each stops with a plain message when it is given something other than
  the result it plots.
  [`pex_plot_evppi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  and
  [`pex_plot_evsi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  say so when a population of 0 makes every value 0.
  [`pex_plot_evppi()`](https://pexeasy.ipen.page/reference/pex_plots.md),
  [`pex_plot_evsi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  and
  [`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draw the standard errors of results estimated with them (D108): a line
  across each EVPPI’s bar and a band around the EVSI and the ENBS, 1.96
  standard errors either side.
- `pex_plot_calibration(show = "trace")` and `show = "autocorrelation"`
  draw the chains of an MCMC calibration, which now keeps them (item
  180).
- [`pex_plot_ce_plane()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  gives the share of the samples in each quadrant of the
  cost-effectiveness plane in its corner, and the share below the
  threshold line in the legend;
  [`summary()`](https://rdrr.io/r/base/summary.html) of a PSA gives the
  shares in its comparisons (`share_ne`, `share_se`, `share_sw`,
  `share_nw` and `share_same_effect`), its print in words, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  under each plane (D201).
- [`pex_plot_frame()`](https://pexeasy.ipen.page/reference/pex_plot_frame.md)
  gives the plots drawn afterwards a title and axis ranges of your own,
  as for a figure in a report; the app’s setting *Downloaded plots* does
  the same for the PNG, SVG and PDF downloads (L45).
- [`pex_plot_histories()`](https://pexeasy.ipen.page/reference/pex_plot_histories.md)
  draws a swimmer plot of a simulation’s first patients, a line per
  patient with a mark at each event, to check and explain the model; a
  simulation’s results keep the events of its first 50 patients of each
  strategy (`histories`), and the app draws them (D305).
- [`pex_plot_net_benefit()`](https://pexeasy.ipen.page/reference/pex_psa_plots.md)
  draws each strategy’s expected net monetary benefit across
  willingness-to-pay thresholds, from a PSA or a base case, with the
  optimal strategy’s line; the app draws it on the probabilistic page
  (item 101).
- [`pex_plot_psa_distribution()`](https://pexeasy.ipen.page/reference/pex_psa_plots.md)
  draws a histogram of the PSA samples’ incremental net monetary
  benefit, cost or QALYs, with the share of samples above 0, or the
  density of each strategy’s cost or QALYs; the app’s new card *More
  plots of the samples* draws it (item 93).
- [`pex_plot_psa_scatter()`](https://pexeasy.ipen.page/reference/pex_psa_plots.md)
  draws one sampled input against the incremental net monetary benefit,
  cost or QALYs, with a smoothed line and Spearman’s rank correlation
  (item 102).
- [`pex_plot_spider()`](https://pexeasy.ipen.page/reference/pex_psa_plots.md)
  draws a spider diagram from
  [`pex_oneway()`](https://pexeasy.ipen.page/reference/pex_oneway.md):
  the incremental net monetary benefit as each parameter moves over its
  range, against the change from its base case value; the app’s one-way
  card shows it as *Spider diagram* (item 97).
- [`pex_plot_style()`](https://pexeasy.ipen.page/reference/pex_plot_style.md)
  sets the colours of every plot: the default palette, a colour-blind
  safe one (Okabe and Ito’s six chromatic colours), greys for printing,
  or colours of your own; the app’s Settings page has *Plot colours*,
  applied to its plots and their downloads (D306).
- [`pex_plot_summary()`](https://pexeasy.ipen.page/reference/pex_plot_summary.md)
  draws the main results on one page: the cost-effectiveness plane, the
  acceptability curves, the tornado (or the INMB’s distribution) and the
  EVPI; a card in the app’s PSA results; legends of all plots now fit
  the width of their own panel (item 133).
- [`pex_plot_trace()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  also draws a patient-level simulation whose setting `state_item` names
  the item that holds each patient’s health state (D177): the share of
  its patients in each value of the item over time, with a patient whose
  simulation has ended in the state of their last event if no patient
  spends time in it (such as a state set at death), and otherwise in
  Dead. The results keep it as `state_trace`; the app shows it in a card
  *Patients in each health state* and the report as a figure.
- [`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md)
  finds the best policy of a Markov cohort model when the health state
  is hidden and only test results are seen (a partially observable
  Markov decision process): it chooses by the chances of the states
  given all the results so far, works the policy out by point-based
  value iteration, and compares it with the best policy if the state
  were seen and with each strategy followed throughout; strategies can
  test differently, and the app’s card *Best policy* offers it (item
  262).
- [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)
  gives the number of people a decision affects, the people treated each
  year over the years it applies with later years discounted, to turn
  per-person values of information into population values with the
  `population` argument of
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md).
- [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)
  discounts continuously with `continuous = TRUE`, as voi’s `pop_voi()`
  and `enbs()` do, so their population values are reproduced without
  working out the population by hand (D213).
- [`pex_precompute()`](https://pexeasy.ipen.page/reference/pex_precompute.md)
  runs a model at every combination of chosen values of some parameters
  and writes the results as CSV or as a web page that opens without any
  program or script; the app’s Save and export page makes the page (item
  203).
- [`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md)
  prices a strategy from a probabilistic analysis: with a parameter that
  is its price set to each value, the probability that it is
  cost-effective at one or more thresholds, the value-based price at
  each (where its expected net benefit equals the best of the others’)
  and the price at which the probability is 50%, with
  [`print()`](https://rdrr.io/r/base/print.html) and
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods; the
  app’s PSA results have a card *Prices* (D264).
- [`pex_productivity_cost()`](https://pexeasy.ipen.page/reference/pex_productivity_cost.md)
  gives the cost of work lost by the human capital method or the
  friction cost method, with a friction period and elasticity (D278).
- [`pex_profile()`](https://pexeasy.ipen.page/reference/pex_profile.md)
  shows where a model spends its run time: each formula’s evaluations
  and share of the run, and a PSA’s time per 1,000 samples (item 242).
- [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) makes a
  PSA from the samples of a PSA made elsewhere, in a spreadsheet, in
  TreeAge or with another R package, as the web tools SAVI and BCEAweb
  take them (D137): each sample’s costs and effects of each strategy
  and, for the value of information of parameters, the parameters’
  values. [`summary()`](https://rdrr.io/r/base/summary.html),
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html),
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md),
  [`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md),
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md),
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md),
  [`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md)
  and
  [`pex_plot_ce_plane()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  take it as they take a PSA from
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md).
  The columns are the strategies in order, the effects are called QALYs,
  and a parameter with one value in every sample is fixed, so that the
  EVPPI estimates by default those that vary.
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md),
  which need a model, refuse it.
- [`pex_psa_curves()`](https://pexeasy.ipen.page/reference/pex_psa_curves.md)
  gives each strategy’s share of the cohort in each state and alive over
  time with its interval over a PSA’s samples, for Markov and
  partitioned survival models, and
  [`pex_plot_psa_curves()`](https://pexeasy.ipen.page/reference/pex_psa_curves.md)
  draws them (the app’s *Curves with their interval* card);
  [`pex_formula_over_time()`](https://pexeasy.ipen.page/reference/pex_formula_over_time.md)
  and
  [`pex_plot_formula()`](https://pexeasy.ipen.page/reference/pex_formula_over_time.md)
  take a PSA for a formula’s interval (item 118).
- [`pex_psa_drivers()`](https://pexeasy.ipen.page/reference/pex_psa_drivers.md)
  shows which inputs drive the uncertainty: a regression of each PSA
  sample’s incremental net benefit (or cost or QALYs) on the sampled
  parameters, with standardised coefficients, the variance each explains
  alone and the variance lost without it; the PSA page has a panel for
  it (D294).
- [`pex_psa_extremes()`](https://pexeasy.ipen.page/reference/pex_psa_extremes.md)
  compares the inputs of the PSA’s highest or lowest results (a share of
  the samples, by INMB, incremental cost or QALYs) with all the samples,
  input by input, with a bar plot; two choices in the app’s “More plots
  of the samples” (item 124).
- [`pex_psa_subset()`](https://pexeasy.ipen.page/reference/pex_psa_subset.md)
  keeps the samples of a PSA that meet a condition, or a number of them
  for a slow analysis, and
  [`pex_psa_values()`](https://pexeasy.ipen.page/reference/pex_psa_subset.md)
  gives the samples of an output for
  [`pex_fit_distribution()`](https://pexeasy.ipen.page/reference/pex_fit_distribution.md)
  (item 178).
- [`pex_psm_to_stm()`](https://pexeasy.ipen.page/reference/pex_psm_to_stm.md)
  builds the three-state model that NICE DSU TSD 19 recommends as a
  check of a partitioned survival model, fitting progression, death
  before progression and death after progression (on the time since
  progression) to the patients’ progression-free and overall survival
  times, and
  [`pex_compare_psm()`](https://pexeasy.ipen.page/reference/pex_compare_psm.md)
  compares the two models’ life years by state; page 6a has a panel
  *Check a partitioned survival model* for a file of patient data
  (D293).
- [`pex_qaly_auc()`](https://pexeasy.ipen.page/reference/pex_qaly_auc.md)
  computes each patient’s QALYs as the area under their repeated utility
  measurements (for example EQ-5D at a trial’s visits) and, by group,
  the mean QALYs and the difference from the first group, unadjusted and
  adjusted for baseline utility by regression (D313).
- [`pex_read_heemod()`](https://pexeasy.ipen.page/reference/pex_read_heemod.md)
  translates a Markov model written in heemod’s tabular files
  (reference, states, transitions, parameters, options, demographics and
  data frames, as CSV or Excel files) into a PExEasy model: heemod’s
  time variables, `look_up()`,
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  and the other helpers in PExEasy’s terms, values and discount rates,
  PSA distributions, one-way ranges (as scenarios for formulas),
  multinomials as Dirichlet groups and demographics as weighted
  subgroups, with a warning that names what did not carry over. heemod’s
  tabular THR model comes out with heemod’s results to 15 significant
  digits. The app imports these files from the start page (D322).
- [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  and
  [`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  open and lock model files with a password (`password`): AES-256-GCM
  with a key derived by PBKDF2 with HMAC-SHA-256, the format the app’s
  browser writes, so files locked in the app open in R and the other way
  round; in R this needs the openssl package, now in Suggests (item
  251).
- [`pex_read_xlsx()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md)
  and
  [`pex_read_csv()`](https://pexeasy.ipen.page/reference/pex_read_xlsx.md)
  read a model back from an Excel workbook laid out as
  [`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
  writes one, or from its sheets saved as CSV files;
  `pex_write_xlsx(template = TRUE)` writes a template of the model’s
  inputs to fill in. The workbook is read in base R. The app’s start
  page imports these files and offers the template (D322).
- [`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
  rebuilds patient data from a published Kaplan-Meier curve with the
  algorithm of Guyot et al. (2012): from the points read off the curve
  with a digitiser, the numbers at risk printed under it and, if
  published, the total number of events, it gives each person’s time of
  event or censoring, ready for
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).
  Its counts at each point are those of the authors’ R code wherever
  that code finishes with valid numbers; where the code stops with an
  error or runs for ever, it still rebuilds every person with no count
  below 0 (see the validation article).
- Parameters can be marked confidential, such as a discounted price:
  [`pex_redact()`](https://pexeasy.ipen.page/reference/pex_redact.md)
  replaces their values by public values or `NA` and clears their ranges
  and samples before a model is shared; links made in the app always
  leave them out, the Save page can leave them out of saved files and R
  scripts, and reports, methods and workbooks show “Confidential” in
  their place (D277).
- [`pex_replace_in_formulas()`](https://pexeasy.ipen.page/reference/pex_replace_in_formulas.md)
  and the app’s *Replace* button (next to Undo) find and replace text in
  every formula of a model at once. A name or a number matches only as a
  whole, so `p_d` leaves `p_death` alone and `0.03` leaves `0.035`; the
  app lists each formula that would change before it replaces them in
  one step that Undo takes back, and a replacement that would leave a
  formula R cannot read is refused (item 113).
- [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  runs the base case of a patient-level simulation again and again, each
  run with other patients, for one or more numbers of patients, as
  WARDEN’s article on uncertainty does.
  [`summary()`](https://rdrr.io/r/base/summary.html) and
  [`print()`](https://rdrr.io/r/base/print.html) give the mean, standard
  deviation and coefficient of variation over the runs of each
  strategy’s cost, QALYs and life years and of the incremental results,
  the ICER and the net monetary benefit against the comparator, which
  show how many patients a model needs for stable results. This spread
  is the Monte Carlo error of the simulation, which more patients
  reduce; WARDEN’s article calls it structural uncertainty, a name
  usually kept for uncertainty about the model’s structure.
  [`pex_plot_replicate()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws each run’s result for each number of patients with its mean,
  standard deviation and coefficient of variation;
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  take the runs as `replicate`, for a section on Monte Carlo error; and
  the app’s *Results* page has a card *Repeated runs* for simulations,
  whose up-to-date runs go into the report and the methods. `cores` runs
  them on several of the computer’s cores, with the same results, when
  PExEasy is installed and loaded with
  [`library()`](https://rdrr.io/r/base/library.html).
- `pex_report(short = TRUE)` writes a short summary for decision makers,
  on one web page like the report: the key points of the model (as in
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)),
  the base-case results with the efficiency frontier, the number of the
  model’s warnings and the analyses it is given, without the model’s
  inputs, formulas, checks, checklist and detailed results (D48). The
  app’s *Save and export* tab downloads it with *Download short
  summary*.
- [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  writes a report of a PExEasy model as one self-contained web page: the
  model in full (settings, states, strategies, parameters and every
  formula), its checks and results, and the one-way, threshold, two-way,
  scenario and probabilistic sensitivity analyses it is given. The page
  has no scripts and loads nothing from the internet, and it prints to
  PDF from the browser.
- [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)’s
  results by health state end with a fourth table, the life years
  without discounting, the mean time spent in each state, as clinical
  outcomes to compare with trials (D199).
- [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and
  [`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
  take the results of
  [`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md),
  [`pex_headroom()`](https://pexeasy.ipen.page/reference/pex_headroom.md)
  and
  [`pex_implementation()`](https://pexeasy.ipen.page/reference/pex_implementation.md):
  the prices of a strategy and its probability of being cost-effective
  at each, its value-based price and headroom, and the value of
  implementation, with how they were worked out and their references.
  The app passes the ones it has run, and the R script writes their
  calls (L36).
- [`pex_resource_use()`](https://pexeasy.ipen.page/reference/pex_resource_use.md)
  gives a simulation’s units in use and queue of each resource period by
  period, for capacity planning; the base case keeps each resource’s log
  of changes (`resource_log`) (item 188).
- [`pex_risk_profile()`](https://pexeasy.ipen.page/reference/pex_risk_profile.md)
  gives each strategy’s chance of each payoff at the end of a tree’s
  paths, with the cumulative chance and the mean, spread and range, and
  a plot of the profiles; a card in the app’s results (item 132).
- [`pex_rl()`](https://pexeasy.ipen.page/reference/pex_rl.md) learns a
  policy by simulation (reinforcement learning): simulated people choose
  strategies by trial and error, the values learned after each batch
  give the policy, and it is compared with the exact best policy of
  [`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md), with a
  learning curve; the app’s card *Best policy* offers it (item 262).
- [`pex_rpsftm()`](https://pexeasy.ipen.page/reference/pex_rpsftm.md)
  adjusts for treatment switching with the rank-preserving structural
  failure time model of NICE TSD 16: g-estimation of the treatment’s
  acceleration factor by the log-rank test, its 95% interval,
  recensoring with each patient’s administrative censoring time, and the
  control arm’s survival without the switch as columns to fit curves to;
  page 6a has a panel that adds the adjusted times to its data (D304).
- [`pex_rpsftm()`](https://pexeasy.ipen.page/reference/pex_rpsftm.md)
  and
  [`pex_two_stage()`](https://pexeasy.ipen.page/reference/pex_two_stage.md)
  also give the hazard ratio of the experimental arm against the control
  arm without switching, from a Cox model of the adjusted data (L44).
- [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) runs the
  base case of a PExEasy model;
  [`summary()`](https://rdrr.io/r/base/summary.html) adds the
  incremental analysis and a plain-language interpretation of the
  results.
- [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) of a
  decision tree also gives `paths` (D119): a row for each strategy and
  end node, with the nodes on the path, the probability of taking it and
  the cost, QALYs and life years of a person who does.
- [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) checks
  the parameters of a patient-level simulation’s draws for the first
  patient of each run (D126): a parameter given to
  [`rexp()`](https://rdrr.io/r/stats/Exponential.html),
  [`rweibull()`](https://rdrr.io/r/stats/Weibull.html),
  [`rgamma()`](https://rdrr.io/r/stats/GammaDist.html),
  [`rlnorm()`](https://rdrr.io/r/stats/Lognormal.html),
  [`rnorm()`](https://rdrr.io/r/stats/Normal.html),
  [`runif()`](https://rdrr.io/r/stats/Uniform.html),
  [`rbeta()`](https://rdrr.io/r/stats/Beta.html),
  [`rbinom()`](https://rdrr.io/r/stats/Binomial.html),
  [`rpois()`](https://rdrr.io/r/stats/Poisson.html),
  [`rlogis()`](https://rdrr.io/r/stats/Logistic.html),
  [`rnbinom()`](https://rdrr.io/r/stats/NegBinomial.html) or
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) must
  be a number, one or one for each draw, and the rate and theta of
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md)
  and of
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)‘s
  “poisgamma” one number each; the run stops with the draw, the
  parameter and its value. Before, R used the first of several values
  for one draw and took `TRUE` as 1 without a word. The draws take the
  same random numbers as before, and the other patients’ draws are not
  checked.
- [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) of a
  simulation whose patients share a resource of units gives each
  strategy’s use of it in `$resources`: the units in use on average and
  at most, the share in use, the mean and longest queue, the patients
  who joined the queue and the mean and longest wait of those who got a
  unit. The app shows them under *Simulated patients*, and the report
  and the Excel workbook include them (item 107).
- [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  leaves out the parameters no formula uses, which cannot change the
  results (`used_only`, listed in `$unused`), varies only chosen
  `parameters`, and moves `linked` groups of parameters to their bounds
  together (a minus sign for the other way), each group one row of the
  tornado; the app’s DSA has a box for the groups (item 125).
- [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  varies lookup tables in a low and a high version,
  `tables = list(life_table = c(0.8, 1.2))`, each a row of the tornado,
  also on the app’s DSA card (item 215).
- [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  takes `target_se`: it runs more samples, starting from `n_sim`, until
  the Monte Carlo standard error of the mean incremental net monetary
  benefit of each strategy against the comparator is at most this amount
  (at most `max_sim` samples), and gives the precision reached in the
  summary; the app has a box *Target SE of the INMB* and
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  the setting `psa_target_se` (item 100).
- [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  samples only chosen `parameters`, the others at their values with
  their correlations left out, whole Dirichlet groups and sets of
  samples; a box in the app’s PSA settings (item 124).
- [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  and
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  run a simulation’s samples on the future plan the session has set,
  such as a cluster of computers, with `cores = "plan"` (item 241).
- [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  and
  [`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md)
  give a subgroup of a Markov or partitioned survival model a time
  horizon of its own (D220): the input `time_horizon`, in years and
  rounded to whole cycles with a note, such as a lifetime horizon that
  follows the subgroup’s age; the population’s costs, QALYs and life
  years pool each subgroup’s results over its own horizon,
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
  pools the yearly costs of the budget impact only when every subgroup
  kept them, and the app’s subgroup grid offers `time_horizon`.
- [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  and
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
  run probabilistic sensitivity analyses of PExEasy models, vectorised
  over samples and reproducible with a seed. Correlated parameters, such
  as the coefficients of a regression, are drawn together with a
  Gaussian copula, as in heemod: normal parameters with correlations are
  multivariate normal. A patient-level simulation’s samples can run on
  several of the computer’s cores with `cores` (WARDEN’s
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)),
  with the same results, when PExEasy is installed and loaded with
  [`library()`](https://rdrr.io/r/base/library.html).
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) of the
  result gives a table with a row per sample (the value of each
  parameter and each strategy’s discounted costs, QALYs and life years),
  which the app’s PSA tab downloads as a CSV file.
- [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  also runs the PSA of one of a PExEasy model’s scenarios with
  `scenario`: the PSA of the scenario’s model, drawn with the same
  random numbers as the PSA of the base case, so that the two differ
  only by the scenario’s changes. A parameter whose value the scenario
  changes keeps its distribution and standard error, centred on the new
  value. The result’s `checks` list the warnings of the scenario’s model
  that the base case does not have, and say when the scenario changes
  the value of a parameter with a uniform distribution, whose samples
  use only its minimum and maximum. The app’s PSA tab runs it with its
  new *Scenario* box, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  name the scenario and list its changes.
- [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  also draws its samples as a Latin hypercube with `sampling = "latin"`,
  as do
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md),
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
  and
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
  (D196): each parameter’s samples then take one point in each of
  `n_sim` equal parts of its distribution, which makes the PSA’s means
  and percentiles more precise for the same number of samples.
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  keeps the choice as `psa_sampling`, which the app’s PSA page sets with
  its new box *Sampling*, in both views, and the R script,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  follow it.
- [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  runs the PSA of the base case and of every scenario of a PExEasy model
  at once, with the same samples and seed, so that the analyses differ
  by the scenarios, not by the samples (D185). Every scenario is checked
  before the first sample is drawn.
  [`summary()`](https://rdrr.io/r/base/summary.html) gives each
  analysis’s mean costs and QALYs, incremental net benefit and
  probability that each strategy is the most cost-effective,
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) its
  acceptability curves with a column `scenario`, and
  [`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws them side by side, one panel per scenario. In the app, the PSA
  tab has a card *Every scenario* for models with scenarios.
- [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
  runs the PSA of the base case, of every subgroup of a PExEasy model
  and of the population they make up, with the same samples and seed
  (D187). A parameter whose value a subgroup changes keeps its
  distribution, centred on the new value, as in the PSA of a scenario;
  the population’s costs, QALYs and life years in each sample are the
  subgroups’ in that sample, weighted by their shares.
  [`summary()`](https://rdrr.io/r/base/summary.html),
  [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) (with
  a column `subgroup`) and
  [`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  (one panel per subgroup) work as for
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md),
  and the app’s PSA tab has a card *Every subgroup* for models with
  subgroups.
- [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md),
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  and the other PSAs take `sampling = "sobol"`: randomly shifted Sobol
  points with Joe and Kuo’s direction numbers, for up to 500 uncertain
  parameters, which spread the samples evenly over every parameter and
  pair of parameters while keeping their means unbiased; the app’s PSA
  offers them, and the report, methods and R script name them (D299).
- [`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md),
  [`pex_sd_run()`](https://pexeasy.ipen.page/reference/pex_sd_run.md),
  [`pex_sd_psa()`](https://pexeasy.ipen.page/reference/pex_sd_psa.md)
  and
  [`pex_sd_example()`](https://pexeasy.ipen.page/reference/pex_sd_example.md)
  build and compare system dynamics models: stocks, flows and variables
  solved in continuous time (Runge-Kutta or Euler, exact at the times of
  steps and pulses), delays, smoothing, lookups, stocks stratified by
  named dimensions such as sex or age, costs and effects discounted
  continuously for each strategy, and their PSA; examples of a waiting
  list for surgery and of a chronic disease with screening (item 145).
- [`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md)
  refuses an outcome named cost or effect unless it is the only outcome
  of its kind, and an outcome named after another column of
  [`pex_sd_run()`](https://pexeasy.ipen.page/reference/pex_sd_run.md)’s
  summary (strategy, nmb, the comparison’s columns or a name ending in
  \_undisc): the summary gives each kind’s total as cost and effect,
  which took the column of an outcome of that name.
- [`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md)
  converts a published confidence interval into the standard error that
  a PExEasy parameter’s distribution takes (on the log scale for a
  lognormal), and the app’s Parameters page has a calculator that sets
  it, with the interval as the DSA range if wanted, after showing the
  interval the distribution then has. Given the parameter’s `value`, it
  fits the standard error of a beta or gamma distribution to both limits
  (least squares of the two limits), and the app’s calculator uses this
  fit by default, shows the other for comparison and writes the interval
  into the parameter’s description (D60, D143).
- [`pex_seal()`](https://pexeasy.ipen.page/reference/pex_seal.md),
  [`pex_unseal()`](https://pexeasy.ipen.page/reference/pex_seal.md) and
  [`pex_seal_status()`](https://pexeasy.ipen.page/reference/pex_seal.md)
  seal rows or parts of a model so that others reuse them as they are:
  the app refuses edits that would change them, the checks warn of
  sealed rows changed elsewhere, and imported rows keep their seals
  (item 236).
- [`pex_sequence_model()`](https://pexeasy.ipen.page/reference/pex_sequence_model.md)
  builds a Markov model of treatment sequences (D230): each strategy is
  a sequence of treatments given one after another, from a table of
  treatments (median years on each, yearly cost, utility and one-off
  cost at its start); people move to the next line when they stop a
  treatment, at the rate given by its median, have no further treatment
  after the last line and can die on any line, stopping and dying
  competing as yearly rates. Every number is a parameter with a
  beta-PERT distribution and a DSA range, and the model can then be
  changed as any other.
  [`pex_all_sequences()`](https://pexeasy.ipen.page/reference/pex_sequence_model.md)
  gives every order of a number of the treatments. The app’s Start page
  has *Build treatment sequences*, and *Start a new model* a template of
  treatment sequences.
- [`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md)
  fills a model’s budget table from the number of people eligible to
  start a strategy in each year and each strategy’s market share in each
  year without and with the new technology, so that the people who start
  a strategy are the eligible people times its share (D206). The app’s
  *Budget impact* card does the same with *Fill from market shares*,
  whose boxes take a percentage for every year or one for each year.
- [`pex_set_budget()`](https://pexeasy.ipen.page/reference/pex_set_budget.md)
  takes, in place of `new`, the new technology’s yearly `uptake` and its
  `strategy`: it takes its share from the other strategies in proportion
  to their current shares (D268).
- [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
  sets the standard errors of a group of PExEasy parameters and the
  correlations between them from their covariance matrix (such as
  [`vcov()`](https://rdrr.io/r/stats/vcov.html) of a fitted survival
  curve), or the correlations alone from a correlation matrix, so the
  probabilistic analysis draws them together. On the app’s Parameters
  page, *Paste a matrix* does the same with a matrix copied from a
  spreadsheet, a CSV file or R.
- [`pex_set_price_terms()`](https://pexeasy.ipen.page/reference/pex_set_price_terms.md)
  writes a drug’s price terms into the formulas that use its cost: a
  confidential discount, free doses in the first years or after some
  years (a dose cap), a refund in the first years (such as for patients
  who do not respond) and a price drop when the patent ends, each as a
  parameter that the analyses can vary; the costs page has a panel
  *Price agreements and generic prices* (D276).
- [`pex_set_resource_costs()`](https://pexeasy.ipen.page/reference/pex_set_resource_costs.md)
  writes each state’s cost of a category as the sum of the resources it
  uses times their unit costs, numbers or formulas, for every strategy
  or one, so that the formulas keep the breakdown; the costs page has a
  panel *Costs from resource use* (D275).
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  discounts each cycle from its middle with
  `discount_timing = "middle"`, and with the new
  `discount_steps = "year"` discounts cycles shorter than a year by
  whole years: every cycle that starts in a year is discounted as that
  year’s start, middle or end, so with the default start all the cycles
  of the first year are undiscounted, as some HTA bodies ask (D09).
  Annual cycles are discounted as before, and older files read as
  discounted by cycle. Scenarios can change `discount_steps`, and the
  app’s Settings page,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md),
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  and
  [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
  include both.
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  takes `correction = "simpson"`, Simpson’s 1/3 rule, which counts the
  cohort at the start and end of each cycle with weights 1/3 and 2/3 in
  odd cycles and 2/3 and 1/3 in even ones, so that two cycles weight
  their three boundaries 1, 4 and 1 times 1/3: more exact than the
  trapezoid when the curves bend (D08, D193). With an odd number of
  cycles the last three follow Simpson’s 3/8 rule, and a single cycle
  the trapezoid. Scenarios can choose it, and the app’s Settings page,
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  and the CHEERS 2022 checklist include it.
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  has the new setting `transitions`: with `"rates"`, the transition
  formulas of a Markov model give yearly rates of moving to each other
  state, and each cycle’s probabilities are the matrix exponential of
  the rates times the cycle length, so that a person can move more than
  once in a cycle, such as from healthy to sick to dead (D141, D186).
  The move from a state to itself is `C`, no formula can use the time in
  a state, and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks both. Rates that change over time make the exponential again in
  each cycle, for every PSA sample at once. The app’s Settings page
  (expert view), files, R scripts,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  include it; older files read as probabilities.
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  has the new settings `mortality_table` and `start_age`: with a lookup
  table of the yearly probability of death by age, such as a country’s
  life table from
  [`pex_add_life_table()`](https://pexeasy.ipen.page/reference/pex_life_table.md),
  and the cohort’s age at the start (a number or a parameter), the risk
  of death in a Markov or partitioned survival model is never below the
  general population’s (D225). In each cycle, the probability of moving
  from each alive state to the dead state is raised to at least the
  table’s at the cohort’s age and the other moves keep their proportions
  (with transitions as yearly rates, the rate of death is raised and the
  other rates kept), and each survival curve falls by at least the
  table’s risk of death, its yearly probabilities being constant hazards
  within each year of age.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks both settings, and the app’s Settings page, files, R scripts,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  include them.
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  has the new setting `utility_norms`: with a lookup table of the
  general population’s utility by age, such as
  [`pex_add_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)’s,
  and the age at the start (`start_age`), the utilities of a Markov or
  partitioned survival model fall with age as the general population’s
  (D226). Each cycle’s utilities of the health states are multiplied by
  the table’s mean over the cohort’s ages in the cycle, divided by its
  value at the age at the start; values counted on entering a state or
  at the start are not changed.
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks the setting,
  [`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md)
  leaves it out when it sets every utility to 1, and the app’s Settings
  page, files, R scripts,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  include it.
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  has `discount_after`, `discount_costs_after` and
  `discount_effects_after`: in a Markov or partitioned survival model,
  the discount rates change after that many years, a cycle discounted at
  a later time having the factor (1 + r)^-a (1 + r’)^-(t - a) (D249).
  `pex_apply_preset(model, "has")` sets France’s 2.5% falling to 1.5%
  after 30 years; a simulation, which discounts at one rate, refuses it.
  The app’s discounting card, the report, the methods and the list of
  changes show it.
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  takes several years in `discount_after`, in increasing order, with one
  later rate for each change in `discount_costs_after` and
  `discount_effects_after`, for discount rates that fall in steps; each
  rate holds for the years of its period (D261). The app’s settings take
  them separated by commas.
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  has `arrival`: in a simulation, a formula of each patient’s arrival
  time in years, for an open population. Each patient’s events happen
  that much later on the analysis’s clock, so results are discounted
  from its start and given by its years, and patients who share
  resources meet in time, while formulas keep each patient’s own time
  (`arrival` holds the arrival) and survival and the shares of patients
  in each state are counted from arrival. The app’s Simulation card has
  a box for it (D330).
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md):
  in a Markov or partitioned survival model, a parameter called
  `discount_costs` or `discount_effects` holds that discount rate, so
  its DSA range and distribution vary the rate in the one-way analyses,
  threshold analyses and the PSA; its value is the setting’s, and a
  scenario or subgroup that changes the parameter changes the rate (item
  109).
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  has `group_item`, the item of each patient’s group, such as a
  household or a patient and their carer: in reactions to events,
  `group_count()`, `group_sum()`, `group_mean()`, `group_min()` and
  `group_max()` read the other patients of the group, and the action
  `"signal"` gives them an event, on the shared clock of `constrained`;
  the example `carers_sim` counts the carers’ quality of life (item
  252).
- [`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md)
  gives the severity of the condition as NICE measures it: the absolute
  and proportional QALY shortfall of current care (the comparator)
  against the expected QALYs of the general population of the same age
  and sex, NICE’s QALY weight of 1, 1.2 or 1.7 (other cut-offs with
  `weights`), and each strategy’s ICER and INMB with its QALYs weighted
  (D223).
  [`pex_general_qalys()`](https://pexeasy.ipen.page/reference/pex_severity.md)
  works out the general population’s expected QALYs from a country’s
  life table and utilities by age, and the general population’s QALYs
  are the new analysis setting `general_qalys` of
  [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md).
  The app’s Results page has a *Severity of the condition* card that
  works them out too, and files, the R script,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  include them.
- [`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)
  puts a set of samples into a PExEasy model, such as the posterior
  samples of a network meta-analysis or bootstrap samples of a
  regression: a table with a row per sample and a column per parameter,
  kept in the model’s new section `samples` (D127). Its parameters get
  the new distribution “samples”: in each sample of the PSA, they take
  the values of one of the set’s samples together, which keeps their
  joint distribution, whatever its shape and correlations. As hesim’s
  `custom()` does, a set with as many samples as the PSA gives each
  sample of the PSA the sample with the same number, a larger set
  samples drawn without replacement and a smaller one samples drawn with
  replacement, which the PSA’s `checks` point out. The other parameters’
  random numbers do not change, the EVPPI’s standard errors and the EVSI
  skip the sets’ draws,
  [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
  takes the quantiles of a parameter’s samples, and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks the sets. Files, links, R scripts,
  [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md),
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  include them, and the validation article runs hesim’s hip replacement
  PSA on the same 2,000 samples in both tools, with the same results for
  every sample.
- [`pex_severity_weights()`](https://pexeasy.ipen.page/reference/pex_severity_weights.md)
  gives the severity rules of NICE, the Netherlands (reference values of
  20,000, 50,000 and 80,000 euros per QALY by burden of disease) and
  Norway (six classes of absolute shortfall, 275,000 to 825,000 kroner
  per QALY) as QALY weights; `pex_severity(weights = "netherlands")` or
  `"norway"` applies them with the agency’s threshold, and the app’s
  severity card offers the three rules (D282).
- [`pex_simulate_survival()`](https://pexeasy.ipen.page/reference/pex_simulate_survival.md)
  draws censored survival data from a fitted or published curve, with
  accrual, follow-up and loss to follow-up; a cure curve’s cured never
  have the event (item 166).
- [`pex_simulation_from_log()`](https://pexeasy.ipen.page/reference/pex_simulation_from_log.md)
  builds a patient-level simulation from records of patient, activity
  and time: the chances of each next activity, the times between them
  fitted as exponential, Weibull or lognormal, and the costs and
  utilities of activities (item 249).
- [`pex_simulation_start()`](https://pexeasy.ipen.page/reference/pex_simulation_start.md),
  [`pex_simulation_step()`](https://pexeasy.ipen.page/reference/pex_simulation_start.md),
  [`pex_simulation_state()`](https://pexeasy.ipen.page/reference/pex_simulation_start.md),
  [`pex_simulation_change()`](https://pexeasy.ipen.page/reference/pex_simulation_start.md),
  [`pex_simulation_finish()`](https://pexeasy.ipen.page/reference/pex_simulation_start.md),
  [`pex_simulation_save()`](https://pexeasy.ipen.page/reference/pex_simulation_start.md)
  and
  [`pex_simulation_load()`](https://pexeasy.ipen.page/reference/pex_simulation_start.md)
  run a simulation step by step: events one at a time, up to a time or
  before a patient, the queue, the patients’ values and the resources
  seen as it goes, an input changed from now on, and the run saved to a
  file of plain data and resumed later with the same results as a run
  without a stop; the app’s card Run step by step does the same (items
  254, 258, 260).
- [`pex_slides()`](https://pexeasy.ipen.page/reference/pex_slides.md)
  writes PowerPoint slides of a model’s key results: a title slide, the
  model in brief, the base-case table, what it means, the efficiency
  frontier, and the PSA’s plane and acceptability curves, the one-way
  analysis’s tornado diagram and the scenarios’ ICERs where given.
  Tables are PowerPoint tables and plots are images; the file is written
  in base R and opens in PowerPoint and LibreOffice. The app’s Save and
  export page offers it (D323).
- [`pex_smaa()`](https://pexeasy.ipen.page/reference/pex_smaa.md) runs a
  stochastic multicriteria acceptability analysis beside the MCDA: rank
  acceptabilities, central weights and confidence factors when the
  weights are unknown, ordered or within intervals and the performance
  uncertain, also in the app’s panel of several criteria (item 234).
- [`pex_stress_test()`](https://pexeasy.ipen.page/reference/pex_stress_test.md)
  runs the model with every chosen parameter at once at the extreme
  percentile worst for a strategy, and at the one best for it; a card on
  the Sensitivity page runs it (item 175).
- [`pex_structural_psa()`](https://pexeasy.ipen.page/reference/pex_structural_psa.md)
  handles structural uncertainty: the base case and scenarios of
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  become rival model structures with weights, each PSA sample taking its
  results from one structure by its weight, so the summaries,
  acceptability curves and EVPI include the doubt about the structure;
  it also gives the exact value of knowing which structure is right. The
  PSA of every scenario has a panel for it (D297).
- [`pex_submission_tables()`](https://pexeasy.ipen.page/reference/pex_submission_tables.md)
  lays the results out as the tables of NICE’s template for company
  submissions: base-case results along the efficiency frontier
  (dominated and extendedly dominated strategies marked), pairwise
  results, net health benefit at two thresholds, the PSA’s, the one-way
  analysis’s ten largest effects and the scenarios’ where given, and the
  summary of the variables; as data frames, Markdown, HTML or Word, and
  on the app’s Save and export page (D321).
- [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  makes a survival curve from a distribution and the values of its
  parameters, such as those of a publication, with flexsurv’s
  parametrisation, their time unit and the clock of the formulas, also
  for spline curves (with their knots) and mixture or non-mixture cure
  models (D121). The curve is the one
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  gives for a fit with these estimates, ready for
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md):
  with the covariance matrix of the estimates, its parameters get the
  distributions and correlations of a fit’s for the PSA; with only their
  standard errors (`se`), they are drawn independently, with a warning
  that this can exaggerate or understate the curve’s uncertainty (D143);
  without either, they are fixed. A curve made from a flexsurv or
  flexsurvcure fit’s estimates and covariance matrix is that fit’s curve
  (see the validation article).
- [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  also takes other software’s estimates (D204): with
  `software = "survreg"` (survival’s `survreg()`, whose intercept and
  scale SAS’s PROC LIFEREG also reports), `"stata_ph"` or `"stata_aft"`
  (Stata’s `streg` in its proportional hazards and accelerated failure
  time metrics), the parameters, `cov` and `se` are the software’s
  estimates, named as the documentation or the software names them (such
  as `(Intercept)` and `Log(scale)`, or `_cons` and `/ln_p`), converted
  exactly to flexsurv’s. The app’s card *A curve from its parameters*
  has a *Parametrisation* box with each software’s distributions, boxes
  and survival function, and its note gives the converted values.
- [`pex_survival_distribution()`](https://pexeasy.ipen.page/reference/pex_survival_distribution.md)
  defines a survival distribution by its cumulative hazard as a formula
  of `t` and its parameters, its hazard taken by R’s
  [`D()`](https://rdrr.io/r/stats/deriv.html) or numerically, for
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)’s
  `custom` (item 210).
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  also reads mixture and non-mixture cure models fitted with
  flexsurvcure’s `flexsurvcure()`, with any of its links (logistic,
  log(-log), probit or identity) and the eight distributions it reads
  from `flexsurvreg()` (D110). The cure fraction becomes a normal
  parameter on the scale of the link, such as `rfs_logit_theta`, which
  the PSA draws with the other estimates from the fit’s multivariate
  normal distribution, and the formulas give each curve’s survival,
  probability per cycle and, in the new column `cure_fraction`, cure
  fraction, which [`print()`](https://rdrr.io/r/base/print.html) shows
  with its value.
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  warns that a fit with background hazards (flexsurv’s `bhazard`) gives
  a relative survival curve, of the excess hazard alone, to be combined
  with the population’s survival in the model, and marks it with
  `relative = TRUE` in `curve` (D110).
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  gives a cure model’s cure fraction with its 95% interval in the new
  element `cure_fraction`, from the normal distribution of the cure
  fraction on the scale of the link, and
  [`print()`](https://rdrr.io/r/base/print.html) shows it (D111). With
  the logistic, log(-log) or probit link, it warns of a cure fraction
  below 0.0001: the fit has stopped on its way towards a cure fraction
  of 0, so its estimate and standard error are not reliable.
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  now refuses a covariate, or a column of `newdata`, named
  `cure_fraction` in every fit, not only in cure models, as it refuses
  `survival` and `probability`, and, in a cure model, one named
  `estimate`, `lower` or `upper`, the names of the columns of its
  element `cure_fraction` (D111).
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  labels a spline curve with its number of internal knots, such as
  “spline, hazard scale, 2 internal knots”, in its label and its
  parameters’ descriptions, gives its knots in the new element `knots`
  of `curve`, and warns of a spline whose survival rises between two
  knots for any of its covariate patterns, as it is then not a survival
  curve (D112).
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  warns of a cure model with the identity link whose cure fraction is
  below 0 or above 1, as flexsurvcure allows for a group, so that its
  curve is not a survival curve; of one at exactly 0 or 1, the bound
  where flexsurvcure’s fit stops, whose standard error the PSA would
  draw from; and of one whose normal distribution gives values outside 0
  to 1 in more than 0.1% of PSA samples, which
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  warns of too (D122).
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  takes `standardize`, a data frame of people such as a trial’s
  patients, and gives standardised (marginal) curves: each curve is the
  mean of the people’s curves, with the covariates that `newdata` names,
  such as the treatment arm, set for everyone, as flexsurv’s
  `standsurv()` gives them (D219). The formulas add up a curve for each
  different combination of the people’s covariates, weighted by its
  number of people, and a cycle’s probability is that of the mean curve;
  a cure model’s cure fraction is the people’s mean, without an
  interval. A formula holds at most 5000 characters, so continuous
  covariates such as age are rounded or grouped first.
- [`pex_survival_predict()`](https://pexeasy.ipen.page/reference/pex_survival_predict.md)
  gives the survival, hazard or cumulative hazard of each covariate
  profile of a fitted curve at chosen times, with confidence intervals
  from draws of its parameters;
  [`pex_plot_survival_predict()`](https://pexeasy.ipen.page/reference/pex_plot_survival_predict.md)
  draws them (item 98).
- [`pex_survival_predict()`](https://pexeasy.ipen.page/reference/pex_survival_predict.md)
  has the type `"hazard_ratio"`: each profile’s hazard ratio against a
  `reference` profile over time, with intervals from the same draws of
  the parameters (item 119).
- [`pex_survival_predict()`](https://pexeasy.ipen.page/reference/pex_survival_predict.md)
  gives differences and ratios of survival and of restricted mean
  survival against a reference profile, the restricted mean survival and
  the times by which a share has had the event, each with intervals,
  also for standardised and cure curves (items 163, 170).
- [`pex_survival_report()`](https://pexeasy.ipen.page/reference/pex_survival_report.md)
  writes the evidence for choosing a fitted survival curve, as NICE DSU
  technical support document 14 asks: fit statistics, the curves over
  the Kaplan-Meier curve, the hazards and log cumulative hazards,
  survival at chosen years beside the Kaplan-Meier estimate, and mean
  survival, as a web page or Word document; page *6a. Fit survival
  curves* downloads it (D272).
- [`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md)
  gives the median, the mean over the time horizon and the share at its
  end of each survival curve of a PExEasy model’s results: overall
  survival and, in a partitioned survival model, each curve as the model
  used it. A partitioned survival model’s medians are solved from its
  curves’ formulas between the two cycle boundaries where the curve
  crosses 50%, except for curves built cycle by cycle with
  `surv_from_tp()`, and a Markov model’s take straight lines between the
  boundaries (D63, D143).
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  plots the curves of every strategy, and the app (on the Results page
  and under the survival curves it builds) and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  show both.
- [`pex_switching_bootstrap()`](https://pexeasy.ipen.page/reference/pex_switching_bootstrap.md)
  repeats an adjustment for treatment switching by RPSFTM, the two-stage
  method or IPCW on patients resampled within each arm, for percentile
  intervals of the hazard ratio and of the method’s own estimate (L44).
- [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  runs a threshold analysis of one parameter of a PExEasy model: the
  values at which a strategy’s incremental net monetary benefit against
  the comparator is 0, such as the highest price at which a treatment is
  cost-effective, with a sentence saying where the strategy is
  cost-effective.
- [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  and
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  also take patient-level simulations (D169), as do the app’s
  *Threshold* card and *Two-way* tab, the report and the methods: each
  value is a run of the simulation with the same patients and random
  numbers as the base case, so the net benefit changes only with the
  parameters, and a note says that other patients would move the
  thresholds, or the edges between the strategies, by their Monte Carlo
  error. A simulation’s search for a threshold stops at a millionth of
  the range. In the app, a simulation’s analysis estimates its time from
  the base case’s run and asks first when it would take more than two
  minutes, and the *Two-way* tab also offers a grid of 11 x 11 values,
  for every model.
- [`pex_thresholds()`](https://pexeasy.ipen.page/reference/pex_thresholds.md)
  lists the cost-effectiveness thresholds per QALY that HTA bodies and
  governments state or use, in England, Scotland, the Netherlands (by
  burden of disease), Ireland, the United States, Japan, Thailand,
  Brazil and Poland (a rule), with notes and sources checked in December
  2026; the app’s settings set the willingness to pay from one (D273).
- [`pex_thresholds()`](https://pexeasy.ipen.page/reference/pex_thresholds.md)
  gives Poland’s threshold, 270,624 PLN per QALY from Statistics
  Poland’s notice of 29 October 2026, where it gave none, and says that
  Ireland’s agreement with industry of 2026 names none (D395).
- [`pex_to_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md),
  [`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md),
  [`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  and
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  save and load PExEasy models as JSON, and
  [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
  exports R code that rebuilds and runs a model. A model saved before it
  is finished, such as one without a time horizon, opens again
  unchanged.
- [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
  of a patient-level simulation also builds the same model with
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)
  after the engine’s script of the base case, and writes the commented
  calls of its analyses (DSA, one-way, threshold, two-way, PSA,
  scenarios, subgroups, value of information) as for the other models
  (D245).
- `pex_to_r_script(all = TRUE)` writes one script that runs every
  analysis and writes their figures, the report, the methods and the
  workbook into a folder; a download in the app. The distributional
  analysis in the script now gives the number of patients the app uses
  (item 128).
- [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md)
  takes the outcomes `"inc_outcome"` and `"cost_per_outcome"` with
  `natural`, the name of an outcome counted in its own units, for the
  one-way analysis of its difference and of the cost of each one avoided
  or gained;
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  and
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  keep each run’s outcome totals, and
  `pex_compare_scenarios(natural = )` adds the outcome’s columns. The
  app’s DSA offers these outcomes and its scenario table shows them
  (L34).
- [`pex_transition_counts()`](https://pexeasy.ipen.page/reference/pex_transition_counts.md)
  counts the moves between states at patients’ consecutive visits, and
  [`pex_add_transition_counts()`](https://pexeasy.ipen.page/reference/pex_add_transition_counts.md)
  writes them into a Markov model as probabilities with Dirichlet
  uncertainty (item 192).
- [`pex_travel_times()`](https://pexeasy.ipen.page/reference/pex_travel_times.md)
  and
  [`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md)
  work with places given as longitude and latitude: they stopped with an
  error about dimnames, as the distances lost their matrix.
- [`pex_tree_front()`](https://pexeasy.ipen.page/reference/pex_tree_front.md)
  puts a decision tree in front of a Markov model: the tree’s end nodes
  start the cohort in the states they lead to, and its costs and QALYs
  are counted at the start, as formulas that the DSA and PSA vary (item
  248).
- [`pex_tree_node_voi()`](https://pexeasy.ipen.page/reference/pex_tree_node_voi.md)
  gives the value of knowing a chance node’s outcome before choosing, as
  if the node were moved before the decision, with each strategy’s net
  benefit given each outcome (item 217).
- [`pex_tree_policies()`](https://pexeasy.ipen.page/reference/pex_tree_policies.md)
  handles choices made inside a decision tree, such as the treatment
  after a positive test: each strategy becomes one strategy (policy) for
  each combination of branches at the decision nodes, the chosen branch
  taken by everyone who reaches it (probability 1, the others 0), so
  that the policies are compared as strategies are. The tree page’s
  *Choices made at* box does it; its note shows how a branch is taken by
  a condition, as a logic node routes people (`ifelse(age >= 65, 1, 0)`
  and `C`) (item 106).
- [`pex_tree_rollback()`](https://pexeasy.ipen.page/reference/pex_tree_rollback.md)
  rolls a decision tree back: each node’s branch probability, the share
  of the cohort that reaches it and the expected cost, QALYs and life
  years of the people who reach it; the report shows it for each
  strategy (D270).
- [`pex_trial_cea()`](https://pexeasy.ipen.page/reference/pex_trial_cea.md)
  analyses cost-effectiveness alongside a trial from each patient’s
  costs and QALYs: arm means (QALYs adjusted for baseline utility where
  given), increments with 95% intervals from a bootstrap within arms,
  the ICER, and the bootstrap as a PSA made elsewhere, so the
  acceptability curve, the cost-effectiveness plane and the value of
  information work on it (D314).
- [`pex_two_stage()`](https://pexeasy.ipen.page/reference/pex_two_stage.md)
  adjusts for treatment switching by the simplified two-stage method of
  NICE DSU TSD 16: an accelerated failure time model of the control
  arm’s survival after the secondary baseline (such as progression),
  with switching as a covariate, gives the time ratio by which switching
  changes it, and the switchers’ times without it, recensored where
  censoring times are given (L44).
- [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  runs a two-way sensitivity analysis of a PExEasy model: the strategy
  with the highest net monetary benefit over a grid of values of two
  parameters, the others at their base values, with the share of the
  grid where each strategy is optimal.
- [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  also runs a two-way PSA (D203): with `n_sim`, the other parameters are
  drawn as in the PSA, the same samples at every point of the grid, so
  the map shows the strategy with the highest expected net benefit and
  the result gives each strategy’s probability of being cost-effective
  at each point.
  [`pex_plot_twoway()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  also maps the incremental net benefit of a strategy versus the
  comparator (`show = "inmb"`) and, after a two-way PSA, the probability
  that a strategy is cost-effective (`show = "probability"`). The app’s
  *Two-way* tab offers samples at each point (with the PSA page’s seed
  and sampling, up to 300,000 runs), the three maps and their strategy;
  the report adds the probability map and the methods describe the
  samples. Not offered for patient-level simulations.
- [`pex_unit_costs()`](https://pexeasy.ipen.page/reference/pex_unit_costs.md)
  brings a table of unit costs, each with its price year, country,
  source and licence, to one price year (and, by purchasing power
  parities, one currency);
  [`pex_add_unit_costs()`](https://pexeasy.ipen.page/reference/pex_unit_costs.md)
  adds them to a model as parameters whose source records where each
  came from and how it was converted. PExEasy ships no national lists,
  whose licences and yearly updates are their own (D317).
- [`pex_uptake()`](https://pexeasy.ipen.page/reference/pex_uptake.md)
  gives a new technology’s market share in each year, rising to a peak
  over some years along an S-shaped curve, a straight line or at once;
  the app’s dialogue *Fill from market shares* fills the new mix from it
  (D268).
- [`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)
  gives the general population’s utility (EQ-5D) at each age from 0 to
  100 for men, women or both, as NICE’s Decision Support Unit recommends
  for the QALY shortfall (Technical Support Document 23, updated
  September 2026): `"uk_5l"`, the EQ-5D-5L with the UK value set of 2026
  in the Health Survey for England of 2017 and 2018 (Hernández Alava and
  Wailoo 2026), `"uk_3l"`, the EQ-5D-3L in the Health Survey for England
  of 2014 (Hernández Alava, Pudney and Wailoo 2022), and Ara and
  Brazier’s (2010) regression, with the value at 16 for younger ages
  (D226).
  [`pex_add_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)
  adds them to a model as a lookup table,
  [`pex_general_qalys()`](https://pexeasy.ipen.page/reference/pex_severity.md)
  takes a source’s name as its utilities, and the app adds them on page
  5 (Lookup tables) and offers them in the *Severity of the condition*
  card.
- [`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)
  and
  [`pex_add_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md)
  have the EQ-5D-3L norms of Argentina, Denmark, France, Germany, Italy,
  the Netherlands, Spain and the United States by age group, valued with
  each country’s time trade-off value set (Janssen et al. 2019), for
  utilities that fall with age and the QALY shortfall outside the UK
  (D281).
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  also warns about mistakes that leave a PExEasy model valid but change
  its results: parameters, calculations or tables that no formula uses,
  a dead state with a cost or a utility per cycle, a state people stay
  in with a utility of 0, a state no one is ever in, strategies that
  give the same results, and a normal distribution that gives values
  below 0 in the PSA for a parameter above 0 (other than one used where
  negative values are valid, such as inside
  [`exp()`](https://rdrr.io/r/base/Log.html), as a coefficient of a
  spline curve or as a Gompertz shape, and in a simulation’s items,
  resources and reactions, directly or through items, such as the mean
  of [`qnorm()`](https://rdrr.io/r/stats/Normal.html) or a coefficient
  of [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) on
  the log scale). The warnings show on the app’s Check step and in the
  report (D67).
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  checks the calls of WARDEN’s
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) in a
  simulation’s items and reactions before the run: the distribution, one
  of WARDEN’s twelve in quotes; the coefficients it needs (“weibull”
  two, “gengamma” three) and those it does not use, which WARDEN ignored
  without a word; `beta_tx` for “beta” and “poisgamma”, which do not use
  it; the other arguments, matched by their full names only, so that
  `beta = 0.8` was dropped without a word by eight of the distributions
  and stopped “lnorm” and “norm” in R’s words (“mvnorm” takes `tol` and
  `empirical`, “poisgamma” `obs_time` and `t_reps`, each once); and the
  numbers written in the formula: `n_chosen` a whole number of 1 or more
  (0 gave no time), a standard deviation, a covariance, the shapes of
  “beta” and the rate of “poisgamma” not below 0, its `theta` above 0,
  `beta_tx` above 0 where its log is taken and the others finite
  numbers, where text stopped R’s draws, `TRUE` was taken as 1 and a
  standard deviation below 0 gave `NaN`; a seed that
  [`set.seed()`](https://rdrr.io/r/base/Random.html) takes; and no
  `empirical = TRUE` for one time, which gave `NaN`. A distribution
  given by a formula is checked by WARDEN as the simulation runs, and
  the arguments that depend on it are not checked; values given by
  formulas are not checked either, as R’s draws give `NaN` with a
  warning or stop in R’s words (D126).
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  refuses, in the formulas of a patient-level simulation, a
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) whose
  `dt` is 0 or below, whose `max_time` is 0 or below or `Inf`, whose
  `start_time` is below 0 or not before `max_time`, or that takes more
  than a million steps of `dt` from `start_time` to `max_time`, which
  can take hours: numbers before the run, other formulas as they run
  (D115). It no longer warns about
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md)’s
  steps, as PExEasy’s
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) is
  exact (D171, D232).
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  and [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)
  check the values of a patient-level simulation that reach WARDEN’s
  compiled code (D125): an event’s time must be one number (`Inf` if it
  does not happen), the arguments of
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) and of
  the conditional quantiles
  ([`qcond_exp()`](https://pexeasy.ipen.page/reference/qcond_exp.md) and
  the others) numbers, with
  [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md)’s
  `prevsurv` and `cursurv` one value or as many as its `luck`, which it
  would otherwise read past their end, and its `condq` `TRUE` or
  `FALSE`, and each outcome one number. Such values written in a
  formula, and a missing or unknown argument of these functions, are
  refused before the run at their row; other values stop the run with a
  message that gives the value with the run, strategy, patient and
  event. Before, text stopped WARDEN’s compiled code with Rcpp’s “Not
  compatible with requested type” (or made R abort in a debug build),
  `TRUE` was taken as time 1, two values made an unknown event or
  changed no event without a word, and `condq = NA` was taken as `TRUE`.
  A reaction’s time that has a name, such as `c(a = 5)`, now schedules
  or moves its event.
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  and [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)
  check the values that a patient-level simulation gives WARDEN’s R
  helpers and random streams (D126): the number the action
  “set_random_n” sets must be one number from 0 to 1, the amount
  `shared_add()` adds one finite number or `TRUE` or `FALSE`, and
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)’s `from`
  and `to` one finite number each, its `by` one number above 0 and its
  `discount` one number of 0 or more and below 1, and `random_n()` stops
  the run when no number has been drawn from or set for its stream. Such
  values written in a formula are refused before the run at their row;
  others stop the run with a message that gives the value with the run,
  strategy, patient and event, and that says, for an
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) whose
  `to` is `next_event_time()`, that `next_event_time()` gives no time at
  a patient’s last event. Before, text as
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)’s
  discount stopped WARDEN’s compiled discounting (or made R abort in a
  debug build), a step below 0 gave other numbers without a word, two
  values, `TRUE` or no value as a stream’s number went on without a
  word, and a shared value took two values, `NA`, `Inf` or no value; the
  other mistakes stopped in R’s words.
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  and [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)
  check each item of a patient-level simulation that is kept for each
  patient (`output = TRUE`) at the start and after the reactions that
  set it: it must be one number, `TRUE`, `FALSE` or `NA`, or the run
  stops at that patient with its value. An item whose number of values
  changed from patient to patient, such as the times of a patient’s
  recurring events, stopped the run at its end with data.table’s “Some
  items of .SDcols are not column names” (D130).
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about a simulation’s items and reactions that draw with
  “poisgamma” in WARDEN’s
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md), or
  with
  [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md),
  without `obs_time`: the draw gives the times of the events up to
  `obs_time`, 1 when it is not given, so the events after the first year
  are left out (D130).
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns about a strategy’s moves out of a state whose
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  calls name different ways out, such as a move that leaves one out
  (D142, D143): every move with a call should name each set of ways that
  another move of the state names, its own first, so that the moves’
  shares add up; the first year’s ways and the later ways of a state
  whose moves differ in the first year there are two such sets.
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  checks printed with some of their columns, such as
  `ch[, c("section", "message")]`, print their rows as a data frame,
  where they printed “0 errors and 0 warnings:” and no rows.
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  refuses a general population’s table with a second key (such as sex)
  for the risk of death or the utilities, which
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) stopped
  on with an internal message (“invalid argument to unary operator”):
  the message asks for the cohort’s own table, for a mix of men and
  women each age’s value weighted by their shares (D384).
- [`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md)
  runs black-box checks of a PExEasy model, as in published verification
  checklists such as TECH-VER (D224): the model run again with every
  utility set to 1 (QALYs must equal life years), every cost set to 0
  (costs must be 0) and no discounting (discounted results must equal
  undiscounted ones), and checks of QALYs above life years, people still
  alive at the end of the time horizon, life expectancy above the
  general population’s (with a country and an age), strategies with the
  same results, strategies that still differ in health with the
  treatment effects at their null values (`effects`), the PSA’s draws
  away from the parameters’ values and, given a PSA, mean results more
  than 5% away from the base case. Each check passes, asks for a look or
  fails; a decision tree gets the checks that need no time and a
  simulation only that of the PSA’s draws. The app’s Check step runs
  them (*Verification checks*) and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  shows them (`verify`).
- [`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md)
  also compares, with a country and an age, each strategy’s quality of
  life (its undiscounted QALYs per undiscounted life year) with the
  general population’s at that age by the UK’s EQ-5D-5L norms of
  [`pex_utility_norms()`](https://pexeasy.ipen.page/reference/pex_utility_norms.md),
  and asks for a look where it is above them (D241); a model whose QALYs
  are its life years (every utility 1) does not run the check.
- [`pex_voi_by()`](https://pexeasy.ipen.page/reference/pex_voi_by.md)
  gives the EVPI, and the EVPPI of chosen parameters, of each scenario
  of
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  or each subgroup of
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md);
  the app shows each scenario’s and subgroup’s EVPI beside their PSA
  (D295).
- [`pex_voi_check()`](https://pexeasy.ipen.page/reference/pex_voi_check.md)
  shows the regression behind an EVPPI or an EVSI: fitted values,
  residuals and the share of variance explained, with plots of the
  residuals against the fitted values and of their normal quantiles; in
  the app under the value of a study (item 127).
- [`pex_write_results_json()`](https://pexeasy.ipen.page/reference/pex_write_results_json.md)
  writes every table of results to one JSON file for dashboards and
  scripts, also as a download beside the workbook (item 235).
- [`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
  writes a PExEasy model and its results to an Excel workbook (.xlsx),
  in base R: an About sheet that lists the others, the settings, a sheet
  for each part of the inputs, the base case (results, the comparison
  with the comparator, the full incremental analysis, costs by category,
  results by state, the cohort trace and each cycle, or a tree’s paths
  or a simulation’s patients), its checks, and the DSA, scenarios and
  PSA samples when they are given (D227). Numbers are written in full,
  missing values blank and text as text, never as a formula. The app’s
  Save page offers the workbook with the analyses that are up to date;
  for a model with errors it holds the inputs and says why there are no
  results.
- [`pex_write_xlsx()`](https://pexeasy.ipen.page/reference/pex_write_xlsx.md)
  writes a live workbook with `live = TRUE`, and the app’s Export page
  has a button for it: sheets of Excel formulas that compute the base
  case of a Markov model, a partitioned survival model or a decision
  tree as PExEasy does (each parameter’s value used, the calculations,
  the tables, each cycle’s time and discount factors, a sheet per
  strategy with its transitions or curves, values and trace, and the
  results), with transitions as probabilities or yearly rates (the
  matrix exponential and the exact time in each state on a sheet of
  matrices), states that track the time spent in them, the general
  population’s risk of death and utilities by age, cycles of several
  lengths, curves built cycle by cycle and every function of a formula
  (spline, generalised F and fractional polynomial curves,
  [`digamma()`](https://rdrr.io/r/base/Special.html) and
  [`qpois()`](https://rdrr.io/r/stats/Poisson.html) included, and the
  non-central beta by macro functions that compute it as R does: such a
  workbook is an .xlsm with a VBA module, whose code is also on its
  sheet Macro code, and the app’s live download names it so), and with
  `dsa` or `psa` the one-way analysis and the PSA re-run by Excel’s data
  tables on PExEasy’s own runs and samples (with the acceptability
  curve, the EVPI, and on Live EVPPI the EVPPI of every parameter that
  varies and of each parameter group by binning and by a linear
  regression, two of
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)‘s
  methods, so that its numbers are those of
  `pex_evppi(method = "binning")` and `pex_evppi(method = "linear")`,
  not of the default smooth regression, and with `evsi`, a result of
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) for a
  study that informs one parameter, Live EVSI: its EVSI at each study
  size by the Gaussian approximation with a linear regression, an
  alternative to PExEasy’s own methods whose numbers it shows beside,
  its sizes and inputs live; the app’s live download includes the EVSI
  estimated in the app), with `twoway` and `threshold` the two-way
  analysis of
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md) by
  two-way data tables (the best strategy and the net benefits against
  the comparator at each point; a two-way PSA’s samples as PExEasy’s
  numbers) and the threshold analysis of
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md),
  its curve by a data table and its thresholds found again by the macro
  PEX_RunThreshold as
  [`uniroot()`](https://rdrr.io/r/stats/uniroot.html) refines them (the
  workbook is then an .xlsm), with `scenarios` and `subgroups` (a new
  argument, which also puts the subgroups’ results on a sheet) the runs
  of
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  and
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  by data tables (a cell picks the run, and each parameter, calculation,
  discount rate, time horizon, within-cycle correction and discount
  timing or steps that a run changes follows it, the cycles written to
  the longest time horizon; each strategy’s costs, QALYs and life years,
  net benefits, the best strategy and the ICERs in every run, and the
  subgroups’ population by their shares; in a simulation by the macros
  PEX_RunScenarios and PEX_RunSubgroups), as the app’s live download
  does with the analyses run in the app, the budget impact of a model
  with a budget table (as
  [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  gives it, with its price changes and scenarios), the severity weights
  of
  [`pex_severity()`](https://pexeasy.ipen.page/reference/pex_severity.md),
  with `dcea` the distributional analysis of
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) and
  with `mdp` the best policy of
  [`pex_mdp()`](https://pexeasy.ipen.page/reference/pex_mdp.md) (its
  backward induction from each strategy’s rewards per state and cycle,
  with the policy and each strategy run forward; the app’s live download
  includes the best policy it found, and a policy by what is seen from
  [`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md) or
  learned by [`pex_rl()`](https://pexeasy.ipen.page/reference/pex_rl.md)
  is written as numbers), a result of
  [`pex_access()`](https://pexeasy.ipen.page/reference/pex_access.md)
  (its inputs on Live places and its travel times, each area’s facility
  and minutes and the access overall and by region on Live access, the
  travel times along straight lines by formulas, and along a road
  network or within the facilities’ capacities by the macro
  PEX_RunAccess, PExEasy’s shortest paths and transportation problem
  ported; the app’s access page has a button for it), a policy learned
  by [`pex_rl()`](https://pexeasy.ipen.page/reference/pex_rl.md) (Live
  RL: the macro PEX_RunRL learns it again with R’s own random numbers,
  the Mersenne-Twister seeded as
  [`set.seed()`](https://rdrr.io/r/base/Random.html) seeds it, and the
  policy’s value, regret and agreement follow by formulas), a policy by
  what is seen from
  [`pex_pomdp()`](https://pexeasy.ipen.page/reference/pex_pomdp.md)
  (Live POMDP: the macro PEX_RunPOMDP works it out again, its beliefs,
  backups and the cohort followed as PExEasy does, with the values and
  the value of knowing the state by formulas), and a system dynamics
  model from
  [`pex_sd_model()`](https://pexeasy.ipen.page/reference/pex_sd_model.md)
  (its own workbook, with a sheet per strategy that solves the model
  step by step as
  [`pex_sd_run()`](https://pexeasy.ipen.page/reference/pex_sd_run.md)
  does, by Runge-Kutta’s method or Euler’s, a column for each level of a
  value and the delays and smooths as stocks of their own; the app’s
  system dynamics page has a button for it), and a Bayesian network or
  influence diagram from
  [`pex_network()`](https://pexeasy.ipen.page/reference/pex_network.md)
  (its own workbook, with each chance node’s probabilities, noisy-OR and
  noisy-MAX nodes included, the joint table, the query of
  [`pex_network_query()`](https://pexeasy.ipen.page/reference/pex_network_query.md)
  with evidence as likelihoods, and an influence diagram’s decision tree
  rolled back as
  [`pex_network_solve()`](https://pexeasy.ipen.page/reference/pex_network_solve.md)
  rolls it back, with the policy and each strategy; the app’s network
  page has a button for it), and a patient-level simulation (an .xlsm
  whose macro PEX_RunSimulation runs it again from the workbook’s inputs
  with WARDEN’s event queue, reactions and discounting (outcomes counted
  per cycle or backward included,
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) and
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) stepping
  through time as WARDEN does, clocks in months, weeks or days, patients
  who arrive over time, patients drawn from the patient data, tables
  read by the calculations, changes at set times and patients who share
  resources, run on one clock as the constrained engine runs them, with
  resources of units (their queues, a unit passed to the next in line,
  patients who leave the queue, pre-emptive resources and units that
  change at set times), group sessions, shared values and linked
  patients (their groups, group functions and signals)), replaying the
  random numbers of PExEasy’s run, those of random streams, of
  [`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md) and
  [`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md)
  and of draws with probabilities included, from the sheet Random
  numbers: with the inputs as written it gives PExEasy’s results patient
  by patient, and when an input changes a draw’s parameters it makes the
  draw again from the number’s place in its distribution, as R does for
  most draws, and draws past those of PExEasy’s run (a patient who lives
  longer) from the patient’s own random number stream as R makes them;
  the app’s live download gives it, and what the macro does not run
  (resources in a model that is not constrained) is refused with a
  message; with a PSA, Live PSA holds each sample’s results as PExEasy’s
  PSA gave them, each sample with its own random numbers, and the macro
  PEX_RunPSA runs the samples again with the base case’s random numbers
  (an alternative whose results differ by chance; Live PSA then uses
  them), and with a DSA the macro PEX_RunDSA runs its runs again with
  the base case’s random numbers, as PExEasy’s analysis does, giving its
  results, as PEX_RunTwoway and PEX_RunThreshold do for a two-way and a
  threshold analysis, with the summary, the acceptability curve, the
  EVPI and Live EVPPI as formulas that follow the threshold); a tree in
  front of a Markov model and treatment sequences are written as the
  Markov models they make; linked to the inputs on the parameters,
  tables and states sheets and to the discount rates and threshold in
  Settings, so that a change of an input changes the results. Each
  formula cell also holds PExEasy’s own value; LibreOffice’s
  recalculation of every example, and of models made from them for what
  they do not use, matches PExEasy’s to 13 significant digits or more.
  What the live sheets do not write yet is refused with a message
  (D384).
- `pex_write_xlsx(live = TRUE)`: a simulation’s macro makes R’s gamma,
  beta, Poisson, binomial and negative binomial draws (and WARDEN’s
  [`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md)
  and [`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md))
  as R does, from R’s state before each one where an input changes its
  parameters, and seeded draws from their seed’s stream, so that its
  one-way, two-way, threshold and scenario runs give PExEasy’s results
  for these models too (a changed gamma or beta draw stopped it before);
  patients who share resources keep their own random streams, and the
  status line counts any part of a patient’s draws that went out of step
  with R’s (D396).
- `pex_write_xlsx(live = TRUE)`: a simulation’s macro gives each event
  its own random numbers where the model does, keeps each patient’s
  draws apart on one clock (patients drawing in reactions on one clock
  got each other’s numbers), and starts a part of a patient’s events
  that drew nothing in PExEasy’s run where R’s stream for it starts
  (D397).
- [`pick_value()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  reads a value by its position among values given in order, such as a
  cost for each year after diagnosis: a parameter that is a vector, each
  element with its own distribution, in every formula and in simulations
  (item 224).
- [`plogis()`](https://rdrr.io/r/stats/Logistic.html) and
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html) of one value can be
  used in the formulas of PExEasy Markov and partitioned survival
  models: they turn a logit or a probit into a probability, such as
  `plogis(b0 + b_age * age)` for a risk from a logistic regression or a
  cure fraction estimated on the logit scale (D110). Normal parameters
  inside them, as inside [`exp()`](https://rdrr.io/r/base/Log.html), are
  not flagged by
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  check of parameters that turn negative.
- `qpiecewise(u, times, rates, from, hr)` in the formulas of PExEasy’s
  patient-level simulations gives the time to an event whose yearly rate
  changes at given times, such as death by a life table’s ages (D237;
  D149): `rates[k]` from `times[k]` until the next time, the last rate
  after the last time, each times a hazard ratio, from the time `from`,
  as the quantile `u` of its distribution. A rate of `Inf` is certain
  death there, and the time is `Inf` where the rates are 0 from some
  time on.
- [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) in the
  formulas of PExEasy’s patient-level simulations also takes the
  distribution “weibullPH”, the Weibull curve of proportional hazards in
  flexsurv’s parametrisation, whose cumulative hazard is `b` times the
  time to the power `a`, so a hazard ratio multiplies `b`: a covariate
  that changes over time enters as `b * exp(beta * x)`, with `x` a
  formula of the time `at` (WARDEN’s
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) takes
  it, although its help does not list it). As for the other
  distributions but “exp”,
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns of a `dt` above 0.1 (D115). The help of
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md), in
  the app and in
  [`?pex_model`](https://pexeasy.ipen.page/reference/pex_model.md), says
  what `a` and `b` are for each distribution.
- [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) in the
  formulas of PExEasy’s patient-level simulations has its luck and its
  parameters `a` and `b` checked, where WARDEN’s
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) takes
  any value and gives for some, without a word, a time the curve does
  not give (a standard deviation of 0 gives about the median, a rate of
  `Inf` the start time), and for text an unclear error: each must be one
  finite number, the means of “lnorm” and “norm” of any sign, the rates
  of “exp” and “gompertz” and the scale of “weibullPH” 0 or more (a
  hazard of 0 until the formula changes it) and the other parameters
  above 0, a Gompertz shape too, as WARDEN gives no time for a shape of
  0 or below; the luck must be 0 or more and below 1. Numbers written in
  a formula are checked before the run, by
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md),
  other formulas as the simulation runs: the luck and the steps by
  PExEasy at each call, and `a` and `b` by
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) itself
  at each step, with an error that names the parameter, what it is for
  the distribution, the value and the time, such as
  `qtimecov() with "exp": a (the rate) must be a finite number of 0 or more, not -0.05, at time 3.`
  (D238), at no cost to the run, where PExEasy’s own checks at each step
  added 7% to 39% to it.
- [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
  and
  [`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
  open the PExEasy app. A model can be a Markov model, a partitioned
  survival model, whose survival curves are entered in place of the
  transitions, or a decision tree (D119), whose nodes and diagram are in
  step *3. Tree*, the probabilities of its branches in *6.
  Probabilities*, the costs, QALYs and life years of its nodes in *7.
  Costs and effects* and its paths under *Results*, and *Start a new
  model* builds the outline of a model from its type, health states (or
  a tree’s nodes), strategies and, with cycles, cycle length and time
  horizon. Every change to a model can be undone and redone, renaming a
  parameter, calculation or table updates the formulas and scenarios
  that use it, scenarios are edited and run and thresholds are found
  under *Sensitivity*, the value of information of the PSA can be shown
  for the people the decision affects, and *Save and export* downloads a
  report of the model with the analyses that are up to date. In the
  tables, text typed while the app draws a table again is kept, an
  emptied name is refused rather than deleting its row, and a change
  made to rows that the app has replaced meanwhile (after Undo, for
  example) is refused with a message rather than saved in the wrong rows
  (D119).
- [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md):
  the box *Numbers of patients* of repeated runs, and the box of a
  study’s sizes for the EVSI, asks for a number when it holds only
  separators, such as a comma, where *Run repeated runs* closed the app.
- [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md):
  the app’s CSV files (results, PSA samples and simulated patients)
  write text that starts with `=`, `+`, `-`, `@`, a tab or a carriage
  return after an apostrophe, so that a spreadsheet shows it as text
  rather than taking it for a formula, which can open links or run
  commands (a strategy named `=HYPERLINK(...)` in a model someone
  shared); numbers are written as before.
- [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) and
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)
  of PExEasy’s simulation engine (adapted from WARDEN) give each
  simulation and each patient random numbers of their own (D103): from
  the state that `set.seed(seed)` gives, a simulation’s own draws start
  at a substream of its own and each patient draws from a stream of its
  own
  ([`parallel::nextRNGStream()`](https://rdrr.io/r/parallel/RngStream.html),
  the streams before each simulation’s patients found at once rather
  than one patient at a time), its events from the same numbers in every
  strategy, in place of WARDEN’s seeds, which gave consecutive patients
  related numbers (correlations up to 0.47 between their draws) and let
  a run’s patients draw the numbers of the next run’s (with seed 1,
  1,981 of 2,000); PExEasy’s version of hesim’s hip replacement example,
  which gave 7% and 11% more revisions than hesim, now agrees with hesim
  within chance and with a plain R simulation of it within a standard
  error. The constrained engine keeps each patient’s stream between its
  events, so a patient whose events come in the same order draws the
  same numbers with or without resources, and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  warning about draws in a constrained model’s reactions now says that
  waits can change which of a patient’s numbers each event gets.
  Simulations therefore give other numbers than WARDEN’s own, while
  WARDEN’s article code run in PExEasy still gives PExEasy’s results
  exactly, and the R script of a simulation says so. Any whole number
  from -2,147,483,647 to 2,147,483,647 works as a seed, as
  [`set.seed()`](https://rdrr.io/r/base/Random.html) takes it, and
  [`validate_model()`](https://pexeasy.ipen.page/reference/validate_model.md)
  refuses other seeds: a PExEasy simulation takes a seed from 1 to
  2,147,483,647, where the old seeds refused large seeds for large
  simulations (above 6 for a million patients). `parallel`, which comes
  with R, joins the packages PExEasy imports.
- [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) and
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)
  stop a simulation at a patient’s 100,001st event in a strategy, saying
  that a reaction may schedule events again and again or that no event
  may end the simulation, as death does, where they ran for ever; a
  PExEasy simulation says where it stopped (the strategy, patient, event
  and time), and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md),
  which runs a simulation, stops there too.
- [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) and
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)
  give each patient’s number as `pat_i` in the model’s expressions; `i`,
  its older name, still works, and both are reserved names. PExEasy’s
  simulations and their R scripts now write `pat_i` (item 90).
- [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) and
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)
  take `event_streams`, the names of the events whose reactions draw
  from streams of their own (D397).
- [`surv_blend()`](https://pexeasy.ipen.page/reference/surv_blend.md)
  and
  [`blend_weight()`](https://pexeasy.ipen.page/reference/surv_blend.md)
  blend a trial’s survival curve into long-term data over a window of
  time, S1^(1 - w) S2^w with a beta-shaped weight (Che, Green and Baio
  2023), for the formulas of any model (D301).
- [`surv_exponential()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_gamma()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_gengamma()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_gompertz()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_loglogistic()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_lognormal()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`surv_weibull_ph()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  give the survival function S(t) of the usual parametric curves with
  flexsurv’s parameters, for the curves of PExEasy partitioned survival
  models and in R.
- `surv_from_tp(p)` builds a survival curve of a PExEasy partitioned
  survival model cycle by cycle, from `p`, the probability of leaving
  the curve in a cycle, evaluated as the transitions of a Markov model
  are: 1 at the start and, at the end of each cycle, the product of 1 -
  `p` over the cycles so far (D129). It is how a curve keeps the hazard
  at or above that of the general population,
  `surv_from_tp(max(tp_weibull(time, cycle_length, shape, scale), p_gp))`
  with `p_gp` read from a life table, adds the population’s hazard to a
  relative survival curve,
  `surv_weibull(time, shape, scale) * surv_from_tp(p_gp)`, or lets a
  treatment’s effect wane,
  `surv_from_tp(apply_hr(tp_weibull(...), waning_hr(...)))`. Built from
  a curve’s own probabilities it is the curve itself. It can be used
  only in the curves of partitioned survival models:
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  refuses it elsewhere, and a run stops at a cycle whose `p` is not
  between 0 and 1. The methods describe how such a curve was computed,
  and the validation article compares the curves with heemod’s `join()`
  and `add_hazards()` and with a loop over the cycles in R.
- [`surv_pwexp()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`tp_pwexp()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  give a piecewise exponential curve and its transition probability in
  formulas, the times and the hazards written as `c(...)` (D269).
- [`surv_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`tp_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  give the survival and the probability of an event in a cycle from
  Royston-Parmar spline curves, as flexsurv’s `flexsurvspline()` fits
  them on the hazard, normal and odds scales. In PExEasy formulas the
  coefficients and the knots are each written as `c(...)`, the only
  place where formulas allow [`c()`](https://rdrr.io/r/base/c.html), and
  each PSA sample keeps its own coefficients, so they can be drawn with
  the fit’s covariance matrix. The functions agree with flexsurv’s
  `psurvspline()`, and a partitioned survival model with spline curves
  agrees with heemod and hesim.
- [`test_positive()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
  [`ppv()`](https://pexeasy.ipen.page/reference/pex_conversions.md) and
  [`npv()`](https://pexeasy.ipen.page/reference/pex_conversions.md) give
  Bayes’ revision of a probability by a test, the probability of a
  positive result and the positive and negative predictive values from
  the prevalence, sensitivity and specificity, in every formula, for the
  branches of a test in a decision tree (item 106).
- [`tp_exponential()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_gamma()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_gengamma()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_gompertz()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_loglogistic()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_lognormal()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`tp_weibull_ph()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  give the probability of an event in a cycle from a parametric survival
  curve, 1 - S(t + h) / S(t), with flexsurv’s parameters. They work in
  PExEasy formulas (with `time`, or `time_in_state` for a curve that
  starts on entering a state) and in R.
- [`tp_weibull_prob()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`surv_weibull_prob()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  give the Weibull of a chosen shape whose probability over a period is
  a given one, for turning a fixed probability into a hazard that
  changes with time (item 212).
- [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md),
  WARDEN’s hazard ratio that wanes, can be used in the formulas of
  PExEasy Markov and partitioned survival models (D129):
  `waning_hr(base_hr, time_on_tx, start, duration, type)` is `base_hr`
  until `start`, then goes to 1 at `start + duration`, linearly
  (`"linear"`, the default), linearly on the log scale (`"exponential"`)
  or at once at `start` (`"instant"`). It takes the values of all runs
  and cycles at once and gives WARDEN’s value for each. Read at the
  middle of a cycle, as in
  `apply_hr(p_death, waning_hr(hr, time + cycle_length / 2, 3, 2))`, an
  effect that stops at year 3 stops in the cycle that starts at year 3;
  read at `time`, it lasts a cycle longer. A hazard ratio below 0 (or
  not above 0 with `"exponential"`), a duration below 0, values that are
  not numbers and other types are refused.
