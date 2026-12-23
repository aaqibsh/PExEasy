# Changelog

## PExEasy 1.0.0

- PExEasy is a new, standalone package for PEx Easy. It includes the
  code of WARDEN 2.0.6 by Javier Sanchez Alvarez and contributors (its
  discrete event simulation engine, helpers, datasets and articles),
  credited as an author and copyright holder, unchanged except that its
  compiled code is registered under PExEasy’s name;
  `system.file("COPYRIGHTS", package = "PExEasy")` lists the files and
  `citation("PExEasy")` cites both packages. Scripts exported by PEx
  Easy now load PExEasy, and WARDEN’s history of changes is in
  `inst/NEWS-WARDEN.md`.
- PEx Easy is a new point-and-click browser app and R interface for
  building, checking and running Markov cohort (discrete-time,
  discrete-state) and partitioned survival cost-effectiveness models,
  with deterministic, one-way and probabilistic sensitivity analyses.
  `shiny` (\>= 1.11.0), `bslib` and `jsonlite` are new suggested
  packages, needed only by the app and for saving models; `graphics` and
  `grDevices` (part of base R) are now imported.
- PEx Easy also runs in the web browser with nothing to install.
  `tools/build_pexeasy_web.R` builds it as a static web app with
  Shinylive and webR, and the pkgdown workflow publishes it at `app/` on
  the package website, linked from the menu. Its *Share as a link* card
  creates links that open a model in it.
- PEx Easy installs from R-universe with one line of R, which the README
  and the web version’s dialog for running a simulation give, with the
  packages its app needs from CRAN: a ready-made copy, which needs no
  compilers, for recent versions of R. Where R-universe has no
  ready-made copy (an older version of R, or Linux), R builds PEx Easy,
  as installing it from GitHub with `remotes::install_github()` always
  does (D153).
- The new article *About PEx Easy* on the package’s website gives the
  information a public release needs: how finished PEx Easy is and its
  known limitations, how data is handled in the web version (nothing a
  visitor opens is sent anywhere; GitHub, which hosts the site, records
  visits’ IP addresses) and in R, what the results may be used for (they
  come with no warranty and should be checked by someone who knows the
  methods), where to report a problem (GitHub’s Issues, never with
  patient data or confidential models, or <support@ipen.page> for
  anything private), who made PEx Easy (Claude, from the ideas of
  Muhammad Aaqib Shamim), the license and credits, and how to run the
  app on a shared server, with a limit on the time and memory of each R
  process. The README gives each part in short, and the repository’s
  forms for problems and ideas ask that no patient data or confidential
  model be posted.
- The new article *PEx Easy: checks against published models and other R
  packages* compares PEx Easy, number by number, with the published HIV,
  hip replacement and Sick-Sicker analyses, with WARDEN’s discrete event
  simulation engine (as a cohort and as microsimulations, one of them
  with a risk that depends on the time spent in a state) and with heemod
  (including its `state_time`, survival curves, partitioned survival
  models and open cohorts for the budget impact), hesim (including a PSA
  with correlated parameters and partitioned survival models), flexsurv
  (survival curves read from its fits and fitted by PEx Easy), mgcv (the
  EVPPI regression), dampack, BCEA and rdecision (decision trees, with
  their one-way and threshold analyses, and Markov models with their
  PSAs: Sonnenberg and Beck’s prosthetic heart valve, the HIV model and
  Dong and Buxton’s knee replacement), and explains the conventions that
  make tools disagree. `tools/pex_crossvalidate.R` reruns every
  comparison.
- WARDEN’s article *Example for a Markov Model*, on the package’s
  website, now counts each cycle’s costs and QALYs back to the previous
  event (`run_sim(accum_backwards = TRUE)`), as each cycle event sets
  those of the cycle that has just ended; counted forward, as in
  WARDEN’s own article, its totals counted the starting cohort twice and
  left out the last cycle (4.90 instead of 4.00 undiscounted QALYs
  without the intervention), and a note at its top says so (D45). The
  example `pex_example("warden_markov")` counts the same way, with
  `pex_settings(accumulate = "backward")`, and its description says why,
  in place of a wrong cause.
- In the PEx Easy app, “Add a copy” on the Strategies page copies any
  strategy, with all its transitions and values, under a new name, to
  model a new treatment that resembles an existing one.
- In the PEx Easy app, the new step 6a *Fit survival curves* fits
  survival curves without code, to patient data read from a CSV or
  tab-separated file or to patient data rebuilt from a published
  Kaplan-Meier curve whose points and numbers at risk are pasted in. It
  lists the curves by AIC with a plot of the curves or of their hazards
  to the end of the time horizon, or of the groups’ log cumulative
  hazards, and adds the chosen curve’s parameters and correlations to
  the model, with or without its formula as the curve of a state or as a
  transition. It names the line of the file or of the pasted text that
  it cannot read, and it refuses numbers written with a decimal comma.
- In the PEx Easy app, step 6a *Fit survival curves* also fits mixture
  and non-mixture cure models, in both views (D111): with *Cure
  fraction* set to one of them, it fits each distribution as a cure
  model, whose curve levels off at its cure fraction, and the table
  under *Add to the model* gives each group’s cure fraction with its 95%
  interval.
- In the PEx Easy app, step 6a *Fit survival curves* also fits
  Royston-Parmar spline curves, in both views (D112): under *Spline
  curves*, the hazard, odds and normal scales, and under *Internal
  knots*, 1 to 5 knots (1 and 2 at first). Each scale ticked is fitted
  with each number of knots ticked, beside the distributions ticked;
  with a cure model, which splines do not have, the choices are hidden.
- In the PEx Easy app, step 6a *Fit survival curves* has a new card *A
  curve from its parameters*, in both views (D121): it makes the curve
  [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  makes from parameters a publication gives, with the distribution’s
  survival function written beside its boxes, a mixture or non-mixture
  cure fraction with its link, a spline’s knots and coefficients, and an
  optional covariance matrix pasted in. Its note gives the curve’s
  median and its survival at the end of the time horizon, to check
  against the publication, and its plot runs to the end of the time
  horizon. The curve is then the first choice under *Add to the model*,
  beside the fitted curves.
- In the PEx Easy app, step 6a *Fit survival curves* reads a published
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
- In the PEx Easy app, step 6a *Fit survival curves* traces a published
  Kaplan-Meier curve off its figure with one click, in both views
  (D128): once the axes are set, *Trace a curve* shows the part of the
  figure it looks at as a dashed box, and a click on a curve there
  follows it by its color, both ways, across marks of censoring and
  where other curves cross it, and adds both ends of each drop as one
  change that *Undo* takes back; a last drop to the time axis, where it
  lies at survival 0, ends at survival 0. Its note gives the times
  traced and the drops and points added, and, where the curve is lost,
  where to click on. Tracing needs an upright figure, within half a
  degree. Curves drawn in dashes, or in the color of another curve, are
  best read by clicking their points, and a curve beside one of a close
  color, such as black beside gray, is worth checking where they meet.
- In the PEx Easy app, step 6a *Fit survival curves* takes the first
  line of pasted points as a header only when none of its values begins
  like a number (a digit, or a sign or a decimal point before one), in
  every version of R: a first point mistyped in both columns, such as
  `1e 0.9o`, is refused with its line’s number, where R 4.4.1 and later,
  which read `1e` as missing, had it dropped as a header. A header whose
  first name begins with a digit is refused the same way, to be deleted.
- In the PEx Easy app, a model file now brings back the whole session,
  so a model can be built and analyzed over several visits: *Save*, at
  the top of every page, saves the model with the choices made on the
  analysis pages (the PSA’s number of samples, seed, highest threshold
  and scenario, the parameters, strategy and ranges of the threshold and
  two-way analyses, the population of the value of information, the cost
  categories of the budget impact and the number of runs and numbers of
  patients of a simulation’s repeated runs), and opening the file shows
  them again. While the model has changes that are not saved, the button
  is marked, opening another model asks first and the browser asks
  before the page is closed.
- In the PEx Easy app, a model opened just after the app starts, or
  while the app is busy (as the web version often is), is no longer
  marked as changed, with steps of *Undo* through broken versions of it,
  and the app’s own choices on the analysis pages are no longer saved
  with it as the user’s: the app no longer takes the browser’s late
  reports of the values it put on the page for edits. Nor is a model
  with a line break in its name or description marked as changed when
  opened, and the box of the patients’ weight now follows *Undo* and
  *Redo* made in quick succession (D118).
- In the PEx Easy app, a guided view and an expert view show the same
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
- In the PEx Easy app, the Help page has a card *About PEx Easy*, in
  both views: the version and the kinds of model, who made PEx Easy, how
  that version handles data, that the results come with no warranty,
  where to report a problem (GitHub’s Issues, or <support@ipen.page> for
  anything private), and the license notice with a link to the license.
  The web version’s welcome adds that models stay on the computer.
- In the PEx Easy app, *Build a model step by step*, in the *Start from*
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
- In the PEx Easy app, a plot of curves has a line under it that reads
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
- In the PEx Easy app, the Results page of a Markov or partitioned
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
- In the PEx Easy app, the cards *Value of information by parameter* and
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
- In the PEx Easy app, the card *Net benefit of a study* (expert view)
  takes the 95% interval of each cost when it is uncertain (D109): the
  card then gives the standard deviation of each size’s ENBS and the
  probability that a study of that size is worth its cost, and draws
  bands around the cost and the ENBS; the report and the methods give
  the intervals and how the probability is worked out. Both boxes of an
  interval are given, or neither; like the costs, they are not saved
  with the model.
- In the PEx Easy app, the panel *Samples for the PSA* of 5. Parameters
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
- In the PEx Easy app, the PSA’s page has a new panel *A PSA made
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
- In the PEx Easy app, *Model type* also offers patient-level
  simulations, with WARDEN’s example: the steps *3. Events*, *6. Items*
  and *7. Reactions and outcomes* take the places of the health states,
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
  with the same results; while such a run lasts, PEx Easy has R ignore
  SIGPIPE, the signal of a failed write to one of the cores, which could
  crash R on a Mac (D86). The desktop app opens without starting an R
  session for each of the computer’s cores, as it counts them with
  parallelly’s `availableCores()`, the count of future’s multisession
  plan, and a run on several cores starts its sessions once (D86).
  *Start a new model* builds the outline of a simulation from its
  events, strategies and number of patients. The web version builds,
  checks and saves simulations but does not run them: there, *Run
  simulation* and the buttons of the analyses give the model file, an R
  script that runs the base case with WARDEN alone, and the lines that
  run them in R on the user’s computer (D146).
- In the PEx Easy app, *3. Events* also lists the resources the patients
  of a simulation share, such as beds or a count of patients, and
  renaming one follows into the formulas and reactions that use it;
  *Patients share the resources (constrained)* in *2. Settings* runs
  WARDEN’s constrained engine, the reactions offer *Release a resource*,
  *Help* lists the functions that use resources, and *Start* offers
  WARDEN’s resource constrained example. The tables of what formulas can
  use, in *Help*, now fit their cards, with each example under its
  meaning. Editing only a description no longer makes a simulation’s
  results out of date.
- In PEx Easy’s results (the app, the report, the methods file and the
  printed results), QALYs and life years too small for 3 decimals, such
  as a decision tree’s QALYs per attack (0.00114 and 0.00055, which both
  showed as 0.001), are shown with the decimals that give the smallest
  value of each column two significant digits, and so are the increments
  in the summary’s sentences, the QALYs of a PSA and the QALYs and life
  years of the report’s table of a decision tree’s paths; a value below
  a hundredth of the largest of its column does not add decimals, and a
  value that rounds to zero shows as 0 rather than -0.000 (D120).
- In PEx Easy, text is read as a number only in decimal notation
  (digits, a point for decimals and e for powers of ten), as the app’s
  tables already marked it (D133). R also reads “1e” as 1 and “0x1A” as
  26, so a cost typed as “1e” on the way to “1e5” was used as 1 although
  its cell was marked *Not a number*. The tables of a model (in the app,
  in model files and links, and given in R), the values of scenarios and
  subgroups, the files of patient data and of samples and the text
  pasted into the app now take such text as not a number, and the app’s
  tables also mark a number too large to be finite, such as 1e999.
- In PEx Easy, model files, links and models given in R that cannot be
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
  data, such as a function, is refused in PEx Easy’s words.
- In PEx Easy, text is read and written as UTF-8 whatever the session’s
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
  in the C locale. PEx Easy installed in the C locale and run in another
  no longer warns, the first time it reads a data file, that a string
  “cannot be translated from ‘ANSI_X3.4-1968’ to UTF-8”.
- In PEx Easy, the helpers that formulas use take a value within 1e-9 of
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
  relative effects. They can also be used in PEx Easy formulas.
- [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  and
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  are new helpers for a state with two or more ways out, such as
  progression and death, that can also be used in PEx Easy formulas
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
- [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  and
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  turn a survival curve fitted with flexsurv
  ([`flexsurvreg()`](https://chjackson.github.io/flexsurv/reference/flexsurvreg.html)
  with any of eight distributions, or
  [`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html))
  into PEx Easy inputs: a parameter for each estimate, on the scale
  flexsurv estimated it on, with the standard errors and correlations of
  the fit, so that the PSA draws them as flexsurv’s
  [`normboot.flexsurvreg()`](https://chjackson.github.io/flexsurv/reference/normboot.flexsurvreg.html)
  does, and the formulas of the curve for each covariate pattern, such
  as each treatment arm, as a survival for partitioned survival models
  and as a probability per cycle for Markov models. The formulas give
  flexsurv’s survival exactly, and a refitted curve replaces a model’s
  parameters of the same names without changing its formulas. They also
  give the fit’s log-likelihood, AIC and BIC, which
  [`print()`](https://rdrr.io/r/base/print.html) shows.
- [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  collects the analysis settings saved with a PEx Easy model (the new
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
- [`pex_apply_scenario()`](https://pexeasy.ipen.page/reference/pex_apply_scenario.md),
  [`pex_compare_scenarios()`](https://pexeasy.ipen.page/reference/pex_compare_scenarios.md)
  and
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  run scenario analyses of PEx Easy models: named sets of changes to
  parameters, calculations, discount rates, the time horizon, the
  half-cycle correction or the discount timing, each run as its own
  model and compared with the base case.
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
- [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)
  breaks the results of a PEx Easy model down by health state: the
  QALYs, life years or costs of each strategy in each state, with the
  increments against the comparator and totals equal to the summary, as
  health technology assessment submissions report them. The values come
  from the new `by_state` element of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) results,
  and the app’s Results page and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  show them.
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  calibrates parameters of a PEx Easy Markov or partitioned survival
  model to targets, each the share of one strategy’s cohort in one state
  at a time, such as survival or the share free of progression (D101).
  It looks for the values that minimize the weighted sum of squared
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
- [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md),
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) and
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
  compute cost-effectiveness acceptability curves (with the
  acceptability frontier), the expected value of perfect information and
  the expected value of partial perfect information of each parameter
  from a PEx Easy PSA, per person or for everyone the decision affects.
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) uses
  the regression method of Strong, Oakley and Brennan (2014) on the PSA
  samples, with base R only.
- [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  lists what one version of a PEx Easy model changes from another: the
  name, description and type, each setting and analysis setting, and
  each row added, removed or changed in every section, with the old and
  the new value of each field. Rows are matched by what identifies them
  (the name of a state or parameter, the strategy and states of a
  transition, and so on) and numbers are compared exactly. In the app, a
  *Changes* card on the *Save and export* page lists what the current
  model changes from the model as it was opened, or from a saved model
  file.
- [`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md)
  lists what a PEx Easy model needs before its results are used: a name,
  two or more strategies, the source and the uncertainty of each
  parameter, a utility in each alive state, costs, no errors, the
  warnings reviewed and, for a model with survival curves, observed data
  to compare them with. Each task is done, to do or to check, with what
  was found and the step of the app where it is done. The app’s Status
  panel lists the tasks left as *Next steps*, its Check step shows them
  all, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  has a checklist section.
- [`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)
  and [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md)
  compare strategies with a comparator (incremental results, net
  monetary benefit and the quadrant of the cost-effectiveness plane) and
  run a full incremental analysis with strong and extended dominance.
- [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md)
  compares the survival curves of a PEx Easy model with observed
  survival saved with the model, such as the Kaplan-Meier estimates of
  the trial the curves were fitted to: for each curve and strategy, the
  largest difference between the model and the observed points and where
  it is, which catches a curve whose parameters are in other units or
  another parametrization than its formula expects.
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
  run subgroup analyses of PEx Easy models of every type: each subgroup,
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
  compares a PEx Easy model’s results with its calibration targets: the
  model’s share at the time of each target, joined by straight lines
  between the cycle boundaries as
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  does, and the difference from the target (D101).
  [`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
  draws the shares over time with the targets, a panel per state, for
  the base case or for a calibration at its start and at the calibrated
  values.
- [`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md)
  shows whether a PEx Easy PSA has enough samples: the mean incremental
  net monetary benefit of each strategy after each sample, with its 95%
  Monte Carlo interval.
  [`pex_plot_convergence()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws it, and the app’s PSA page and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  show it.
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  draws the state-transition diagram of a PEx Easy model as SVG,
  labeling the states in which the time spent is tracked. For a
  patient-level simulation it draws the events of a strategy instead:
  the start, each event and the end, with an arrow for each event that
  the start or another event schedules, changes the time of or removes,
  dashed when every reaction it stands for has a condition, an arrow
  labeled “next in the queue” from an event that releases a resource to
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
- [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md),
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  and
  [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md)
  run one-way sensitivity analyses of PEx Easy models and summarize them
  for tornado diagrams.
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
- [`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md)
  lists what the start and each event of a patient-level simulation
  change, in the form of WARDEN’s
  [`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md):
  one row per reaction, by event, with the type of change (item, event,
  resource or end), the item, event or resource changed, its formula and
  its condition. Read by WARDEN’s function, the code PEx Easy writes for
  WARDEN’s twelve examples has the same rows, apart from removals and
  the release of a resource, which WARDEN’s function does not read.
- [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) also
  estimates the EVPPI of groups of two to four parameters, such as those
  a single study would measure, by regression on the tensor product of
  the parameters’ splines, the regression voi fits with mgcv’s `te()`,
  written in base R. Groups are saved with a PEx Easy model
  (`parameter_groups` in
  [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md)) and
  checked by
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md);
  the app enters them under *Groups of parameters* in the *Value of
  information by parameter* card, the plot draws them in a second color,
  and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  lists them. The app and the report also say when an estimate is one
  the true value cannot have: above the EVPI, or a group’s below that of
  one of its parameters.
- [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) also
  estimates the EVPPI of groups of five or more parameters, by the
  Gaussian process regression of Strong, Oakley and Brennan (2014) with
  the voi package’s model, priors and optimizer, so its results are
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
- [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
  estimates the expected value of sample information (EVSI) of a study
  of a PEx Easy model’s parameters for several numbers of people (D106):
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
  recognize them.
- [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)
  returns twenty PEx Easy models, each with a few illustrative
  scenarios: three published Markov models (HIV combination therapy,
  total hip replacement and the Sick-Sicker model), a Sick-Sicker model
  in which the risk of becoming Sicker grows with the time spent Sick,
  an illustrative partitioned survival model of a new cancer drug with
  Weibull curves of progression-free and overall survival, a decision
  tree of a migraine attack treated with sumatriptan or
  caffeine/ergotamine after Evans et al. (1997), as in Briggs et
  al. (2006) and rdecision (`"migraine_tree"`), an illustrative
  simulation of exacerbations that recur at each patient’s own rate,
  drawn from a gamma distribution, and may be fatal, in which both
  strategies use each patient’s draws and whose results agree with their
  exact expected values (`"exacerbations"`, D131), and thirteen of
  WARDEN’s examples as patient-level simulations, each giving exactly
  the results of the article’s own code: the Sick-Sicker-Dead model
  (`"warden_ssd"`), a Markov model run as a simulation
  (`"warden_markov"`), the article on selecting inputs, with its one-way
  ranges and scenarios (`"warden_inputs"`), the Sick-Sicker-Dead model
  with random streams and a luck adjustment (`"warden_ssd_stream"`), the
  early breast cancer model, with first events that depend on the
  patient and adverse events that bring death forward (`"warden_ebc"`),
  the same model as the article on uncertainty writes it, with
  utilities, costs and coefficients of the times to events that its
  items draw in each PSA sample (`"warden_uncertainty"`), the article on
  avoiding cycles, a model with a yearly event (`"warden_cycles"`) and
  the same model without it (`"warden_no_cycles"`), the model of a
  trial’s patients, whose sex and age it reads from the patient data
  (`"warden_ipd"`), the colon cancer model after Degeling et al.,
  converted one to one from its first version (`"warden_colon"`) and as
  the article reworks it, with costs per cycle and a PSA in which its
  items draw the inputs, including the coefficients of two fitted
  survival curves (`"warden_colon_cycles"`), the Sick-Sicker-Dead model
  in which the patients of each strategy share 650 beds, so that a
  patient who becomes sicker when no bed is free queues for one and dies
  sooner (`"warden_ssd_constrained"`), and the Scottish cardiovascular
  disease model of Lin and Briggs (2026), whose costs and utilities
  follow restricted cubic splines of the time and the age
  (`"warden_scotcvd"`). The hip replacement model draws the coefficients
  of its revision regression from their published multivariate normal
  distribution in the PSA.
- [`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md)
  gives the expected loss curves of a PEx Easy PSA (Alarid-Escudero et
  al. 2019): the net monetary benefit given up on average by choosing
  each strategy rather than the best one in each sample, whose lowest
  value at each threshold is the EVPI, per person or for everyone the
  decision affects.
  [`pex_plot_expected_loss()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws them, on a log scale by default, and the app’s PSA page and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  show them.
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  fits survival curves to individual patient data by maximum likelihood,
  in base R: the exponential, Weibull, Gompertz, log-logistic,
  lognormal, gamma and generalized gamma distributions, with flexsurv’s
  parameters, optionally with a group column, such as the treatment arm,
  that changes each curve’s location parameter. It lists the curves by
  AIC, with their BIC,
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
  coefficient on `gamma0`, as in
  [`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html),
  and the parameters and formulas are those that
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  gives for the same model fitted with
  [`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html),
  whose knots, estimates, standard errors and log-likelihoods they match
  (see the validation article). A spline that rises between events at
  its best values, so that it is not a survival curve, or whose knots
  coincide is listed as not converged. The default is still the seven
  distributions.
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  refuses a group column named `survival`, `probability` or
  `cure_fraction`, the names of the columns that hold the formulas, and,
  in a cure model, one named `estimate`, `lower` or `upper`, the names
  of the columns that hold the cure fractions (D111).
- [`pex_from_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
  and
  [`pex_to_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
  share PEx Easy models as links to the web version: the link holds the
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
- [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)
  gives the results of a PEx Easy model for every time horizon from one
  cycle to the model’s, exactly as a run with that horizon would, from
  one run: the costs, QALYs and life years of each strategy, the
  incremental results against the comparator and the strategy with the
  highest net monetary benefit.
  [`pex_plot_horizon()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  draws them, and the app’s Results page and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  say from which horizon a strategy pays off.
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  writes the methods of a PEx Easy model as Markdown, with LaTeX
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
- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md),
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  create and check PEx Easy models, including their scenarios and the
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
  `type = "des"`, run by WARDEN’s
  [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md): items
  (what each run, patient or patient in a strategy has), events,
  reactions (what happens at the start and at each event: set an item,
  schedule an event, change its time or remove it, end the patient’s
  simulation, set the last number drawn from a random stream) and
  outcomes (costs, QALYs and other values, counted over time or once at
  an event, and costs and QALYs counted per cycle, with WARDEN’s items
  for the cycles), with the parameters, calculations, correlations and
  scenarios of cohort models. A formula at the start can use the time of
  an event that rows above it schedule for every strategy its row is
  for. An item whose formula is `random_stream(n)` is a stream of random
  numbers for each patient, as in WARDEN, drawn from with `draw_n()` and
  read with `random_n()`. Formulas can also use flexsurv’s quantile
  functions
  [`qgompertz()`](https://chjackson.github.io/flexsurv/reference/Gompertz.html),
  [`qllogis()`](https://chjackson.github.io/flexsurv/reference/Llogis.html),
  [`qweibullPH()`](https://chjackson.github.io/flexsurv/reference/WeibullPH.html)
  and
  [`qgengamma()`](https://chjackson.github.io/flexsurv/reference/GenGamma.html),
  which turn a random number into a time to event, as WARDEN’s article
  on colon cancer does, flexsurv’s
  [`pgengamma()`](https://chjackson.github.io/flexsurv/reference/GenGamma.html),
  WARDEN’s
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) (a
  time to event whose parameters are formulas of the time `at`),
  [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) (the
  average of a formula of `at`, weighted by the discounting; with
  `vectorized = TRUE` the formula is evaluated once for all the times,
  which is faster, and the code PEx Easy writes checks that it gives one
  value for each time and no missing value), `next_event_time()` and the
  discount rates `discount_costs` and `discount_effects`, as well as
  [`paste0()`](https://rdrr.io/r/base/paste.html) and `NA`. The name
  `psa` is `TRUE` in the runs of a PSA, so an item can draw its own
  values there, as WARDEN’s articles do with `psa_bool`, for example
  with MASS’s [`mvrnorm()`](https://rdrr.io/pkg/MASS/man/mvrnorm.html),
  which formulas can also use. A model’s patient data, values for each
  simulated patient such as the baseline characteristics of a trial’s
  patients, are read with `patient_value("variable")`: simulated patient
  i has the values of patient i, or the simulated patients are drawn
  from those of the patient data at the start of each run with WARDEN’s
  [`replicate_profiles()`](https://pexeasy.ipen.page/reference/replicate_profiles.md),
  with or without replacement and weights (one-way analyses and
  scenarios draw the base case’s patients, and each PSA sample and
  repeated run draws its own). The app shows the patient data, and how
  the simulated patients take them, on the items page.
  [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  gains the number of patients, the simulation’s seed, how values
  accumulate over time and how the simulated patients are drawn from the
  patient data (`patient_rows`, `patient_weight`). Every formula is
  checked before WARDEN runs it (a formula that compares `strategy` with
  text that is not one of the strategies is an error), and the code PEx
  Easy writes for WARDEN stops a run with a missing outcome or a patient
  without an event, which WARDEN’s totals would leave out without a
  word. [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md)
  adds the Monte Carlo standard errors of each mean and of each
  difference from the comparator, the outcomes, the events per patient,
  the costs, QALYs and life years of each year (each patient’s values
  shared between the years by PEx Easy, because WARDEN’s own running
  totals by time move one time point earlier when no patient has an
  event at time 0) and the share of patients whose simulation has not
  ended over time; one-way analyses and scenarios simulate the same
  patients as the base case, each PSA sample simulates its own, and
  [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
  writes a WARDEN script that gives the same base case. A simulation
  leaves the R session’s options and future plan as they were. Results
  by time horizon or health state, survival curves, the budget impact
  and threshold and two-way analyses are not available for simulations
  yet, and the web version of the app builds them but does not run them
  (D146).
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
  (Non-Homogeneous)”, run unchanged, give the same results as PEx Easy.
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
  stops the run with PEx Easy’s message (“an outcome is missing or not
  one number”), where it stopped in R’s words (D130).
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
  plot PEx Easy results with base graphics;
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
- [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)
  gives the number of people a decision affects, the people treated each
  year over the years it applies with later years discounted, to turn
  per-person values of information into population values with the
  `population` argument of
  [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md),
  [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md).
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
- [`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
  rebuilds patient data from a published Kaplan-Meier curve with the
  algorithm of Guyot et al. (2012): from the points read off the curve
  with a digitizer, the numbers at risk printed under it and, if
  published, the total number of events, it gives each person’s time of
  event or censoring, ready for
  [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md).
  Its counts at each point are those of the authors’ R code wherever
  that code finishes with valid numbers; where the code stops with an
  error or runs for ever, it still rebuilds every person with no count
  below 0 (see the validation article).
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
- [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  writes a report of a PEx Easy model as one self-contained web page:
  the model in full (settings, states, strategies, parameters and every
  formula), its checks and results, and the one-way, threshold, two-way,
  scenario and probabilistic sensitivity analyses it is given. The page
  has no scripts and loads nothing from the internet, and it prints to
  PDF from the browser.
- [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) runs the
  base case of a PEx Easy model;
  [`summary()`](https://rdrr.io/r/base/summary.html) adds the
  incremental analysis and a plain-language interpretation of the
  results.
- [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) of a
  decision tree also gives `paths` (D119): a row for each strategy and
  end node, with the nodes on the path, the probability of taking it and
  the cost, QALYs and life years of a person who does.
- [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  and
  [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
  run probabilistic sensitivity analyses of PEx Easy models, vectorized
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
  also runs the PSA of one of a PEx Easy model’s scenarios with
  `scenario`: the PSA of the scenario’s model, drawn with the same
  random numbers as the PSA of the base case, so that the two differ
  only by the scenario’s changes. A parameter whose value the scenario
  changes keeps its distribution and standard error, centered on the new
  value. The result’s `checks` list the warnings of the scenario’s model
  that the base case does not have, and say when the scenario changes
  the value of a parameter with a uniform distribution, whose samples
  use only its minimum and maximum. The app’s PSA tab runs it with its
  new *Scenario* box, and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  and
  [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  name the scenario and list its changes.
- [`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md)
  converts a published confidence interval into the standard error that
  a PEx Easy parameter’s distribution takes (on the log scale for a
  lognormal), and the app’s Parameters page has a calculator that sets
  it, with the interval as the DSA range if wanted, after showing the
  interval the distribution then has.
- [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
  sets the standard errors of a group of PEx Easy parameters and the
  correlations between them from their covariance matrix (such as
  [`vcov()`](https://rdrr.io/r/stats/vcov.html) of a fitted survival
  curve), or the correlations alone from a correlation matrix, so the
  probabilistic analysis draws them together. On the app’s Parameters
  page, *Paste a matrix* does the same with a matrix copied from a
  spreadsheet, a CSV file or R.
- [`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)
  puts a set of samples into a PEx Easy model, such as the posterior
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
- [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  makes a survival curve from a distribution and the values of its
  parameters, such as those of a publication, with flexsurv’s
  parametrization, their time unit and the clock of the formulas, also
  for spline curves (with their knots) and mixture or non-mixture cure
  models (D121). The curve is the one
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  gives for a fit with these estimates, ready for
  [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md):
  with the covariance matrix of the estimates, its parameters get the
  distributions and correlations of a fit’s for the PSA; without it,
  they are fixed. A curve made from a flexsurv or flexsurvcure fit’s
  estimates and covariance matrix is that fit’s curve (see the
  validation article).
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  also reads mixture and non-mixture cure models fitted with
  flexsurvcure’s `flexsurvcure()`, with any of its links (logistic,
  log(-log), probit or identity) and the eight distributions it reads
  from
  [`flexsurvreg()`](https://chjackson.github.io/flexsurv/reference/flexsurvreg.html)
  (D110). The cure fraction becomes a normal parameter on the scale of
  the link, such as `rfs_logit_theta`, which the PSA draws with the
  other estimates from the fit’s multivariate normal distribution, and
  the formulas give each curve’s survival, probability per cycle and, in
  the new column `cure_fraction`, cure fraction, which
  [`print()`](https://rdrr.io/r/base/print.html) shows with its value.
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
- [`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md)
  gives the median, the mean over the time horizon and the share at its
  end of each survival curve of a PEx Easy model’s results: overall
  survival and, in a partitioned survival model, each curve as the model
  used it.
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  plots the curves of every strategy, and the app (on the Results page
  and under the survival curves it builds) and
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  show both.
- [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  runs a threshold analysis of one parameter of a PEx Easy model: the
  values at which a strategy’s incremental net monetary benefit against
  the comparator is 0, such as the highest price at which a treatment is
  cost-effective, with a sentence saying where the strategy is
  cost-effective.
- [`pex_to_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md),
  [`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md),
  [`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  and
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  save and load PEx Easy models as JSON, and
  [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
  exports R code that rebuilds and runs a model. A model saved before it
  is finished, such as one without a time horizon, opens again
  unchanged.
- [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  runs a two-way sensitivity analysis of a PEx Easy model: the strategy
  with the highest net monetary benefit over a grid of values of two
  parameters, the others at their base values, with the share of the
  grid where each strategy is optimal.
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  also warns about mistakes that leave a PEx Easy model valid but change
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
  warns about a simulation’s items and reactions that draw from a normal
  distribution with WARDEN’s
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)
  without `beta_tx`, which
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md)
  subtracts from the mean, 1 when it is not given, so that the draws are
  1 lower than intended (D114). The app’s help of simulation formulas
  says what `beta_tx` does for each distribution, and its example gives
  a hazard ratio to a Weibull curve on the proportional hazards scale
  (“weibullPH”), where it multiplies the hazard, rather than to
  “weibull”, where it multiplies the times.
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
  warns about a simulation’s items and reactions that call WARDEN’s
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) with a
  distribution other than “exp” and a step `dt` above 0.1:
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) takes
  the time left from the previous step, so its times are slightly off,
  later where the hazard rises and earlier where it falls, by about 1%
  of the mean time with `dt = 1` and 20 to 100 times less with the
  default of 0.1 (D115). The checks of simulation formulas refuse a
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) whose
  `dt` is 0 or below, whose `max_time` is 0 or below or `Inf`, whose
  `start_time` is below 0 or not before `max_time`, or that takes more
  than a million steps of `dt` from `start_time` to `max_time`, with
  which it would never end, would take hours or would give a time in the
  past: numbers before the run, other formulas as they run. The app’s
  help says that a time after `max_time` comes back as `max_time` if
  `max_time` is at least `dt` after `start_time`.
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
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  checks printed with some of their columns, such as
  `ch[, c("section", "message")]`, print their rows as a data frame,
  where they printed “0 errors and 0 warnings:” and no rows.
- [`plogis()`](https://rdrr.io/r/stats/Logistic.html) and
  [`pnorm()`](https://rdrr.io/r/stats/Normal.html) of one value can be
  used in the formulas of PEx Easy Markov and partitioned survival
  models: they turn a logit or a probit into a probability, such as
  `plogis(b0 + b_age * age)` for a risk from a logistic regression or a
  cure fraction estimated on the logit scale (D110). Normal parameters
  inside them, as inside [`exp()`](https://rdrr.io/r/base/Log.html), are
  not flagged by
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  check of parameters that turn negative.
- [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) in the
  formulas of PEx Easy’s patient-level simulations also takes the
  distribution “weibullPH”, the Weibull curve of proportional hazards in
  flexsurv’s parametrization, whose cumulative hazard is `b` times the
  time to the power `a`, so a hazard ratio multiplies `b`: a covariate
  that changes over time enters as `b * exp(beta * x)`, with `x` a
  formula of the time `at` (WARDEN’s
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) takes
  it, although its help does not list it). As with the other
  distributions but “exp”, its times are slightly off, less with a
  smaller `dt`, and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  warns of a `dt` above 0.1 (D115). The help of
  [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md), in
  the app and in
  [`?pex_model`](https://pexeasy.ipen.page/reference/pex_model.md), says
  what `a` and `b` are for each distribution.
- [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) in the
  formulas of PEx Easy’s patient-level simulations has its luck and its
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
  other formulas as the simulation runs (the luck, and `a` or `b` given
  by a name, at each call, other formulas of `a` and `b` at each step),
  with an error that names the value and the time `at`; the checks of
  `a` and `b` add about a microsecond to each step (7% to the run of
  `pex_example("warden_no_cycles")`, 39% with `dt = 0.1`). The help adds
  that “exp” gives exact times only where `a` and `b` change at the
  steps: with `dt = 0.1` the sums of the steps drift off whole years, so
  a change at a whole year can come a step late (`floor(at)` changes at
  5.1, not 5) or early (D115).
- [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
  and
  [`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
  open the PEx Easy app. A model can be a Markov model, a partitioned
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
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md),
  PExEasy’s copy of WARDEN’s engine, give each simulation and each
  patient random numbers of their own (D103): from the state that
  `set.seed(seed)` gives, a simulation’s own draws start at a substream
  of its own and each patient draws from a stream of its own
  ([`parallel::nextRNGStream()`](https://rdrr.io/r/parallel/RngStream.html),
  the streams before each simulation’s patients found at once rather
  than one patient at a time), its events from the same numbers in every
  strategy, in place of WARDEN’s seeds, which gave consecutive patients
  related numbers (correlations up to 0.47 between their draws) and let
  a run’s patients draw the numbers of the next run’s (with seed 1,
  1,981 of 2,000); PEx Easy’s version of hesim’s hip replacement
  example, which gave 7% and 11% more revisions than hesim, now agrees
  with hesim within chance and with a plain R simulation of it within a
  standard error. The constrained engine keeps each patient’s stream
  between its events, so a patient whose events come in the same order
  draws the same numbers with or without resources, and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)’s
  warning about draws in a constrained model’s reactions now says that
  waits can change which of a patient’s numbers each event gets.
  Simulations therefore give other numbers than WARDEN’s own, while
  WARDEN’s article code run in PExEasy still gives PEx Easy’s results
  exactly, and the R script of a simulation says so. Any whole number
  from -2,147,483,647 to 2,147,483,647 works as a seed, as
  [`set.seed()`](https://rdrr.io/r/base/Random.html) takes it, and
  [`validate_model()`](https://pexeasy.ipen.page/reference/validate_model.md)
  refuses other seeds: a PEx Easy simulation takes a seed from 1 to
  2,147,483,647, where the old seeds refused large seeds for large
  simulations (above 6 for a million patients). `parallel`, which comes
  with R, joins the packages PExEasy imports.
- [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) and
  [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)
  stop a simulation at a patient’s 100,001st event in a strategy, saying
  that a reaction may schedule events again and again or that no event
  may end the simulation, as death does, where they ran for ever; a PEx
  Easy simulation says where it stopped (the strategy, patient, event
  and time), and
  [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md),
  which runs a simulation, stops there too.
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
  flexsurv’s parameters, for the curves of PEx Easy partitioned survival
  models and in R.
- `surv_from_tp(p)` builds a survival curve of a PEx Easy partitioned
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
- [`surv_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`surv_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md),
  [`tp_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  and
  [`tp_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  give the survival and the probability of an event in a cycle from
  Royston-Parmar spline curves, as flexsurv’s
  [`flexsurvspline()`](https://chjackson.github.io/flexsurv/reference/flexsurvspline.html)
  fits them on the hazard, normal and odds scales. In PEx Easy formulas
  the coefficients and the knots are each written as `c(...)`, the only
  place where formulas allow [`c()`](https://rdrr.io/r/base/c.html), and
  each PSA sample keeps its own coefficients, so they can be drawn with
  the fit’s covariance matrix. The functions agree with flexsurv’s
  [`psurvspline()`](https://chjackson.github.io/flexsurv/reference/Survspline.html),
  and a partitioned survival model with spline curves agrees with heemod
  and hesim.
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
  PEx Easy formulas (with `time`, or `time_in_state` for a curve that
  starts on entering a state) and in R.
- [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md),
  WARDEN’s hazard ratio that wanes, can be used in the formulas of PEx
  Easy Markov and partitioned survival models (D129):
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
