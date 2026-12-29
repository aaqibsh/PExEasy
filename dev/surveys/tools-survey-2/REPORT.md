# Features of health economic modelling tools: a bottom-up documentary survey, and where PExEasy stands

26 December 2026.

## Summary

We surveyed 26 software tools for health economic modelling from their own
documentation, built the list of features they document from the bottom up,
and then rated PExEasy against that list. Claude agents (an AI system)
extracted 1,924 features from the tools' manuals, help pages, vignettes,
release notes and papers, read on 26 December 2026, and merged them into
476 master features in 14 areas, with every merge, link and exclusion
logged. No tool documents more than two-fifths of the list: TreeAge Pro
Healthcare documents 190 of the features in full, Simul8 108, Amua 98, @RISK
with the DecisionTools Suite 95 and AnyLogic 93, and most tools specialise
in a few areas. PExEasy, rated against the same list by the same rules, has
259 of the features in full and 106 in part, but it was rated from its own
code and documentation by its developer, while the other tools were rated
from their documentation alone, so its count is not directly comparable
with theirs. Its clearest gaps are the editing and decision-analysis
features of the decision-tree tools, optimisation, the features of
general-purpose simulation platforms, plots of the distribution of
simulated outcomes, and the support and training of commercial vendors. A
re-check of a random sample of the extracted features against their sources
found none unsupported (0 of 47 that could be opened; 95% interval 0% to
7.5%). Three checks made after the results support them. The sources
supported 53 of 60 sampled marks of the other tools in full and 5 in part;
4 of 49 sampled features marked Not documented (8%) were documented after
all, and 6 in part, so the other tools' counts are lower bounds; and a
blind second rating of 50 of PExEasy's features agreed with the first on 48
(Cohen's kappa 0.93), the two differences being features it gave PExEasy in
full. With these rates applied to every tool, PExEasy keeps the most
features in full unless a third of the other tools' Not documented features
are counted as present.

## 1. Background and aim

Software for health economic and decision-analytic modelling ranges from
commercial desktop programs and spreadsheet add-ins to general simulation
platforms, free graphical tools, web platforms and R packages. Comparisons of
such tools usually start from a list of features chosen by the authors, which
favours the features of the tool they know best. A first survey of 25 tools
for PExEasy (25 December 2026) did so, starting from PExEasy's own feature
list, so that a feature that another tool has and PExEasy lacks could not
appear.

This survey reverses the order. Its aim is to describe which features health
economic modelling tools document, building the list of features from the
tools' own documentation, and to place PExEasy among them, with every
judgement traceable to a source.

## 2. Methods

### 2.1 Design

A documentary analysis of software documentation in four steps: tool
selection, feature extraction (one inventory per tool, from its own
documentation), consolidation into a master feature list built from all
inventories, and rating of each tool and of PExEasy against that list. The
protocol (`PROTOCOL.md`) was committed to the project's repository on 26
December 2026 at 03:51 UTC (commit dc7b7d5), the briefs of the consolidation
and the script that joins its results at 03:55 UTC (commit d13db44), before
any consolidation or rating. The extraction brief was written and the
extraction started before the protocol; the protocol's note on timing says
what had been seen when it was written.

### 2.2 Tool selection

The 25 tools of the first survey were pre-specified: TreeAge Pro Healthcare,
Microsoft Excel with VBA, @RISK and the DecisionTools Suite, Oracle Crystal
Ball, Simul8, AnyLogic, Arena, Amua, OpenMarkov, SilverDecisions, hēRo3,
BaseCase, heemod, hesim, dampack, BCEA with BCEAweb, voi, survHE, flexsurv
with flexsurvcure, rdecision, WARDEN, simmer, SAVI, the DARTH tools and
IPDfromKM. A separate agent searched published evidence on the software used
for health economic models and HTA submissions for tools the first survey
missed, ranked them by use and inventoried the top four. Tools were excluded
by design when they were evidence synthesis or network meta-analysis tools
(a separate project), infectious-disease transmission tools (outside
PExEasy's scope), or general-purpose software without dedicated health
economic modelling features. The decisions, with their reasons, are in
`tool-selection.md`: DICE simulation was added; Python, MATLAB and Shiny were
assessed and excluded; Excel was kept as pre-specified, as the reference
platform for HTA models.

### 2.3 Feature extraction

Six Claude research agents (an AI system, Anthropic), working in parallel,
each inventoried a group of tools from the same written brief
(`agent-brief.md`, kept verbatim). The sources were each tool's official
documentation (manuals, help centres, reference indexes and function help,
vignettes, release notes, official feature pages) and peer-reviewed papers
about the tool, read on 26 December 2026; pages had to be opened (a search
snippet is not a source). The agents started from the source pages of the
first survey (`starting-sources.json`), which list pages, not features.

For each feature the agents recorded its name (at most 8 words), a
one-sentence description, an area, how it is provided (built-in interface,
built-in function or code, add-on or companion, user must program), its
status (documented, partial, or marketing only) and the source page with a
quote or paraphrase of at most 30 words. For each tool they recorded its
version, maintainer, kind, licence and price, platforms, the limits its
documentation states, and claims they could not confirm ("to test"), each
with a check a person could carry out. Memory was not a source; silence was
not taken as absence; there was no rating or comparison at this step. The
inventories are in `inventories/`, one JSON file per tool.

### 2.4 Consolidation into a master feature list

All tool features were pooled by a script (`build.py pool`), which gave each
a key (`tool:number`) and split them into six groups by the extraction
agents' areas. Because about 3,000 features are more than one agent can read
at once, consolidation was done in two stages (protocol deviation 1). In the
first, six agents each consolidated one group into candidate master features
(`consolidate-brief.md`): features describing the same capability in
different words were merged; capabilities a modeller would look for
separately were kept apart; a capability documented by one tool only was
kept if relevant to modelling; general software capabilities and duplicates
within a tool were left out with a reason; features whose only source was
neither the tool's documentation nor a peer-reviewed paper about it were left
out. In the second, one agent joined the six groups, merged duplicates across
them, settled the areas and gave each master feature an id
(`reconcile-brief.md`), and mapped each limit stated by a tool's
documentation to the master features it concerns, as absent or restricted.
A tool feature that bundles several capabilities was mapped to its main one;
after the join, agents listed the other master features that its own text
names (`bundle-brief.md`, protocol deviation 3), and each such link counts
towards its tool's marks like a mapping. Every decision is in the logs:
`merge-log.csv` (each tool feature and the master feature it went to, with
the links of bundled features marked "also"), `exclusions.csv` (each tool feature left out,
with its reason) and the agents' working files in `work/`.

### 2.5 Rating

Each tool's mark for each master feature was computed by the script
(`build.py build`) from these mappings: **Yes** when a merged feature of the
tool is documented; **Partial** when the only merged features are partial
(limited, or needing substantial manual work), need the user's own
programming, or come only through an add-on or companion that is not part
of the tool as surveyed (judged for each add-on by an agent, from the tool's
name in the survey and the feature's text or source), or when a stated
limit only restricts the capability; **No** when a stated limit
says the tool does not have it; **Not documented** otherwise, which is not
evidence of absence (a capability claimed only on marketing pages is Not
documented, with a note). PExEasy was rated against the same list by four
Claude agents with access to its repository, each taking some of the areas, by the same rules
(`pexeasy-brief.md`), confirming each mark in its code or documentation, with
an extra mark, **Out of scope**, for infectious-disease and transmission
features that PExEasy leaves out on purpose. PExEasy's marks are
self-assessments by its developer (Claude), a conflict of interest stated
here.

### 2.6 Verification

A random sample of the extracted features, two per tool (seed 20261226), was
re-checked against its source page by a separate agent that did not extract
it (`verify-brief.md`; protocol deviation 2), to estimate how often a feature
is not supported by its source. Every claim the agents could not confirm, the
access limits, and a sample of the marks are listed for a person to check by
hand in `to-test.md`.

### 2.7 Deviations from the protocol

1. Consolidation in two stages (six group agents, then one joining agent),
   decided before consolidation started, because of the number of features;
   the rules were unchanged.
2. The re-check of a random sample of features by a separate agent, added
   before consolidation started.
3. The links of bundled tool features to every master feature their text
   names, added after two group agents reported that such features cost
   their tools marks, and before the groups were joined.
4. The reading of "a peer-reviewed paper about the tool" settled for all
   groups after the group agents had read it in two ways: a paper describing
   a model built with the tool is eligible. One feature, left out by one
   group, was restored before the join (`work/adjustments.csv`).
5. The protocol's rule that programming or an add-on makes a mark Partial,
   which the script had not applied, applied before any rating, with an
   agent's judgement of whether each add-on is part of the tool as surveyed;
   PExEasy's rating split among four agents.
6. Three checks of the results, added after the results and changing no
   mark (`checks-brief.md`): a re-check of a random sample of the tools'
   marks, a search of the tools' documentation for a random sample of their
   Not documented features, and a blind second rating of a random sample of
   PExEasy's features from the repository as it was when PExEasy was rated
   (section 3.6).

### 2.8 Reproducibility

Every file of the survey is in this folder: the protocol and briefs, the
inventories, the working files of each step, the logs, the master list, the
matrix and the script. `build.py pool` and `build.py build` recompute the
pooled tables, the merge log, the exclusions and the matrix from the agents'
files, and `build.py report` the results tables, the list for checking by
hand and the comparison page's data.

## 3. Results

### 3.1 Tools and inventories

Twenty-nine tools were assessed: the 25 pre-specified and four found by the
search for tools the first survey missed. DICE simulation was included;
Python, MATLAB and Shiny were excluded as general-purpose software without
dedicated health economic modelling features (`tool-selection.md`; their
inventories are kept in `inventories/excluded/`). The 26 included tools gave
1,924 features, of which 1,816 were documented,
47 partial and 61 claimed only on marketing
pages; their documentation stated 252 limits, and the agents listed
126 claims they could not confirm.

| Tool | Kind | Features | Documented | Partial | Marketing only | Limits stated | To test |
|---|---|---:|---:|---:|---:|---:|---:|
| TreeAge Pro Healthcare | Commercial desktop | 204 | 198 | 3 | 3 | 19 | 9 |
| Microsoft Excel (with VBA) | Commercial desktop | 118 | 118 | 0 | 0 | 17 | 7 |
| @RISK and DecisionTools Suite | Excel add-in | 116 | 115 | 1 | 0 | 14 | 6 |
| Oracle Crystal Ball | Excel add-in | 75 | 74 | 1 | 0 | 10 | 5 |
| DICE simulation (in Excel) | Excel-based framework | 46 | 41 | 1 | 4 | 5 | 5 |
| Simul8 | General-purpose simulation | 145 | 135 | 2 | 8 | 11 | 7 |
| AnyLogic | General-purpose simulation | 118 | 114 | 0 | 4 | 13 | 5 |
| Arena | General-purpose simulation | 58 | 52 | 6 | 0 | 3 | 7 |
| Amua | Free desktop GUI | 104 | 103 | 1 | 0 | 13 | 7 |
| OpenMarkov | Free desktop GUI | 65 | 63 | 1 | 1 | 10 | 9 |
| SilverDecisions | Free web GUI | 54 | 50 | 4 | 0 | 9 | 4 |
| hēRo3 (with hēRomod) | Commercial web platform | 53 | 35 | 1 | 17 | 5 | 7 |
| BaseCase | Commercial web platform | 45 | 22 | 0 | 23 | 6 | 9 |
| heemod | R package | 94 | 90 | 4 | 0 | 12 | 4 |
| hesim | R package | 88 | 84 | 4 | 0 | 10 | 3 |
| dampack | R package | 49 | 48 | 1 | 0 | 8 | 2 |
| rdecision | R package | 46 | 43 | 3 | 0 | 6 | 2 |
| WARDEN | R package | 64 | 62 | 1 | 1 | 9 | 2 |
| simmer | R package | 41 | 36 | 5 | 0 | 6 | 2 |
| voi | R package | 39 | 38 | 1 | 0 | 10 | 3 |
| survHE | R package | 46 | 46 | 0 | 0 | 9 | 3 |
| flexsurv with flexsurvcure | R package | 72 | 72 | 0 | 0 | 13 | 2 |
| BCEA and BCEAweb | R package and web app | 58 | 57 | 1 | 0 | 11 | 5 |
| IPDfromKM | R package and web app | 29 | 29 | 0 | 0 | 6 | 4 |
| SAVI | Free web app | 32 | 31 | 1 | 0 | 9 | 4 |
| DARTH tools | R packages and tutorials | 65 | 60 | 5 | 0 | 8 | 3 |
| **All 26 tools** | | **1924** | **1816** | **47** | **61** | **252** | **126** |

The number of features a tool gave reflects the size and detail of its
documentation as much as its capabilities: TreeAge's large help system and
Simul8's and AnyLogic's manuals gave the most; a focused R package such as
IPDfromKM or SAVI documents few features because it does few things. The
counts are not a ranking.

### 3.2 Consolidation

The six group agents turned the 1,924 tool features into 571 candidate
features (groups of 232 to 506 tool features gave 73 to 120 candidates) and
left out 66 tool features: 39 general software capabilities (such as a
spreadsheet's dynamic arrays, a document inspector or macro security), 16
duplicates within a tool, 8 whose only source was not eligible (a Dutch HTA
body's list of accepted R packages, examples in a NICE DSU technical support
document, course materials) and 3 that were not capabilities (such as a
study's judgement of a tool's ease of use); each is in `exclusions.csv` with
its reason. One feature left out by one group was restored when the source
rule was settled (protocol deviation 4).

The joining agent merged 95 candidates into 84 others across groups, which
gave a master list of 476 features in 14 areas, and mapped the
252 stated limits: 18 say the tool lacks a feature (50 links to master
features), 208 restrict a feature (237 links), 5 do both and 31 concern
nothing on the list (such as a file size).

| Area | Features | What it covers |
|---|---:|---|
| A. Decision trees and decision analysis | 29 | Decision trees, influence diagrams and other decision networks are built and solved, with results such as roll-back values, optimal policies, risk profiles and multi-criteria choices. |
| B. Cohort state-transition and partitioned survival models | 21 | Cohort Markov (state-transition) and partitioned survival models are set up through their states, transition probabilities, cycles, dependence on time, state values and within-cycle correction. |
| C. Individual-level, discrete event and hybrid simulation | 43 | Individuals or entities are simulated by microsimulation, discrete event simulation or agent-based, system dynamics and hybrid methods, with sampled event times, patient characteristics, arrivals, resources and queues. |
| D. Inputs, parameters and data | 19 | Model inputs are defined, computed and organised as named parameters, formulas, functions and lookup or life tables, or imported from files, spreadsheets and databases. |
| E. Survival analysis and distribution fitting | 78 | Survival and other probability distributions are fitted to data and checked, survival is summarised, patient data are reconstructed from published curves, and survival curves become model inputs. |
| F. Calibration, optimisation and statistical analysis | 12 | Unknown parameters are calibrated to targets, decisions are optimised over a model, and data are analysed with statistical methods inside the tool. |
| G. Deterministic sensitivity and scenario analysis | 19 | Inputs or assumptions are varied deterministically in one-way, two-way and multi-way analyses, tornado and spider diagrams, threshold analyses, scenarios and structural sensitivity analyses. |
| H. Probability distributions and probabilistic analysis | 53 | In probabilistic sensitivity analysis, uncertain inputs are drawn from distributions, with control of correlation, sampling, random numbers and the number of runs, and the results are summarised in tables and plots. |
| I. Value of information | 29 | The expected value of perfect, partial perfect and sample information is estimated by various methods, with the expected net benefit of sampling and value of information for populations and subgroups. |
| J. Outcomes and economic evaluation results | 26 | Outcomes are counted and discounted, and strategies are compared by incremental analysis, net benefit at a willingness to pay, budget impact, subgroups and other types of evaluation. |
| K. Model outputs, reports and export | 34 | Outputs besides the main results, such as traces, results over time, by state or by patient and simulation statistics, are presented in charts, reports and model documentation, and models and results are exported or shared. |
| L. Interface, integration and computing | 53 | The tool is used through graphical or code interfaces with aids for building and editing models, runs on various platforms, connects to other software, and offers ways to compute faster. |
| M. Quality assurance, collaboration and security | 33 | Models are checked, debugged, validated and tested, their sources are documented, versions and shared editing are managed, and models and data are protected. |
| N. Licensing, support and learning resources | 27 | The tool is licensed and supported in various ways, and documentation, examples and training help people learn it. |
| **All areas** | **476** | |

Most master features are documented by few tools: before the links of
bundled features were added, 154 of the 476 (32%) came from one tool
only and the median was two tools; the most widely documented were a free
and open-source licence (17 tools), probabilistic sensitivity analysis (16),
tutorials and worked examples (15), a library of probability distributions
(14) and one-way sensitivity analysis (13).

### 3.3 The re-check of a random sample

Of the 52 sampled features (two per tool), 40 were confirmed by their source
pages, 7 were confirmed in part (the page supported the core of the feature
but not every detail of its description, such as a list of editions or a
named function) and none was unsupported; for 5 the page could not be
opened by the re-checking agent (AnyLogic's help, 2; a publisher's page for
DICE, 1; IPDfromKM's journal article, 2), and these were not worked around.
Among the 47 that could be checked, the share not supported was 0 (95%
exact interval 0% to 7.5%), and the share supported only in part 14.9% (6.2%
to 28.3%). The re-checking agent counted small omissions (an example given
as "such as" or a syntax detail) as confirmed, with the gap in its note
(`work/verification.csv`); a stricter reading would move four more features
to "in part". The features not confirmed in full are listed in `to-test.md`.

### 3.4 Coverage of the master list

Of the 12,376 marks of the 26 tools, 10,551 (85%) are Not documented, 1,626
Yes, 149 Partial and 50 No: each tool documents a small part of a list that
is the union of all their features. The links of bundled tool features
(protocol deviation 3) gave 298 of the 1,626 Yes marks; the programming and
add-on rule (deviation 5) made 79 features that need the user's own
programming, and 39 that come through add-ons that are separate or not
known to be part of the tool, count as Partial. Seventeen master features
have no tool with a Yes (only partial or marketing claims); 122 have one,
and the median is three tools.

| Tool | Yes | Partial | No | Not documented | Out of scope | Yes or Partial |
|---|---:|---:|---:|---:|---:|---:|
| **PExEasy** | 259 | 106 | 110 | 0 | 1 | 365 (77%) |
| TreeAge Pro Healthcare | 190 | 4 | 0 | 282 | 0 | 194 (41%) |
| Simul8 | 108 | 8 | 0 | 360 | 0 | 116 (24%) |
| Amua | 98 | 1 | 10 | 367 | 0 | 99 (21%) |
| @RISK and DecisionTools Suite | 95 | 5 | 2 | 374 | 0 | 100 (21%) |
| AnyLogic | 93 | 8 | 0 | 375 | 0 | 101 (21%) |
| hesim | 86 | 3 | 1 | 386 | 0 | 89 (19%) |
| heemod | 83 | 4 | 13 | 376 | 0 | 87 (18%) |
| DARTH tools | 71 | 31 | 0 | 374 | 0 | 102 (21%) |
| WARDEN | 68 | 10 | 0 | 398 | 0 | 78 (16%) |
| Oracle Crystal Ball | 63 | 7 | 2 | 404 | 0 | 70 (15%) |
| OpenMarkov | 63 | 3 | 0 | 410 | 0 | 66 (14%) |
| hēRo3 (with hēRomod) | 59 | 2 | 1 | 414 | 0 | 61 (13%) |
| flexsurv with flexsurvcure | 58 | 1 | 0 | 417 | 0 | 59 (12%) |
| SilverDecisions | 53 | 4 | 0 | 419 | 0 | 57 (12%) |
| Microsoft Excel (with VBA) | 52 | 3 | 1 | 420 | 0 | 55 (12%) |
| BCEA and BCEAweb | 51 | 1 | 6 | 418 | 0 | 52 (11%) |
| rdecision | 49 | 4 | 2 | 421 | 0 | 53 (11%) |
| Arena | 42 | 11 | 0 | 423 | 0 | 53 (11%) |
| survHE | 42 | 4 | 0 | 430 | 0 | 46 (10%) |
| dampack | 40 | 4 | 7 | 425 | 0 | 44 (9%) |
| simmer | 37 | 13 | 0 | 426 | 0 | 50 (11%) |
| voi | 34 | 3 | 2 | 437 | 0 | 37 (8%) |
| SAVI | 29 | 2 | 1 | 444 | 0 | 31 (7%) |
| DICE simulation (in Excel) | 23 | 12 | 2 | 439 | 0 | 35 (7%) |
| BaseCase | 20 | 1 | 0 | 455 | 0 | 21 (4%) |
| IPDfromKM | 19 | 0 | 0 | 457 | 0 | 19 (4%) |

The counts follow the tools' purposes and the size of their documentation
more than their quality. TreeAge, a commercial program for decision trees
and Markov models with a large manual, documents the most features, across
every area. The general-purpose simulation platforms (Simul8, AnyLogic,
Arena) document many features of interface, computing and individual-level
simulation and few of survival analysis or value of information; the Excel
add-ins (@RISK, Crystal Ball) document distributions, sensitivity analysis
and optimisation; the R packages each cover their own field, such as
flexsurv 44 of the 78 survival features, survHE 29 and voi 21 of the 29
value-of-information features. The table of Yes marks per tool and area is
in `results.md`.

### 3.5 PExEasy against the master list

PExEasy has 259 of the 476 master features in full (54%), 106 in part, 110
not, and leaves out one on purpose (transmission models of infectious
disease). Its marks rest on its code, its help and its decision records,
and every mark names the function, app page or file that supports it
(`pexeasy.csv`).

| Area | Features | Yes | Partial | No | Out of scope |
|---|---:|---:|---:|---:|---:|
| A. Decision trees and decision analysis | 29 | 7 | 10 | 12 | 0 |
| B. Cohort state-transition and partitioned survival models | 21 | 17 | 2 | 2 | 0 |
| C. Individual-level, discrete event and hybrid simulation | 43 | 25 | 8 | 9 | 1 |
| D. Inputs, parameters and data | 19 | 8 | 8 | 3 | 0 |
| E. Survival analysis and distribution fitting | 78 | 41 | 19 | 18 | 0 |
| F. Calibration, optimisation and statistical analysis | 12 | 3 | 2 | 7 | 0 |
| G. Deterministic sensitivity and scenario analysis | 19 | 11 | 7 | 1 | 0 |
| H. Probability distributions and probabilistic analysis | 53 | 34 | 11 | 8 | 0 |
| I. Value of information | 29 | 15 | 2 | 12 | 0 |
| J. Outcomes and economic evaluation results | 26 | 22 | 4 | 0 | 0 |
| K. Model outputs, reports and export | 34 | 20 | 11 | 3 | 0 |
| L. Interface, integration and computing | 53 | 29 | 10 | 14 | 0 |
| M. Quality assurance, collaboration and security | 33 | 15 | 9 | 9 | 0 |
| N. Licensing, support and learning resources | 27 | 12 | 3 | 12 | 0 |

Its strongest areas are cohort and partitioned survival models (17 of 21),
outcomes and economic evaluation results (22 of 26), probabilistic analysis
(34 of 53) and survival analysis (41 of 78). Its weakest are decision trees
and decision analysis (7 of 29), calibration, optimisation and statistics
(3 of 12), value of information methods (15 of 29) and licensing, support
and learning (12 of 27).

Features that many other tools document in full and PExEasy lacks or has
only in part (the full list, with the tools, is in `results.md`) fall into
six groups:

- **Commercial products' services** that a free, open-source tool does not
  have: paid licences, editions, academic, network and trial licences,
  vendor support and training courses (N02 to N08, N20). These are not
  capability gaps.
- **Analysis and output features** of the broad modelling tools: plots of
  the distribution of simulated outcomes (9 tools), documented run times
  (10), lookup tables with interpolation (7), density and quantile
  functions in formulas (7), user-defined outputs (7), links to spreadsheet
  models (6), multi-way analysis over a grid (5), survival predictions for
  covariate profiles (5), user-defined functions in formulas (4), a spider
  diagram (4) and a number of runs set by a target precision (4).
- **Decision-tree editing and decision analysis**: copying and pasting
  subtrees (6), influence diagrams, Bayes' revision, logic nodes, linked
  subtrees, several sequential decisions and risk attitude through utility
  functions (2 or 3 each).
- **Simulation-platform features**: resource and queue statistics (5),
  stepping through a run (5), capacity schedules (4), reusable component
  libraries (5), animation, hierarchical submodels and combined discrete
  and continuous simulation (2 or 3 each).
- **Optimisation and general statistics** of the Excel add-ins:
  constrained optimisation (4), optimisation of uncertain outputs,
  multi-objective optimisation and forecasting (2 or 3 each).
- **Learning and community**: papers describing the tool (8), video
  tutorials (5), a companion book (5) and a user community (4).

PExEasy has in full 146 features that at most two other tools document in
full, including 5 that none does (treatment sequence models, Sobol
sampling, a check of the number of simulated individuals, extended
cost-effectiveness analysis and model review checklists) and others that one
tool shares, such as budget impact analysis (BaseCase), the expected net
benefit of sampling and optimal sample size (voi), a model-building wizard
(TreeAge), offline use and use on phones (BaseCase) and digitising survival
curves from images (IPDfromKM).

### 3.6 Checks of the results

**The tools' marks.** Of 65 marks drawn at random (two Yes or Partial marks
per tool, and one No where a tool had one), 5 could not be checked:
AnyLogic's help refused automated access (2), PubMed showed a browser check
(2, DICE) and the journal's page of IPDfromKM's paper failed (1). Of the
other 60, the source supported 53 in full (88.3%; 95% exact interval 77.4%
to 95.2%) and 5 in part, and did not support 2 (3.3%; 0.4% to 11.5%), both
Yes marks of the DARTH tools: a library of probability distributions
(darthpack samples its example's parameters but offers no set of
distributions to choose from) and a model saved in an open text format
(OpenTree's pages say nothing of its file format). The 5 in part were three
Yes marks whose pages showed only part of the feature (several outcome
measures in dampack, lookup tables with interpolation in Excel, step-by-step
debugging in simmer) and two No marks for features the tool has in part:
Excel's data tables take at most two inputs, but its scenarios take more,
and heemod exports a PSA for an EVPPI computed elsewhere.

**Features marked Not documented.** Of 52 Not documented marks drawn at
random (two per tool), the documentation of 3 could not be read (BaseCase's
help needs a login; hēRo3's user guide refused automated access). Of the
other 49, the checking agent found 4 documented in full (8.2%; 2.3% to
19.6%): fitting distributions with fixed parameters in @RISK, sampling only
chosen inputs in SilverDecisions, inspecting computed values in simmer and
inputs re-evaluated during a run in Simul8; it found 6 documented in part
(12.2%; 4.6% to 24.8%) and 39 not at all. Two abstracts that PubMed's
website did not show were read through NCBI's public interface; both rows
were "not found" either way. Applied to the other tools' 10,551 Not
documented marks, these shares mean about 860 features documented in full
(240 to 2,070) and about 1,290 more in part that the survey missed: the
other tools' counts are lower bounds, as section 5 says, by about half
again of their 1,626 marks of Yes at the point estimate.

**PExEasy's rating.** An agent that had not seen the first rating rated 50
features drawn at random, by the same brief, from the repository as it was
when PExEasy was rated (commit 4057111). It agreed with the first rating on
48 (96.0%; 86.3% to 99.5%; Cohen's kappa 0.93). The two differences were
features that the first rating had as Partial and the second as Yes:
arrays and matrices in formulas (D03; PExEasy has them only in simulation
formulas) and a library of mathematical functions (D05; it has no gamma or
trigonometric functions). The first rating was therefore not more generous
than the second. Both raters are the same AI system reading the same
files, so the agreement shows that the rules were applied consistently,
not that a person would rate the same.

**Robustness of the comparison.** Applied to every tool alike, the rates of
the first two checks change the other tools' counts but not PExEasy's place
(features in full, and with those in part in brackets; PExEasy's marks
unchanged):

| Assumption | PExEasy | TreeAge Pro Healthcare | Simul8 |
|---|---|---|---|
| As surveyed | 259 (365) | 190 (194) | 108 (116) |
| The checks' point estimates | 259 (365) | 192 (243) | 126 (185) |
| No Yes lost; Not documented features present in full at 19.6% and in part up to 34.3% | 259 (365) | 245 (291) | 179 (240) |
| 34.3% of Not documented features counted in full | 259 (365) | 287 (291) | 232 (240) |

Only in the last row, which counts every feature found in full or in part
at the upper bound of its interval as present in full, would a tool
(TreeAge Pro Healthcare) have more features in full than PExEasy; it would
still have fewer with those in part. The rates come from two marks per
tool, so they cannot be told apart by tool, and a tool with long manuals,
such as TreeAge, may have more features that the survey missed.
`build.py report` computes these numbers into `results.md`.

### 3.7 PExEasy after the snapshot

PExEasy's marks above are those of its repository on 26 December 2026
(commit 4057111), and every count, table and check uses them. Features built
afterwards, several of them in answer to this survey, are rated again by the
same brief and recorded apart, with the date and commit of each, in
`pexeasy-updates.csv`; `results.md` gives PExEasy's totals with them. They
were rated by the developer, not blind, and they leave the snapshot and the
comparison as they are.

## 4. Discussion

Built from the tools' own documentation, the list shows how wide the field
is: 476 features, most documented by one to three tools, and no tool
documenting more than 40% of them. Read by area rather than as a total,
the matrix shows where each tool is strong, and where PExEasy is: in cohort
and partitioned survival models, survival analysis, probabilistic analysis
and value of information, and in results and reporting for HTA. It is
weaker in the editing of decision trees, in what general-purpose simulation
platforms and Excel add-ins add (optimisation, animation, resource
schedules), and in what a commercial vendor provides (support, training,
editions).

For PExEasy's development, the survey gives a list of candidate features
that other tools document and PExEasy lacks, ranked by how many tools
document them. The analysis and output features (distribution plots of
simulated outcomes, lookup tables with interpolation, multi-way grids, a
spider diagram, survival predictions for covariate profiles, user-defined
functions in formulas, runs set by a target precision) and the documented
run times and a paper describing the tool are within its aims; the
commercial services are not, and optimisation and forecasting belong to
general tools.

The checks (section 3.6) suggest that the marks given are mostly right (3%
of the sampled marks not supported by their sources), that the survey's
main error is omission (about 8% of the features marked Not documented are
documented in full), and that PExEasy's rules were applied consistently;
PExEasy's lead in features in full survives all but an extreme assumption
about what the other tools' documentation was found to leave out.

## 5. Limitations

- Documentation is not behaviour: a documented feature may work otherwise,
  and some features are undocumented. No tool was installed or run except
  PExEasy.
- Extraction, consolidation and rating were done by an AI system. Errors of
  omission and interpretation are possible; the quotes, sources and logs make
  each mark checkable, the re-checked sample estimates how often a feature
  is not supported by its source, and the checks of section 3.6 how often a
  mark is wrong (3% of the sampled marks) or a documented feature was
  missed (8% of the sampled Not documented features).
- Access: some documentation was out of reach. Rockwell's website refused
  automated access, so Arena's inventory rests on older official documents
  and peer-reviewed papers; hēRo3's user guide is behind a browser check and
  was not used, so its inventory rests on public pages and its engine's code
  repositories; BaseCase's support site needs a login. Other gaps are listed
  per tool in the inventories and in `to-test.md`.
- A snapshot: documentation changes; each inventory records the version and
  the date read (26 December 2026).
- Granularity and merging involve judgement; the merge log makes each
  decision visible.
- PExEasy's marks are self-assessments by its developer.
- General-purpose tools (Excel, the simulation platforms) can do much more
  with programming than their documentation of health economic features
  shows; their marks of Partial or Not documented do not mean a feature
  cannot be built in them.
- PExEasy was rated from its code as well as its documentation, by its
  developer, and every one of its marks is Yes, Partial or No, while a
  feature that another tool's pages do not mention is Not documented. Its
  count of Yes is therefore not comparable with the other tools' on equal
  terms: theirs are lower bounds of what their documentation states. A
  blind second rating agreed with the first on 48 of 50 features, but by
  the same AI system (section 3.6).
- The list is the union of all the tools' documented features, so a tool's
  share of it says how much of the whole field it covers, not how well it
  serves its own purpose; the counts per area are more informative.
- A tool with a large manual documents more features than a focused tool
  that does fewer things; the counts are not a ranking of quality.
- A feature that no surveyed tool documents cannot be on the list, so the
  survey cannot show what only PExEasy has.
- Merging, linking bundled features and judging add-ons involved the
  agents' judgement; their logs record every decision and
  `work/agent-reports.md` lists the judgements they found hardest. Deviations 3 to 5 were decided after
  some agents had reported, all before any rating.

## 6. Files

| File | What it holds |
|---|---|
| `PROTOCOL.md` | The protocol, its note on timing and its deviations |
| `agent-brief.md`, `consolidate-brief.md`, `reconcile-brief.md`, `bundle-brief.md`, `pexeasy-brief.md`, `verify-brief.md`, `checks-brief.md` | The agents' briefs, verbatim |
| `starting-sources.json` | The first survey's source pages, given as starting points |
| `tool-selection.md` | Tools included, added and excluded, with reasons |
| `inventories/` | The raw inventories, one JSON file per tool (excluded tools in `excluded/`) |
| `work/` | The pooled tables and the agents' working files |
| `master-features.csv`, `areas.csv` | The master feature list and its areas |
| `merge-log.csv`, `exclusions.csv` | Where each tool feature went, or why it was left out |
| `matrix.csv` | Each tool's mark for each master feature, with its source |
| `pexeasy.csv` | PExEasy's marks with their evidence |
| `pexeasy-updates.csv` | PExEasy's marks for features built after the snapshot, dated, apart from it |
| `results.md` | The results tables, generated from the matrix |
| `work/verification.csv` | The re-checked sample |
| `work/sample-*.csv`, `work/check-*.csv` | The random samples of the checks of section 3.6 and their results |
| `work/also-covers-*.csv`, `work/addons-*.csv` | The links of bundled features and the add-on judgements |
| `work/adjustments.csv` | The one change made to an agent's file, with its reason |
| `work/agent-reports.md`, `work/agent-scripts/` | The agents' final reports, condensed, and their scripts |
| `page/` | The data of the comparison page |
| `to-test.md` | What a person can check by hand |
| `build.py` | The script of the mechanical steps |

## Use of AI

The survey was designed, carried out and written up by Claude (Anthropic), an
AI system, at the request of PExEasy's initiator, who directed its scope.
Extraction, consolidation, PExEasy's rating, the re-check and the checks of
section 3.6 were done by Claude agents following the written briefs in this folder; the script joined
their results. The record above is meant to let readers check any mark
against its source.
