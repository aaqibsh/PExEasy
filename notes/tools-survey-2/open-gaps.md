# The survey's open gaps for PExEasy (26 December 2026)

Every feature of the bottom-up tools survey that PExEasy still lacks (No) or has only in part
(Partial), after the builds up to master items 155-206: 102 features (E58, the Weibull of
network meta-analyses, turned out to be covered by `surv_fp(p1 = 0)`). Each has an item of the
master list (`notes/MASTER.md` and its page) and Claude's call. Items 207-261 are new and wait
on your choice; the others were decided earlier. A feature's survey description is in
`master-features.csv`; what PExEasy has today is in `pexeasy.csv` and `pexeasy-updates.csv`.

| Code | Area | Feature | PExEasy now | Item | Claude's call |
|---|---|---|---|---|---|
| E03 | Survival analysis and distribution fitting | Bayesian survival model fitting | No | 147 | Recommended |
| B04 | Cohort state-transition and partitioned survival models | Continuous-time cohort models from hazard rates | Partial | 207 | Recommended |
| D04 | Inputs, parameters and data | Matrix algebra functions in formulas | Partial | 208 | Recommended |
| E14 | Survival analysis and distribution fitting | Poly-Weibull survival fit | No | 209 | Recommended |
| E15 | Survival analysis and distribution fitting | Fit user-defined survival distributions | No | 210 | Recommended |
| E22 | Survival analysis and distribution fitting | Right-truncated survival data | No | 211 | Recommended |
| F03 | Calibration, optimization and statistical analysis | Fixed probability converted to Weibull form | No | 212 | Recommended |
| F05 | Calibration, optimization and statistical analysis | Optimization of decision variables under constraints | Partial | 213 | Recommended |
| F10 | Calibration, optimization and statistical analysis | Regression and prediction models fitted to data | Partial | 214 | Recommended |
| G15 | Deterministic sensitivity and scenario analysis | Sensitivity analysis of table inputs | Partial | 215 | Recommended |
| H21 | Probability distributions and probabilistic analysis | MCMC convergence diagnostics | Partial | 216 | Recommended |
| I02 | Value of information | Value of information by tree restructuring | No | 217 | Recommended |
| L25 | Interface, integration and computing | Custom front end for model users | Partial | 218 | Recommended |
| A04 | Decision trees and decision analysis | Logic nodes for conditional branching | Partial | 219 | Optional |
| B14 | Cohort state-transition and partitioned survival models | Termination condition and maximum cycles | Partial | 220 | Optional |
| C06 | Individual-level, discrete event and hybrid simulation | Time units and run length | Partial | 221 | Optional |
| C31 | Individual-level, discrete event and hybrid simulation | Batching and splitting entities | No | 222 | Optional |
| C36 | Individual-level, discrete event and hybrid simulation | Several diseases modeled at once | Partial | 223 | Optional |
| D03 | Inputs, parameters and data | Array and matrix parameters | Partial | 224 | Optional |
| D14 | Inputs, parameters and data | Built-in data tables for inputs | Partial | 225 | Optional |
| E27 | Survival analysis and distribution fitting | Competing risks by mixture models | No | 226 | Optional |
| E76 | Survival analysis and distribution fitting | Fit a copula to multivariate data | Partial | 227 | Optional |
| H17 | Probability distributions and probabilistic analysis | Copulas for dependence between inputs | Partial | 227 | Optional |
| F09 | Calibration, optimization and statistical analysis | Descriptive statistics and hypothesis tests on data | Partial | 228 | Optional |
| F11 | Calibration, optimization and statistical analysis | Time-series forecasting from historical data | Partial | 229 | Optional |
| H08 | Probability distributions and probabilistic analysis | Shifted distributions | Partial | 230 | Optional |
| H09 | Probability distributions and probabilistic analysis | Distributions combined from other distributions | Partial | 231 | Optional |
| H27 | Probability distributions and probabilistic analysis | Choice of random number generator | No | 232 | Optional |
| I22 | Value of information | User-defined study designs for EVSI | No | 233 | Optional |
| J25 | Outcomes and economic evaluation results | Quantitative benefit-risk models | Partial | 234 | Optional |
| K28 | Model outputs, reports and export | Results sent to external analysis software | Partial | 235 | Optional |
| L14 | Interface, integration and computing | Reusable components, libraries and templates | Partial | 236 | Optional |
| L15 | Interface, integration and computing | Domain-specific block libraries | No | 237 | Optional |
| L23 | Interface, integration and computing | Input controls such as sliders and buttons | Partial | 238 | Optional |
| L26 | Interface, integration and computing | Presentation mode for stakeholders | Partial | 239 | Optional |
| L27 | Interface, integration and computing | Animation of simulation runs | Partial | 240 | Optional |
| L43 | Interface, integration and computing | Distributed runs on clusters or cloud servers | No | 241 | Optional |
| L52 | Interface, integration and computing | Profiling of run time and memory | No | 242 | Optional |
| M10 | Quality assurance, collaboration and security | Visual overlays of model rules | No | 243 | Optional |
| M14 | Quality assurance, collaboration and security | Breakpoints and step-by-step code debugging | No | 244 | Optional |
| M25 | Quality assurance, collaboration and security | Version history and change tracking | Partial | 245 | Optional |
| C29 | Individual-level, discrete event and hybrid simulation | Priorities and pre-emption | Partial | 246 | Large project |
| C42 | Individual-level, discrete event and hybrid simulation | Hybrid models combining several methods | Partial | 247 | Large project |
| L13 | Interface, integration and computing | Hierarchical submodels | No | 248 | Large project |
| L17 | Interface, integration and computing | Model structure generated from an event log | Partial | 249 | Large project |
| M04 | Quality assurance, collaboration and security | Units of measure with consistency checks | Partial | 250 | Large project |
| M32 | Quality assurance, collaboration and security | Password protection of models | Partial | 251 | Needs your OK |
| C23 | Individual-level, discrete event and hybrid simulation | Interaction among simulated individuals | Partial | 252 | Not recommended |
| C26 | Individual-level, discrete event and hybrid simulation | Routing by trained prediction models | No | 253 | Not recommended |
| C33 | Individual-level, discrete event and hybrid simulation | Save and resume simulation state | No | 254 | Not recommended |
| D11 | Inputs, parameters and data | Automatic names for inputs and outputs | No | 255 | Not recommended |
| K33 | Model outputs, reports and export | Interactive value dossiers | No | 256 | Not recommended |
| L05 | Interface, integration and computing | AI assistant | No | 257 | Not recommended |
| L24 | Interface, integration and computing | Change parameters while a simulation runs | No | 258 | Not recommended |
| L51 | Interface, integration and computing | Exact fraction arithmetic | No | 259 | Not recommended |
| M15 | Quality assurance, collaboration and security | Step through a run and inspect it | Partial | 260 | Not recommended |
| M27 | Quality assurance, collaboration and security | Integration with external version control | No | 261 | Not recommended |
| D19 | Inputs, parameters and data | Links to spreadsheet models | Partial | 72 | After the release: live Excel |
| K14 | Model outputs, reports and export | Simulation statistics as worksheet functions | No | 72 | After the release: live Excel |
| K30 | Model outputs, reports and export | Model translated into code or a spreadsheet | Partial | 72 | After the release: live Excel |
| L33 | Interface, integration and computing | Runs inside desktop spreadsheet software | No | 72 | After the release: live Excel |
| N22 | Licensing, support and learning resources | Papers describing the tool | Partial | 104 | After the release: paper |
| N19 | Licensing, support and learning resources | Video tutorials | No | 108 | Before the release: videos |
| A16 | Decision trees and decision analysis | Markov decision processes and POMDPs | No | 146 | Deferred: a project of its own |
| F08 | Calibration, optimization and statistical analysis | Reinforcement learning on simulation models | No | 146 | Deferred: a project of its own |
| D18 | Inputs, parameters and data | Connections to external databases | No | 150 | Deferred: against the formula sandbox |
| H37 | Probability distributions and probabilistic analysis | User code run during simulations | Partial | 150 | Deferred: against the formula sandbox |
| L39 | Interface, integration and computing | Calls to external code or programs | Partial | 150 | Deferred: against the formula sandbox |
| L40 | Interface, integration and computing | Extend the tool with plug-ins | No | 150 | Deferred: against the formula sandbox |
| A13 | Decision trees and decision analysis | Influence diagrams | No | 144 | Deferred: another kind of model |
| A14 | Decision trees and decision analysis | Bayesian networks with probabilistic inference | No | 144 | Deferred: another kind of model |
| A15 | Decision trees and decision analysis | Decision networks for asymmetric problems | No | 144 | Deferred: another kind of model |
| A17 | Decision trees and decision analysis | Canonical probability models (noisy OR, MAX) | Partial | 144 | Deferred: another kind of model |
| A18 | Decision trees and decision analysis | Probability trees and decision diagrams over variables | No | 144 | Deferred: another kind of model |
| A19 | Decision trees and decision analysis | Load observed evidence from a file | No | 144 | Deferred: another kind of model |
| A20 | Decision trees and decision analysis | Comparison of evidence cases in probabilistic networks | No | 144 | Deferred: another kind of model |
| F12 | Calibration, optimization and statistical analysis | Learning probabilistic networks from data | No | 144 | Deferred: another kind of model |
| L35 | Interface, integration and computing | Server-side computation | Partial | 143 | Deferred: needs a server |
| M29 | Quality assurance, collaboration and security | Several people edit one model | No | 151 | Deferred: needs accounts and a server |
| M30 | Quality assurance, collaboration and security | Approval workflow before release | No | 151 | Deferred: needs accounts and a server |
| M31 | Quality assurance, collaboration and security | Access control for shared content | No | 151 | Deferred: needs accounts and a server |
| M33 | Quality assurance, collaboration and security | Data security on hosted platforms | Partial | 151 | Deferred: needs accounts and a server |
| I05 | Value of information | EVPPI by INLA-SPDE approximation | No | 148 | Deferred: needs new packages |
| I06 | Value of information | EVPPI by adaptive regression splines | No | 148 | Deferred: needs new packages |
| I07 | Value of information | EVPPI by Bayesian additive regression trees | No | 148 | Deferred: needs new packages |
| C37 | Individual-level, discrete event and hybrid simulation | Agent-based models | No | 145 | Deferred: other kinds of simulation |
| C38 | Individual-level, discrete event and hybrid simulation | Spatial and geographic environments | No | 145 | Deferred: other kinds of simulation |
| C39 | Individual-level, discrete event and hybrid simulation | System dynamics stock-and-flow models | No | 145 | Deferred: other kinds of simulation |
| C40 | Individual-level, discrete event and hybrid simulation | Stocks and flows stratified by named dimensions | No | 145 | Deferred: other kinds of simulation |
| C41 | Individual-level, discrete event and hybrid simulation | Combined discrete and continuous simulation | No | 145 | Deferred: other kinds of simulation |
| N02 | Licensing, support and learning resources | Paid commercial license | No | 152 | Not applicable: a free tool |
| N03 | Licensing, support and learning resources | Free trial | No | 152 | Not applicable: a free tool |
| N04 | Licensing, support and learning resources | Academic and student licenses | No | 152 | Not applicable: a free tool |
| N05 | Licensing, support and learning resources | Editions, plans and optional modules | No | 152 | Not applicable: a free tool |
| N06 | Licensing, support and learning resources | Network and multi-user licenses | No | 152 | Not applicable: a free tool |
| N07 | Licensing, support and learning resources | Maintenance plan for upgrades and support | No | 152 | Not applicable: a free tool |
| N08 | Licensing, support and learning resources | Technical support from the vendor | No | 152 | Not applicable: a free tool |
| N10 | Licensing, support and learning resources | Consulting and model-building services | No | 152 | Not applicable: a free tool |
| L04 | Interface, integration and computing | Interface in several languages | No | 74 | Not planned: your decision |
| N11 | Licensing, support and learning resources | User community | No | 153 | Yours, after the release |
| N20 | Licensing, support and learning resources | Training courses | No | 153 | Yours, after the release |
| N21 | Licensing, support and learning resources | Companion book | No | 153 | Yours, after the release |

Counts: Optional: 28; Recommended: 13; Not recommended: 10; Deferred: another kind of model: 8; Not applicable: a free tool: 8; Large project: 5; Deferred: other kinds of simulation: 5; Deferred: against the formula sandbox: 4; After the release: live Excel: 4; Deferred: needs accounts and a server: 4; Deferred: needs new packages: 3; Yours, after the release: 3; Deferred: a project of its own: 2; Not planned: your decision: 1; Deferred: needs a server: 1; Needs your OK: 1; Before the release: videos: 1; After the release: paper: 1.
