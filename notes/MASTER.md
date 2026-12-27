# PExEasy master list

Everything still open in PExEasy, in one place: what to build, what to test,
check and release, the gaps of the code as it stands, and what waits until
after the release. Claude keeps it.
Numbers never change, so items can be picked by number.

**Your choice (25 December 2026):** build 1 to 6, 76, 12 to 42, 78 to 84, 44 to 48,
54 to 56, 58 to 60, 62 to 71, 73 and 85 to 90; defer 7 to 11, 43, 49 to 53,
72, 57, 61, 74, 75 and 77. Then, on Claude's advice: 87, 89 and 90 deferred,
86 re-scoped to speeding up the R engine, 88 after the testing pass; 8 and 9
stay deferred. Done: 13, 20 and 47.

**Your choice, later on 25 December 2026:** build 49 to 53 and then every other
open item, except three kinds not planned: meta-analysis and evidence synthesis
(a separate project: 8 to 11), other languages (74) and templates of published
disease models (7). Infectious disease models stay out for good. 72 (a live
Excel model) comes last, as you put it after the first release, and 89 needs
your agreement to add the Mori package.

**The release waits on:** the testing pass and the checks by hand (T1 to
T10), your checks and trial (T11 to T16), and the names and the description
(T18).

Updated 26 December 2026, later: you chose to build the survey's remaining gaps Claude proposed (118 to 142, with linked subtrees), and the rest are deferred (143 to 154). Earlier on 26 December 2026: the bottom-up tools survey is complete (`notes/tools-survey-2/REPORT.md`); its candidate features are items 93 to 109, proposed for your choice. Before that, after 11.184: groups 3 to 9 of your choice are built. Done items stay in this file, as decisions and notes cite their numbers, but the private page "PExEasy master list" hides them unless "Show done items" is ticked (or the Status filter asks for Done). The page is built from this file by `notes/master/build.R` and republished after every change.

## 1. Build: features and tasks for the tool

Every feature not built yet, from the plan and new. Value: how much users
would gain. Size: S is about one batch of work, M two to four, L five or more.
Status: Chosen, Deferred and Not planned are your choices of 25 December 2026, After testing
waits for the testing pass; Done items stay listed with their numbers. Items 1 to 75 have the numbers of `notes/PLAN.md` 8.7.

### New kinds of models

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 1 | A decision tree followed by a Markov model | The tree covers the first weeks, such as an acute event; its end branches start people in the Markov model's states. Today the tree's results are copied across by hand. | High | M | Done |
| 2 | Diagnostic tests and screening | Sensitivity, specificity and prevalence build the true and false positive and negative branches; tests in a row; screening every few years with a not-yet-detected state. | High | M-L | Done |
| 3 | A Markov model run person by person | Each person keeps a history, such as the number of past events, instead of many tunnel states. | Med | M | Done |
| 4 | Cycles that change length | Weekly cycles in the first year and yearly cycles after, for example. | Med | M | Done |
| 5 | A cohort with a mix of ages and sexes | Give the mix; the tool runs and weights the groups. Today this means building subgroups by hand. | Med | S | Done |
| 6 | A state-transition model from a partitioned survival model's patient data | The cross-check that NICE's technical support document 19 recommends. | Med | M | Done |
| 7 | More templates and copies of published models | Diabetes, heart disease, kidney disease, COPD, depression and others. | Med | S each | Not planned |
| 76 | A rollback view of a tree | Each node of the tree's diagram shows its expected cost, outcome and probability. | Med | S | Done |

### Where the numbers come from

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 8 | Meta-analysis of an input | Several studies pooled (fixed or random effects); the pooled value and its distribution go straight into a parameter. | High | S-M | Not planned |
| 9 | Indirect comparison (Bucher) | A versus C from A versus B and C versus B. | Med | S | Not planned |
| 10 | Network meta-analysis in the tool | Today the samples of a network meta-analysis made elsewhere can be loaded. | Med | L | Not planned |
| 11 | Population-adjusted comparisons (MAIC, STC) | A trial's patients reweighted to match a published trial, then weighted curves (NICE's technical support document 18). Common in cancer submissions. | High | M | Not planned |
| 12 | Expert elicitation | Experts give a best guess and a range, or place chips in bins (the SHELF method); the tool fits a distribution and pools the experts. | High | M | Done |
| 13 | A distribution calculator with a picture | From a mean and SD, an interval, a median and IQR, or events out of n; the distribution's shape is drawn before it is used. | High | S | Done |
| 14 | A converter for common numbers | Rates and probabilities over any time span, odds ratios and relative risks applied to a baseline risk, median survival to a rate. | Med | S | Done |
| 80 | An input updated with new data | A prior and new counts give the updated distribution (beta-binomial, gamma-Poisson). | Low | S | Done |

### Costs and discounting

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 15 | Drug costs from dosing | Dose by weight or body surface area with the spread of patients' sizes, vial sizes, wastage or vial sharing, dose intensity, schedules such as every three weeks, stopping rules. Needed in most cancer models. | High | M | Done |
| 16 | Resource use times unit cost tables | How often each item is used in each state, times its price, gives the state's cost with a breakdown. | Med | S | Done |
| 17 | Productivity and informal-care costs | Lost work time and unpaid care, with payer and societal results side by side. The Netherlands requires the societal view. | High | M | Done |
| 18 | Discounts and managed entry agreements | Confidential discounts, free doses after some cycles, refunds for non-responders, caps. | Med | S-M | Done |
| 19 | A price drop when a patent ends | Generic prices from a chosen year in the cost-effectiveness analysis. | Low | S | Done |
| 78 | Confidential values | Inputs marked confidential, such as a discounted price, are hidden in the links, reports and files that are shared. | Med | S-M | Done |
| 79 | Discount rates in several steps | Schedules such as the UK Green Book's falling rates. One change after some years exists. | Low | S | Done |

### Outcomes beyond QALYs

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 20 | Outcomes counted in plain units | Strokes, hospital stays, cases detected; cost per event avoided; a cost-consequence table. Today cohort models and trees count costs, QALYs and life years only. | High | M | Done |
| 21 | DALYs (disability-adjusted life years) | Cost per DALY averted, as WHO and many low- and middle-income countries use. | High | M | Done |
| 22 | Cost-benefit and return on investment | Benefits in money, the benefit-cost ratio and the payback year, for public health programmes. | Med | S-M | Done |
| 23 | Extended cost-effectiveness analysis | Out-of-pocket and catastrophic spending averted, by income group. | Med | M | Done |
| 24 | Health displaced by the budget impact | QALYs lost elsewhere at a chosen threshold; a flag for NICE's 20 million pound budget impact test. | Med | S | Done |
| 25 | Multi-criteria decision analysis | Scores and weights on criteria beyond cost-effectiveness. | Low | M | Done |
| 26 | Number needed to treat and absolute risk reduction | At chosen years, from the model's results. | Med | S | Done |
| 83 | The distributional analysis for other countries | Each group's baseline health for countries other than England. | Low | S-M | Done |
| 84 | Severity rules of other agencies | The Netherlands' reference value from the burden of disease, Norway's absolute shortfall. | Low | S | Done |

### Survival curves

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 27 | Fits with patient characteristics | Age, sex and others as covariates, for adjusted curves and simulations' patients. Today a fit takes a treatment group only. | High | M-L | Done |
| 28 | A test of proportional hazards | A test and plot that justify a hazard ratio or separate fits. | Med | S | Done |
| 29 | Piecewise exponential fits | A constant hazard between chosen times. | Med | S | Done |
| 30 | Long-term data or expert opinion in the extrapolation | Survival at 10 years kept near a registry value or an expert's range; the trial's curve blended into registry data. | High | M | Done |
| 31 | Relative-survival fits in the app, with cure | Curves fitted on top of the general population's mortality. Today only fits made in flexsurv can be read. | Med | M | Done |
| 32 | Adjustment for treatment switching | For trials where control patients switch to the new drug (NICE's technical support document 16). | High | L | Done |
| 33 | Curve uncertainty by resampling patients | The bootstrap, beside the normal approximation. | Low | S-M | Done |
| 34 | A survival model selection report | Fit statistics, plots, survival at 5, 10 and 20 years and mean survival per curve, in one Word section, as NICE's technical support document 14 asks. | Med | S | Done |

### Uncertainty and value of information

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 35 | The probability of being cost-effective at each price | From the probabilistic analysis, with the value-based price at each threshold. | Med | S | Done |
| 36 | Which inputs drive the uncertainty | A regression on the probabilistic analysis's samples. | Med | S | Done |
| 37 | The value of information per scenario and per subgroup | EVPI and EVPPI for each scenario and subgroup. | Med | S-M | Done |
| 38 | The value of a trial with a survival endpoint | The EVSI of a trial that follows people for a chosen time. | Med | M | Done |
| 39 | The value of implementation | What getting everyone onto the best option is worth. | Low | S | Done |
| 40 | Structural uncertainty | Weighted scenarios, such as other model structures, averaged inside the probabilistic analysis. | Med | M | Done |
| 41 | Uncertainty for the distributional analysis | The distributional analysis repeated over the probabilistic samples. | Low | M | Done |
| 42 | Better samplers | IMIS and MCMC for calibration, Sobol points for the probabilistic analysis. | Low | S-M | Done |
| 43 | Calibrating a patient-level simulation | Refused today, as the runs are slow. | Med | M-L | Done |

### Budget impact

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 81 | An eligible population funnel | Population, prevalence, diagnosed and treated give the yearly numbers of people. | Med | S | Done |
| 82 | Market uptake curves | S-shaped or other uptake over the years gives the yearly market shares. | Low | S | Done |

### Patient-level simulations

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 44 | Patient histories | A timeline of each sampled patient's events (a swimmer plot), to check and explain the model. | Med | S | Done |
| 45 | More in the builder | Shared resources and queues, characteristics that change over time, treatment sequences. | Med | M each | Done |
| 46 | The spread of outcomes per patient | Percentiles of each patient's costs and QALYs, not only means. | Low | S | Done |

### Results to take away

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 47 | Any plot downloaded as PNG, SVG or PDF | At publication size. Today only by right-clicking the image or through the report. | High | S | Done |
| 48 | Plots restyled | Titles, strategy names, colors and axis ranges. | Med | S-M | Done |
| 49 | PowerPoint slides of the key results | | Med | M | Done |
| 50 | Submission tables | Results laid out as in NICE's company submission template, then other agencies'. | Med | S-M | Done |
| 51 | A plain-language summary | For patients and the public. | Med | S | Done |
| 52 | A model imported | From an Excel template, CSV files or heemod. | Med-High | M | Done |
| 53 | More checklists filled in | Philips and AdViSHE, beside CHEERS 2022. | Low | S | Done |

### Working in the app

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 54 | The model drawn with the mouse | States and arrows added on the diagram; a click on an arrow sets its probability. | High | L | Done |
| 55 | Formula help while typing | Names suggested, mistakes underlined, the value shown. | High | M | Done |
| 56 | A map of where each input is used | The formulas and results that each parameter feeds. | Med | S-M | Done |
| 57 | Notes and review comments on any row | A reviewer's points and their answers, kept in the model file. | Med | S-M | Done |
| 58 | Named versions | Versions kept under names, with two versions' results side by side. | Med | S-M | Done |
| 59 | Units on inputs | Months or weeks typed in, converted by the tool. | Med | S-M | Done |
| 60 | A phone and tablet layout; a dark mode | | Low | M and S | Done |
| 61 | Works offline after the first visit | Helps where the internet is slow. | Med | M | Done |
| 62 | A teaching mode | Guided exercises with checks, for courses. | High | M | Done |
| 73 | The "i" buttons with referenced definitions | Short definitions with references behind each term. A glossary exists. | Med | M | Done |
| 74 | Languages | Cancelled on 25 Dec 2026: the app is in English only; its menus in Spanish, French and Portuguese were removed. | Med | L | Not planned |

### Built-in data

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 63 | Population utility norms of more countries | Quality of life that falls with age outside the UK; the UK's only today. | High | S-M | Done |
| 64 | EQ-5D value sets | Utilities from EQ-5D answers for many countries, and mapping between the 5L and 3L versions. | Med | M | Done |
| 65 | Cost-effectiveness thresholds by country | | Med | S | Done |
| 66 | Disability weights of the Global Burden of Disease | Needed for item 21; terms of use to check. | Med | S | Done |
| 67 | Unit costs by country | Licenses and yearly updates to check. | Low | M | Done |
| 75 | Ireland's reference case (HIQA) | From its 2025 guidelines; its site was down on every try. | Low | S | Done |
| 77 | More reference cases | India, Thailand, Brazil, South Korea, China, Norway, Belgium, Poland, Colombia and others; ten agencies today. | Med | S each | Done |
| 85 | Death from other causes with the disease removed | Cause-deleted life tables. | Low | M | Done |

### New uses beyond decision models

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 68 | Cost-effectiveness alongside a trial | Patient-level costs and QALYs bootstrapped, adjusted for baseline, with an acceptability curve. | Med | M | Done |
| 69 | QALYs from repeated EQ-5D measurements | The area under the curve, adjusted for baseline. | Med | S | Done |
| 70 | The best set of programs under a budget | League tables and expansion paths in the WHO-CHOICE style. | Med | M | Done |
| 71 | Headroom for early HTA | The highest price that could ever be cost-effective. | Med | S | Done |

### Speed and the code

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 86 | A faster R engine for large probabilistic analyses | The R cohort engine profiled and sped up, for the website and R alike (re-scoped from compiled code, 25 December). | Med | M | After testing |
| 87 | Several browser workers for long simulations | The website runs one. | Low | L | Done |
| 88 | The largest code files split | Five files over 4,000 lines, easier to review. | Low | M | After testing |
| 89 | The engine's parallel runs on the Mori package | Evaluated on 25 Dec 2026 and not used (D332): it would save milliseconds, needs R 4.3 and compiled code, and cannot help the website. | Low | M | Not planned |
| 90 | The engine's patient counter `i` named `pat_i` |  | Low | S | Done |
| 91 | Truncated gamma and lognormal distributions | From the tools comparison: six surveyed tools truncate more than the normal distribution. | Med | S | Done |
| 92 | An open population in simulations | From the tools comparison: patients who arrive over time, as in Simul8 and simmer; PExEasy's simulations start everyone at time 0. | Med | M | Done |


### Found by the bottom-up tools survey (26 December 2026)

Features that other tools document and PExEasy lacks or has only in part, ranked in
`notes/tools-survey-2/results.md` by how many tools document them (the code in brackets
is the master feature's). Proposed: your choice. Not proposed: the services of commercial
products (paid, academic and network licenses, editions, trials, vendor support, training),
general optimization and forecasting (the Excel add-ins' field), and the animation and
submodels of general simulation platforms.

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 93 | Plots of the distribution of simulated outcomes | Histograms or densities of the PSA's costs, QALYs and net benefit per strategy; 9 of the 26 surveyed tools document them (H43). | High | S | Done |
| 94 | Lookup tables with interpolation | `lookup()` reads between rows by straight lines, not only steps; 7 tools (D12). | Med | S | Done |
| 95 | Density, cumulative and quantile functions in every formula | `dnorm()`, `qgamma()` and the like in cohort formulas too, not only in simulations; 7 tools (H04). | Med | S | Done |
| 96 | Multi-way sensitivity analysis over a grid | Three or more parameters varied together over a grid of values; 5 tools (G03). | Med | M | Done |
| 97 | A spider diagram | The outcome as each parameter moves from its low to its high value, one line per parameter; 4 tools (G05). | Med | S | Done |
| 98 | Survival predictions for covariate profiles | A fitted model's curves for chosen patient profiles, plotted and used as model curves; 5 tools (E37). | Med | S | Done |
| 99 | User-defined functions in formulas | A function written once in the model and used in many formulas, inside the formula sandbox; 4 tools (D06). | Med | M | Done |
| 100 | The number of PSA samples set by a target precision | Sampling stops when the net benefit's standard error, or the CEAC, is within a chosen tolerance; 4 tools (H34). | Med | S | Done |
| 101 | Net benefit plotted across willingness to pay | Each strategy's expected net benefit against the threshold; 2 tools (H42). | Low | S | Done |
| 102 | Scatter plots of sampled inputs against outputs | Which inputs drive the PSA's results, seen sample by sample; 3 tools (H45). | Low | S | Done |
| 103 | Documented run times | An article with timings of the examples in R and on the website; 10 tools document theirs (L53). | Med | S | Done |
| 105 | Copy, paste and append subtrees | Branches of a tree copied and attached elsewhere in the tree editor; 6 tools (A08). | Med | M | Done |
| 106 | More decision-tree analysis | Bayes' revision, logic nodes, linked subtrees and several decisions in one tree; 2 or 3 tools each (A04, A07, A10, A12). | Low | L | Done |
| 107 | Resource and queue statistics | Use, waiting times and queue lengths of shared resources in simulations; 5 tools (K12). Built (D339): each strategy's units in use on average and at most, the share in use, the mean and longest queue, the patients who queued and their waits, from the base case, in the app, the report and the workbook. | Low | M | Done |
| 108 | Video tutorials | Short screen recordings of building and analyzing a model; 5 tools (N19). Done as T27, just before the release. | Med | M | In T27 |
| 109 | Discount rates in the one-way analysis and PSA | Today only in scenarios; 2 tools (G16). | Low | S | Done |
| 110 | A home page that shows the tool | The website opens on a product page rather than the package's README: the app's results, how it works, the four kinds of model opening examples, what was checked; with pages of every feature, of the examples (each opens in the app) and for R users. Your request, 26 Dec. | Med | M | Done |
| 111 | Follow one simulated patient | A simulated patient's events, their times and outcomes, step by step, to check and explain a simulation; survey M15, M14. Proposed on 26 Dec; building. | Med | M | Done |
| 112 | A formula plotted over time | Any formula of the model (a transition, a curve, a cost) drawn over the time horizon for each strategy; survey K16. Proposed on 26 Dec; building. | Med | S | Done |
| 113 | Find and replace across formulas | One name or number changed in every formula at once, with a preview; survey L19. Proposed on 26 Dec; building. | Low | S | Done |
| 114 | Ready-made model pieces | Common pieces (death from other causes, a tunnel of states, a waning effect, an adverse event) added in one click; survey L14. Proposed on 26 Dec; building. | Med | M | Done |
| 115 | Version history in the browser | Earlier versions of a model kept in the browser, to compare and go back to; survey M25. Proposed on 26 Dec; building. | Med | M | Done |
| 116 | Gamma and trigonometric functions in formulas | `gamma()`, `lgamma()`, `beta()` and the trigonometric functions; survey D05. Proposed on 26 Dec; building. | Low | S | Done |
| 117 | Resource capacity that changes over time | A shared resource whose units change on a schedule; survey C28. Proposed on 26 Dec. Built (D347, 11.232): *Units over time* (`schedule`), applied by the engine at set times outside the patients' events; rises serve the queue one by one, falls take only freed units. | Low | L | Done |

### The survey's remaining gaps (your choice, 26 December 2026)

From the comparison page's *Where PExEasy falls short* (202 features, 105 missing and 97 partial
at the survey). Already built since the survey, or narrowed: L19 (113), D05 (116), M13 (111),
M25 (115), M06 (112), K12 (107), C28 (117), A12 and A25 (106), part of L14 (114). Your choice:
build all the rest that Claude proposed (118 to 142, with linked subtrees in 106), tests written but
not run; the others are deferred below.

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 118 | Survival curves with their PSA band | Fitted or modeled survival curves drawn with the band of their PSA samples; survey E36. | High | S | Done |
| 119 | Fit diagnostics | A table of each fit's parameters with 95% intervals, residual plots and the hazard ratio over time from fitted models; survey E45, E34, E43. | High | M | Done |
| 120 | Accuracy of reconstructed patient data | The reconstructed Kaplan-Meier curve against the digitized one: a plot, the largest gap and other error measures; survey E51. | Med | S | Done |
| 121 | A distribution fitted to data for a parameter | Sample data (such as patients' costs) fitted by candidate distributions, compared, and the chosen fit put into a parameter; survey E74. | Med | M | Done |
| 122 | Delayed entry and case weights in survival fits | Left-truncated data and weighted fits (such as after matching), with robust standard errors; survey E20, E23. | Med | M | Done |
| 123 | Constraints between sampled parameters | PSA samples kept in order where they must be, such as a worse state's utility below a better one's; survey H14. | High | M | Done |
| 124 | PSA of chosen inputs; inputs behind extreme results | A PSA that samples only chosen parameters, and a comparison of the inputs of the most extreme samples with all; survey H23, H52. | Med | S | Done |
| 125 | DSA from the drivers; inputs that move together | The one-way analysis set up from the main drivers, and parameters linked to move together in it; survey G13, G14. | Med | S | Done |
| 126 | A strategy left out of the analyses | A strategy kept in the model but left out of every analysis; survey J17. | Med | S | Done |
| 127 | Value of information extras | Checks of the regression fits behind the EVPPI and EVSI, the expected value of individualized care, and nested Monte Carlo EVPPI as an exact check; survey I15, I28, I10. | Med | M | Done |
| 128 | Transparency of a model's workings | Each cycle's transition matrix and calculations on screen, expected-value checks saved with the model, and one R script that reruns every analysis and the report; survey M09, M19, M20. | High | M | Done |
| 129 | A presenter view | Chosen inputs as sliders with the results updating live, for meetings with stakeholders; survey L23, L25, L26. | High | M | Done |
| 130 | Own pieces and templates; inputs from another model | Pieces and templates of one's own kept in the browser, and chosen inputs imported from another model file; survey L14, D15. | Med | S | Done |
| 131 | Independent probabilities combined | A formula function that combines independent probabilities, 1 - (1 - p1)(1 - p2); survey B10. | Low | S | Done |
| 132 | Tree editing and risk profiles | A node inserted between a node and its branches, and each option's risk profile (the chance of each payoff); survey A09, A28. | Low | S | Done |
| 133 | A one-page summary figure | The main results (plane, acceptability curve, tornado, value of information) on one page; survey H47. | Med | S | Done |
| 134 | Spline knots chosen | The knots of a spline fit placed where the user says; survey E12. | Low | S | Done |
| 135 | Decimal commas | A setting that reads 0,5 as a half; survey D17. | Low | S | Done |
| 136 | Simulation queues: warm-up, costs and priorities | A warm-up period for resource statistics, costs of resource use, and priorities in queues; survey C32, K13, C29. | Med | S | Done |
| 137 | Cycle lengths that change within a model | Such as monthly cycles in the first year and yearly cycles after; survey B13. | Med | L | Done |
| 138 | Multi-state fits beyond three states | Transition models fitted from multi-state data of any structure; survey E28. | Med | L | Done |
| 139 | A decision variable optimized | The value of a parameter (such as a screening interval or a price) that maximizes net benefit within limits; survey F05. | Med | M | Done |
| 140 | Results kept with the model | Results saved in the model file and shown again when it is opened, without rerunning; survey K15. | Med | M | Done |
| 141 | Generalized F fits | The generalized F distribution among the survival fits; survey E11. | Low | M | Done |
| 142 | More EVSI methods | The EVSI by importance sampling, moment matching and a Gaussian approximation, beside regression; survey I18, I19, I20. | Low | L | Done |

### Deferred from the survey's gaps (26 December 2026)

Not built now, kept so they are not forgotten; each can be picked up by its number. Also deferred
or not planned elsewhere in this list: other languages (L04, item 74), network meta-analysis
(E58, items 8 to 11), the live Excel model (D19, K14, K30, L33, item 72, after the release).

| # | Feature | Why not now | Status |
|---|---|---|---|
| 143 | Runs on a server or a cluster | Survey L35, L43. PExEasy runs in the browser or in R on one computer; a server breaks the free, private website (see Not recommended). | Deferred |
| 144 | Bayesian networks and influence diagrams | Survey A13 to A15, A17 to A20, F12. Another kind of decision model, with probabilistic inference; a project of its own. A noisy-OR of independent causes is already `combine_prob()`. | Deferred |
| 145 | Agent-based, spatial and system dynamics models | Survey C37 to C41. Other kinds of simulation; infectious disease and transmission stay out for good. | Deferred |
| 146 | Markov decision processes (optimal policies) | Survey A16, F08. To build (your choice, 26 Dec 2026), as an option of Markov cohort models: the best strategy in each state at each cycle at a threshold, by backward induction, with its value against each fixed strategy, a policy map and an app card. POMDPs and reinforcement learning stay out. | Done |
| 262 | POMDPs and reinforcement learning | Split from item 146 on 26 Dec 2026 (your choice: deferred). Policies when the true state is hidden and only test results are seen (partially observable Markov decision processes), and policies learned by trial and error over many simulations (reinforcement learning): research-grade, slow, hard to validate and a poor fit for the browser. Item 146 builds the plain Markov decision process. Built on 27 Dec 2026 at your request (D373): `pex_pomdp()` and `pex_rl()`, in the card *Best policy*; learning by the last test result was left out (it can do worse than any strategy). | Done |
| 147 | Bayesian survival fits | Survey E03. Feasible without Stan or JAGS: a random-walk Metropolis sampler on PExEasy's own likelihoods, with priors you set, that runs in the browser too (slower than Stan). Claude's call: recommended. | Done |
| 148 | EVPPI by INLA, BART or MARS | Survey I05 to I07. Each needs a new package; the regression and Gaussian process methods cover the need. | Deferred |
| 149 | Zoomable, interactive charts | Survey K18. Done without a charting library: drag over any app plot to zoom, double-click to reset (item 204), with the readout line under each plot. | Done |
| 150 | User code, outside programs, plug-ins and databases | Survey H37, L39, L40, D18. Against the formula sandbox that keeps strangers' model files safe (D21); in R, users can already write their own code around PExEasy. | Deferred |
| 151 | Several people editing one model, access control, approvals, hosted security | Survey M29 to M31, M33. Need accounts and a server (see Not recommended). | Deferred |
| 152 | Services of a commercial product | Survey N02 to N08, N10: licenses, plans, trials, support contracts and consulting do not apply to a free tool. | Deferred |
| 153 | A user community, courses and a book | Survey N11, N20, N21. Yours to start after the release; the videos are T27 (108) and the paper 104. | Deferred |
| 154 | The survey's other gaps, of less value for HTA | Moved on 26 December 2026: the 41 codes are items 207 to 261 below (F12 joins 144). | Moved |

### From the survey's other gaps (26 December 2026)

Picked from item 154 after the user's "Please work on more features, not testing": the
buildable ones of most use, in batches 10 to 15, tests written but not run. Item 154 keeps the rest.

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 155 | Effects on a fitted curve's shape | The group or covariates also change a fitted curve's shape: dependent models without proportional hazards (survey E19). | Med | M | Done |
| 156 | Cure fraction links and covariates | Probit and log-log links, and covariates on the cure fraction (survey E16). | Low | S | Done |
| 157 | Values held fixed and starting values in fits | A shape or a known effect held at a value; starting values for hard fits (survey E24). | Low | S | Done |
| 158 | Interval-censored events | Events seen only between two visits fitted as such (survey E21). | Med | S | Done |
| 159 | Fractional polynomial survival curves | Curves from the coefficients of a fractional polynomial network meta-analysis, in formulas (survey E57). | Med | M | Done |
| 160 | The general population's expected survival | A matched general population's survival drawn over fitted curves (survey E26). | Med | S | Done |
| 161 | Extrapolations and their draws exported | A fitted curve's survival and its draws written to a file for another model (survey E47). | Low | S | Done |
| 162 | Survival and multi-state data reshaped | Progression and death times as one row per possible move, and back (survey E52). | Low | S | Done |
| 163 | A cure curve's hazard, quantiles and mean | From given parameters (survey E55). | Low | S | Done |
| 164 | Hazards from survival tables | A Kaplan-Meier table turned into a hazard table (survey E62). | Low | S | Done |
| 165 | An odds ratio applied to a curve | A curve from a reference curve and an odds ratio (survey E68). | Low | S | Done |
| 166 | Censored data simulated from a curve | Synthetic trial data from a fitted or given curve (survey E78). | Low | S | Done |
| 167 | Partitioned survival over all curve combinations | Every pair of progression-free and overall survival curves run at once (survey E73). | Med | S | Done |
| 168 | Distributions and dependence fitted to several data series | Each column's distribution and their rank correlations, ready for the PSA (survey E75, E76). | Low | S | Done |
| 169 | Multi-state fits checked against the data | Aalen-Johansen state occupancy against the fitted model's, and each way out's cumulative incidence (survey E35, E44). | Low | M | Done |
| 170 | Contrasts of standardized curves | Differences and ratios of standardized curves, with intervals (survey E38). | Low | S | Done |
| 171 | More EVPPI methods | A linear metamodel by choice and single-parameter binning (survey I08, I09). | Low | S | Done |
| 172 | Value of information for estimation | The expected fall in an output's variance from learning inputs (survey I29). | Low | S | Done |
| 173 | Calculations as inputs of sensitivity analyses | A calculation's EVPPI and its place among the PSA's drivers (survey H51). | Med | S | Done |
| 174 | One- and two-way curves from the PSA | The expected net benefit as a function of one or two inputs, from the PSA's metamodel (survey G18). | Med | S | Done |
| 175 | A stress test at extreme percentiles | Several inputs at their unfavorable percentiles at once (survey G11). | Med | S | Done |
| 176 | The nearest valid correlation matrix | An inconsistent correlation matrix replaced by the nearest valid one (survey H16). | Low | S | Done |
| 177 | Antithetic sampling | Mirrored PSA samples for smaller Monte Carlo error (survey H30). | Low | S | Done |
| 178 | PSA samples filtered and outputs fitted | Results of a subset of samples, distributions fitted to an output's samples, chosen numbers of samples for slow analyses (survey K10, K11, L49). | Low | S | Done |
| 179 | Endpoints resampled together | A bootstrap that refits several endpoints on the same resampled patients, keeping their correlation (survey H19). | Med | M | Done |
| 180 | Convergence plots of a Bayesian calibration | Trace and autocorrelation plots (survey H21). | Low | S | Done |
| 181 | Optimization over the PSA and trade-offs | A decision variable optimized for the expected net benefit over the PSA, and the cost-QALY trade-off curve (survey F06, F07). | Med | M | Done |
| 182 | A minimum effect and a maximum cost in the choice of strategy | Constraints beside the threshold (survey J18). | Low | S | Done |
| 183 | The best choices as a table and a reduced tree | The best option at each decision node (survey A24). | Low | S | Done |
| 184 | Decision rules and risk attitudes | Maximin, maximax and minimax regret, and certainty equivalents from a risk tolerance (survey A26, A27). | Low | S | Done |
| 185 | Summation nodes and probabilities that need not add up to 1 | Nodes whose branches all happen (survey A06, A11). | Low | S | Done |
| 186 | Label nodes, collapsed subtrees and zoom in tree diagrams | With values in the labels (survey A05, L20, L21). | Low | M | Done |
| 187 | A lifetime horizon from the cohort | The horizon at which nearly everyone has died, and a stopping rule (survey B14). | Med | S | Done |
| 188 | Resource use over time | Units in use and queues each period of a simulation, for capacity planning (survey C34). | Med | S | Done |
| 189 | Leaving a queue after a wait | Patients who stop waiting for a resource (survey C30). | Low | M | Done |
| 190 | Statistics of one's choice | Medians, shares above a value and other statistics of simulation outputs (survey K08). | Med | S | Done |
| 191 | A carbon footprint | Emissions from the costs or resources, as an outcome (survey J26). | Low | S | Done |
| 192 | Transition probabilities from patient records | Counts of moves between states at visits made into probabilities with Dirichlet uncertainty (survey L17). | Med | M | Done |
| 193 | Forecasts for the budget impact | Population or uptake projected from past years (survey F11). | Low | S | Done |
| 194 | Transitions from a multinomial logistic regression | Fitted to patient records, as hesim's (survey E29). | Low | M | Done |
| 195 | Tables with several columns | Lookup tables by two values, such as age and sex (survey D14). | Low | M | Done |
| 196 | The cohort's movement animated | Each state's share over the cycles on the diagram, with play (survey L27). | Low | S | Done |
| 197 | Run on demand | The base case run by a button for large models (survey L47). | Low | S | Done |
| 198 | A watch window | Chosen values and results kept in view while editing (survey M08). | Low | S | Done |
| 199 | Colors for inputs and outputs in the tables | Uncertain inputs, formulas and results told apart (survey M11). | Low | S | Done |
| 200 | Stepping through a run | Previous and next through a cohort's cycles and a patient's events (survey M15). | Low | S | Done |
| 201 | A chart builder | Any variable in a chart of one's choice (survey K16). | Med | M | Done |
| 202 | Report templates | Text of one's own with placeholders filled with the results (survey K23). | Med | M | Done |
| 203 | Results precomputed for others | Results for combinations of inputs in a file others can browse (survey K32). | Low | M | Done |
| 204 | Zoom by dragging on plots | Without a charting library (survey K18, item 149). | Low | S | Done |
| 205 | An operations example | A clinic's patient flow (survey N27). | Low | S | Done |
| 206 | A developer guide | How the code is laid out, built, tested and extended (survey N17). | Low | S | Done |

### All the survey's open gaps, for your choice (26 December 2026)

Every feature the survey found that PExEasy still lacks (No) or has only in part (Partial),
after items 155 to 206: 102 in all, listed with their codes in
`notes/tools-survey-2/open-gaps.md`. Those without an item of their own are numbered here; the
others already have one: 72 (live Excel: D19, K14, K30, L33), 74 (languages: L04), 104 (paper:
N22), 108 (videos: N19) and the deferred 143 to 153. E58 (the Weibull of network meta-analyses)
turned out to be covered by `surv_fp(time, b0, b1, p1 = 0)`, and A17's noisy-OR by `combine_prob()`. Claude's call is the status: Recommended (worth
building now), Optional (buildable, of little value), Large project, Needs your OK, or Not
recommended; each waits on your choice.

| # | Feature | What it would give | Value | Size | Status |
|---|---|---|---|---|---|
| 207 | Exact time in each state for models of rates | Survey B04. With yearly rates, each cycle's time in each state integrated exactly (the exponential of an augmented matrix) instead of a half-cycle correction: continuous-time results on the cycles. | Med | S | Done |
| 208 | Matrix functions in simulation formulas | Survey D04. solve(), det(), chol(), crossprod() and a matrix power beside %*%, t() and diag(). | Low | S | Done |
| 209 | Poly-Weibull survival fits | Survey E14. A sum of two or more Weibull hazards, such as one per cause, fitted and used as a curve in formulas. | Med | M | Done |
| 210 | Survival distributions of your own | Survey E15. A hazard written as a formula with its parameters, fitted to data by maximum likelihood and used as a curve. | Med | M | Done |
| 211 | Right-truncated survival data | Survey E22. Fits to data seen only when the event happened before a date, beside the delayed entry already there. | Low | S | Done |
| 212 | A fixed probability turned into a Weibull form | Survey F03. A formula function giving each cycle's Weibull probability that matches a fixed probability over a period, for a chosen shape, such as before calibrating the shape. | Low | S | Done |
| 213 | Limits on outputs in the optimizer | Survey F05. pex_optimize() keeping only values whose QALYs, costs or other outputs meet limits, beside the budget. | Low | S | Done |
| 214 | Regression models fitted to data | Survey F10. Linear, logistic and Poisson regressions (base R's glm()) of patient data, their coefficients and covariance put into the model as parameters, such as risk equations. | Med | M | Done |
| 215 | Low and high versions of tables in the one-way analysis | Survey G15. A table's low and high versions, such as a life table 20% lower and higher, as inputs of the one-way analysis and its tornado. | Med | M | Done |
| 216 | Convergence statistics of MCMC calibrations | Survey H21. Gelman-Rubin R-hat and effective sample sizes beside the trace and autocorrelation plots. | Low | S | Done |
| 217 | Value of information by restructuring a tree | Survey I02. The value of knowing a chance node's outcome before choosing, found by moving the node before the decision, as decision-analysis software does. | Med | M | Done |
| 218 | A front end designed by the modeler | Survey L25. The Present page's inputs, labels and text chosen by the modeler and saved with the model, and a link that opens straight there, for users who should not see the build pages. | High | M | Done |
| 219 | Logic nodes in trees | Survey A04. A node kind whose branches carry conditions, the first true one taken, instead of probabilities of 1 and C. | Low | S | Done |
| 220 | A stopping rule written as a formula | Survey B14. The horizon ends at the first cycle where a condition of your own on the trace holds, beside the share alive. | Low | S | Done |
| 221 | Time units and a start date for simulations | Survey C06. Simulation times in days, weeks or months, and results by calendar date. | Low | M | Done |
| 222 | Batches of patients | Survey C31. Patients seized and released as a group, such as a group session, through the engine's batch functions. | Low | M | Done |
| 223 | Two simulations joined into one | Survey C36. The events and items of two simulations combined with prefixes, for several diseases at once. | Low | M | Done |
| 224 | Parameters that are vectors | Survey D03. A parameter holding a vector, read by index in formulas; lookup tables with two keys already cover most uses. | Low | M | Done |
| 225 | Tables with several value columns | Survey D14. A table read by column name, such as costs by age for several resources. | Low | S | Done |
| 226 | Competing risks as a mixture model | Survey E27. The probability of each cause and the time to it given that cause, fitted together. | Low | M | Done |
| 227 | Copulas other than the Gaussian | Survey E76, H17. Clayton, Gumbel, Frank and t copulas for the PSA's dependence, fitted to data by Kendall's tau. | Low | M | Done |
| 228 | Statistics and tests of data in the app | Survey F09. Summaries, correlations and standard tests of an uploaded table. | Low | M | Done |
| 229 | Smoothing and ARIMA forecasts | Survey F11. Exponential smoothing and autoregressive models (base R) beside pex_forecast()'s trends. | Low | S | Done |
| 230 | Shifted distributions | Survey H08. A shift setting for a parameter's distribution; a calculation already gives the shifted values. | Low | S | Done |
| 231 | Distributions made of others | Survey H09. Sums, compounds and splices of distributions as a parameter's distribution; calculations already give sums. | Low | M | Done |
| 232 | A choice of random number generator | Survey H27. The generator of the cohort PSA chosen among R's; simulations keep theirs, which their streams need. | Low | S | Done |
| 233 | Study designs of your own for the EVSI | Survey I22. In R, a design given as a function that simulates the study's data, its EVSI by regression on a summary of the data. | Low | M | Done |
| 234 | Benefit-risk with uncertain weights | Survey J25. Stochastic multicriteria acceptability analysis (SMAA) beside the MCDA. | Low | M | Done |
| 235 | Results as JSON for other software | Survey K28. Every table of results in one JSON file for dashboards and scripts. | Low | S | Done |
| 236 | Pieces that cannot be changed | Survey L14. Sealed pieces and templates that others reuse as they are. | Low | S | Done |
| 237 | More ready-made pieces | Survey L15. A screening programme, treatment stopping rules, tunnel states and others in the Pieces dialog. | Med | M | Done |
| 238 | Buttons on the Present page | Survey L23. Buttons that run the PSA or switch scenarios in a meeting. | Low | S | Done |
| 239 | Questions for stakeholders | Survey L26. Questions on the Present page whose answers are saved to a file. | Low | S | Done |
| 240 | Simulated patients animated | Survey L27. A simulation's patients moving between states on the diagram over time. | Low | M | Done |
| 241 | Simulations on a cluster from R | Survey L43. run_sim_parallel() using the future plan you set, such as a cluster; R only (item 143 keeps servers out of the website). | Low | S | Done |
| 242 | Where a model spends its run time | Survey L52. The time each formula and analysis takes, for slow models. | Low | S | Done |
| 243 | Rules shown on the event diagram | Survey M10. Each event's reactions drawn on the simulation's diagram. | Low | S | Done |
| 244 | A formula debugger | Survey M14. A formula's parts evaluated at a chosen cycle or patient; the formula over time already exists. | Low | S | Done |
| 245 | Who changed each version | Survey M25. A name kept with each saved version and shown with its changes. | Low | S | Done |
| 246 | Pre-emption in queues | Survey C29. A higher-priority patient interrupting a lower one, who keeps the rest of their time: a change to the engine's compiled queue. | Low | L | Done |
| 247 | Cohort and individual parts in one model | Survey C42. A cohort model handing people to a simulation, or events added to a Markov model. | Low | L | Done |
| 248 | Nested submodels | Survey L13. Submodels shown at several levels, beyond linked subtrees. | Low | L | Done |
| 249 | A simulation built from an event log | Survey L17. Events and the times between them taken from records of patient, activity and time; visit records already give Markov transitions. | Low | L | Done |
| 250 | Units checked through formulas | Survey M04. Units on every input and each formula checked for consistent units. | Low | L | Done |
| 251 | Password-locked model files | Survey M32. Files encrypted in the browser with a password; reading them in R would need a package (openssl) you would have to agree to. Built on 27 Dec 2026 with your OK, openssl in Suggests (D372): Save locks in the browser; `pex_write_json()`/`pex_read_json()` with `password`. | Low | M | Done |
| 252 | Interaction among simulated people | Survey C23. Links between people beyond shared resources lead toward transmission models, which you ruled out. | Low | L | Not recommended |
| 253 | Routing by trained machine-learning models | Survey C26. Models in other languages cannot run inside the formula sandbox; a fitted regression's coefficients already can. | Low | L | Not recommended |
| 254 | Saving and resuming a running simulation | Survey C33. The engine's event queue lives in compiled code; the warm-up covers the main use. | Low | L | Not recommended |
| 255 | Automatic names for inputs | Survey D11. A spreadsheet's need: every input in PExEasy has a name. | Low | S | Not recommended |
| 256 | Interactive value dossiers | Survey K33. Moved to section 4, after the release (your choice, 26 Dec 2026). | Low | L | Moved |
| 257 | An AI assistant | Survey L05. Needs a server and an API key, and would send models elsewhere; the website keeps them in the browser. | Low | L | Not recommended |
| 258 | Inputs changed while a simulation runs | Survey L24. Runs take seconds; inputs change between runs. | Low | M | Not recommended |
| 259 | Exact fractions | Survey L51. Cancelled on 26 Dec 2026 (your choice): rounding errors are far below any decision's precision. | Low | M | Cancelled |
| 260 | Pausing a running simulation | Survey M15. The engine runs as one call; stepping through a run afterwards is there (item 200). | Low | L | Not recommended |
| 261 | Version control from inside the tool | Survey M27. Needs git in the browser or a server; model files and R scripts go into git outside. | Low | L | Not recommended |

### Not recommended

- Infectious-disease and transmission models: never (your decision, 25
  December 2026).
- A hosted server, user accounts or live co-editing: they need servers, and
  the point is a free website that runs in the browser.
- Saving to cloud drives: it needs sign-in through a server.

## 2. Check, test and release

Work that checks the tool or puts it out, not new features. Who: Claude, you,
or both. Status: To do, Waiting on you, Optional, Not the goal.

### Testing pass

| # | Task | Details | Who | When | Status |
|---|---|---|---|---|---|
| T1 | The full test suite in both locales | Over 250 test blocks have not run together since 11.9; the new ones ran once each. | Claude | Before release | To do |
| T2 | R CMD check | | Claude | Before release | To do |
| T3 | The full cross-check against eleven other packages, with its large runs | 7,354 numbers agreed at the last full run. | Claude | Before release | To do |
| T4 | The web check in Chromium, Firefox and WebKit | With the screens added since 11.9: EVSI designs, discount changes, calibration counts, curve averages and scenarios, outcomes in their own units, the distribution calculator, plot downloads, languages, accessibility; and the site's simulation engine. | Claude | Before release | To do |
| T5 | The macOS check | | Claude | Before release | To do |
| T6 | A code review and a security review of everything changed since 11.9 | Then everything that fails is fixed. | Claude | Before release | To do |
| T7 | The test gaps filled | The PSA edge cases of `run_sim_parallel()`, the DSA and PSA buttons in `testServer()`, tests of the browser code. | Claude | Before release | To do |

### Checks by hand

| # | Task | Details | Who | When | Status |
|---|---|---|---|---|---|
| T8 | The reference cases and NICE's severity values against the current documents | | Claude | Before release | To do |
| T9 | The price index snapshot rebuilt | The inflation and currency data. | Claude | Before release | To do |
| T10 | The workbook and the Word files opened in LibreOffice | | Claude | Before release | To do |
| T11 | One workbook opened in Excel and one report in Word | Claude has neither. | You | Before release | Waiting on you |
| T12 | Your trial of the preview | After the testing pass. | You | Before release | Waiting on you |
| T13 | The changed tests and Claude's calls reviewed | `notes/progress.md` "Changed tests" (38) and `notes/calls.md`. | You | Before release | Waiting on you |
| T14 | The site tried on a phone | The About page then says whether a computer works better. | You | At release | Waiting on you |
| T15 | A native reader for each language | Not needed: the languages were cancelled (item 74). | You | Before release | Not the goal |
| T16 | Pilot testing with other modelers | Just before the release. | You | Before release | Waiting on you |
| T17 | An accessibility check with a screen reader | Beyond the basics of D240. | Both | After release | Optional |

### Release and hosting

| # | Task | Details | Who | When | Status |
|---|---|---|---|---|---|
| T18 | The author's names (F2) and the marketing description (D174) | | You | Before release | Waiting on you |
| T19 | One browser check, then the merge into main after your go | The public site still shows 23 December's version. | Both | At release | To do |
| T20 | Release v1.0.0 on GitHub with a DOI from Zenodo | Through your account. | Both | At release | To do |
| T21 | R-universe | You create its small registry repository; Claude gives the steps (D153). | Both | At release | To do |
| T22 | Reports to WARDEN's author and the other packages' authors | Claude drafts, you send (A2, A3; and hesim's partitioned survival vignette, whose medical costs take the states in alphabetical order, D333). Not drafted yet. | Both | At release | To do |
| T23 | The check of the live site | `check_pexeasy_live.js docs` at each publication; every check by hand at a release (D157). | Claude | Each publication | To do |
| T24 | Visitor counts (G3) | Waits for GoatCounter's code. | You | At release | Optional |
| T25 | GitHub's "forked from WARDEN" label removed | GitHub's support removes it on request. | You | At release | Optional |
| T26 | An email to NICE's Decision Support Unit about the utility norms | D226. | You | Before release | Optional |
| T27 | A tutorial and short videos (item 108) | Screen recordings of building and analyzing a model, made after the pilot's feedback, just before the release (your choice, 26 December 2026). | Both | Just before release | To do |
| T28 | CRAN | If ever: the maintainer's details, WARDEN's author's view of the corrected copy, `R CMD check --as-cran`. | Both | If ever | Not the goal |

## 3. Gaps and limits of the code

What the code cannot do, or has not proved, as it stands after 11.122.
Missing features are in section 1. Kind: Untested, By design, Not built yet,
Engine (WARDEN's code), Data, Code health.

### Not proved yet

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L1 | Over 250 test blocks have not run together since 11.9 | A change may have broken an older feature unseen. | Untested | T1 |
| L2 | Screens added since 11.9 were checked in Chromium only, or not at all | A screen may fail in Firefox or Safari. | Untested | T4 |
| L3 | No tests of the browser code | The grid, digitizer and website scripts are checked only by click-throughs. | Untested | T7 |
| L4 | The workbook and Word files have not been opened in Excel or Word | They follow the file formats, unproved in the programs. | Untested | T10, T11 |
| L5 | The translations have not been read by native readers | Wording may be wrong. | Untested | T15 |
| L6 | Several cores' probabilistic analyses of simulations are untested at their edges | | Untested | T7 |

### Limits by design

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L7 | At most 100,000 events per patient in a strategy | Guards the website against runaway files; no real model needs more. | By design | Keep (D150) |
| L8 | Simulations keep one discount rate for the whole time horizon | Rates that change after some years apply to cohort models only. | By design | Keep (D249) |
| L9 | Decision trees have no time | No discounting and no analyses over time; they are refused with a message. | By design | Item 1 adds a Markov model after a tree |
| L10 | Formulas run in a sandbox | Listed functions only, no `$` or `[[`, at most 5,000 characters each. | By design | Keep (D21); D219 if the length limit bites |
| L11 | Partitioned survival curves cannot use the time since entering a state | | By design | Keep |
| L12 | The builder's Markov models take no yes/no characteristics | Its simulations do. | By design | Item 3 would allow them |
| L13 | The builder's repeated events: at most 52 a year; its step 8 runs up to 10,000 people | | By design | Keep (D164) |
| L14 | Calibration refuses patient-level simulations | Too slow as runs are now. | By design | Item 43 |
| L15 | A Kaplan-Meier curve with a tail takes one fitted curve, not an average | | By design | Keep (D253) |
| L16 | Random draws' parameters are checked on each run's first patient only | Faster; a value that goes wrong only for later patients is not checked by PExEasy. | By design | Keep (D126) |
| L17 | A study's costs in the ENBS are normal, not log-normal | | By design | Keep (D251) |
| L18 | Text in some simulation helpers' arguments gives R's own messages | `rpoisgamma()` and `draw_tte()`, not PExEasy's plain words. | By design | Keep (D126) |
| L19 | Links leave out patient data | Model files keep it. | By design | Keep (D73) |
| L20 | The website's first visit downloads 52 to 62 MB, and simulations download their engine at the first run | Long runs are better in R on a computer. | By design | Item 61; D182 |
| L21 | Several cores only on a computer | The website runs simulations on one. | By design | Item 87 |
| L22 | The website is built from the R sources, not the package | A new package dependency would break it; a test scans for them. | By design | Keep (D113) |
| L23 | The app is in English only | Other languages were cancelled. | By design | Item 74 |
| L34 | Outcomes counted in their own units are for cohort models and trees | A simulation counts events in its outcomes of kind "other", without the cost of each one avoided; no one-way or scenario analysis of an outcome's cost yet. | Not built yet | Later (D255) |
| L35 | SVG downloads only where R can write them (cairo) | The website may offer PNG and PDF only. | By design | Keep (D257) |
| L36 | Prices, headroom and the value of implementation are not in the report, methods or R script | The report, methods and workbook take them, as the app has run them; the R script writes their calls as a template (11.204, D235). | Done | Done |
| L37 | Ireland's and Poland's thresholds are unsettled | Ireland's 45,000 EUR predates the 2021 agreement, which names none; Poland's is a rule (three times GDP per capita) without its current value. | Data | Check at the testing pass (D273) |
| L38 | Simulations count every cost category | A simulation's cost outcomes have a perspective: the payer's leaves society's out of the totals, the patients and the years (11.205, D278). | Done | Done |
| L39 | EQ-5D: two built-in value sets and no 5L-3L mapping | `pex_eq5d()` has the UK 3L and England 5L built in and takes other additive sets as lists; the 5L to 3L mapping (NICE DSU) is not included. | Missing | Add verified value sets and the mapping |
| L40 | Cycles of different lengths in one run | Item 4 is met by short cycles and yearly sums (`pex_by_year()`); one run with weekly then yearly cycles is not built, as the cycle length enters the engine in about 25 places. | Missing | Build after the testing pass |
| L41 | Person-by-person runs keep time in state but no counts of past events | `pex_microsim()` gives each person's own time in a state; models whose risks depend on past events are patient-level simulations, whose items count events (D292, 11.206). | By design | Keep (D292) |
| L42 | Covariate fits give curves at the average patient | `pex_fit_survival(standardize = TRUE)` gives standardized curves over the data's people, as `pex_survival_fit(standardize =)` (11.208); the simulation builder's use of each patient's covariates waits with L47. | Partial | Builder part with L47 |
| L43 | Relative survival curves are combined by hand | `pex_combine_relative()` rewrites a relative curve's formulas with the model's life table: survival times the population's, probabilities combined with its cycle's risk of death (11.207). | Done | Done |
| L44 | Treatment switching by RPSFTM only | `pex_rpsftm()` and `pex_two_stage()` (the simplified two-stage method, 11.210) give adjusted times; inverse probability of censoring weights and a bootstrap of the adjusted hazard ratio are not built. | Partial | Add IPCW |
| L45 | Plots restyled by color only | `pex_plot_frame()` and the setting *Downloaded plots* give plots a title and axis ranges of one's own (11.206); plots without axes keep theirs. | Done | Done |
| L46 | No unit costs by country shipped | `pex_unit_costs()` and `pex_add_unit_costs()` bring a user's table of unit costs to one price year and currency and record sources and licenses; PExEasy ships no national lists. | Partial | Add national lists once their licenses and yearly updates are checked |
| L47 | The builder makes no characteristics that change, nor queues | Treatment sequences have their own dialog; characteristics gained during a simulation and capacity limits are made on the simulation's pages after Create, as the builder's step 3 says. | Partial | Build them in the builder once mid-state re-draws are designed for first-year rates, effect durations and fading |

### The simulation engine (WARDEN's code)

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L24 | `draw_tte()`'s `beta_tx` follows WARDEN's directions | | Engine | Keep (D170) |
| L25 | WARDEN's `extract_from_reactions()` fails on `qtimecov()`'s `function(.time)` | Corrected in PExEasy's copy: a function definition is kept as it is and not read inside (11.209). | Done | Done |
| L26 | WARDEN's own Markov article counts the starting cohort twice | PExEasy's copy is corrected; WARDEN's site still shows the original. | Engine | Report (T22) |
| L27 | The engine's parallel runs need `library(PExEasy)` | | Engine | Keep, or item 89 |

### Data

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L28 | Utility norms are the UK's only | | Data | Item 63 |
| L29 | The distributional analysis and the severity weights use England's numbers | | Data | Items 83, 84 |
| L30 | Ten reference cases; Ireland's is missing | | Data | Items 75, 77 |
| L31 | The inflation and currency data are a snapshot | They age until rebuilt. | Data | T9 |

### Code health

| # | Gap or limit | What it means | Kind | What we do |
|---|---|---|---|---|
| L32 | Five files over 4,000 lines | `pex_app_f.R` 6,810, `pex_analysis_f.R` 6,073, `pex_des_f.R` 5,237, `pex_model_f.R` 4,671, `pex_app_wizard_f.R` 4,354: slow to review. | Code health | Item 88 |
| L33 | The engine's build cache misses after most commits | Its key covers every R file, kept for correctness; previews take minutes longer. | Code health | Keep (D239) |

## 4. After the release

Work that waits until version 1.0.0 is out (your choices: the live Excel model on 25
December 2026, the paper and interactive value dossiers on 26 December 2026).

| # | Feature | What users get | Value | Size | Status |
|---|---|---|---|---|---|
| 104 | A paper describing PExEasy | A software paper in a journal, citable; 8 of the surveyed tools have one (N22). Needs you as an author; right after the release, citing its DOI. | Med | M | Right after release |
| 72 | A live Excel model | Cohort models and trees written as Excel formulas, with the probabilistic samples and results as values. | High | L | After release |
| 256 | Interactive value dossiers | Survey K33. A value dossier made with the model: the clinical evidence, burden of disease, the model and its results and the references in one page that payers can browse, its results kept live from the model. The report, slides, Present page and precomputed results page already cover the model's part. | Low | L | After release |
