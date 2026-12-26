# Features of health economic modeling tools: a bottom-up documentary survey, and where PExEasy stands

Draft of 26 December 2026. Results are added when the consolidation and
rating are complete; the methods below are final.

## Summary

To be written with the results.

## 1. Background and aim

Software for health economic and decision-analytic modeling ranges from
commercial desktop programs and spreadsheet add-ins to general simulation
platforms, free graphical tools, web platforms and R packages. Comparisons of
such tools usually start from a list of features chosen by the authors, which
favors the features of the tool they know best. A first survey of 25 tools
for PExEasy (25 December 2026) did so, starting from PExEasy's own feature
list, so that a feature that another tool has and PExEasy lacks could not
appear.

This survey reverses the order. Its aim is to describe which features health
economic modeling tools document, building the list of features from the
tools' own documentation, and to place PExEasy among them, with every
judgment traceable to a source.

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
economic modeling features. The decisions, with their reasons, are in
`tool-selection.md`: DICE simulation was added; Python, MATLAB and Shiny were
assessed and excluded; Excel was kept as pre-specified, as the reference
platform for HTA models.

### 2.3 Feature extraction

Six Claude research agents (an AI system, Anthropic), working in parallel,
each inventoried a group of tools from the same written brief
(`agent-brief.md`, kept verbatim). The sources were each tool's official
documentation (manuals, help centers, reference indexes and function help,
vignettes, release notes, official feature pages) and peer-reviewed papers
about the tool, read on 26 December 2026; pages had to be opened (a search
snippet is not a source). The agents started from the source pages of the
first survey (`starting-sources.json`), which list pages, not features.

For each feature the agents recorded its name (at most 8 words), a
one-sentence description, an area, how it is provided (built-in interface,
built-in function or code, add-on or companion, user must program), its
status (documented, partial, or marketing only) and the source page with a
quote or paraphrase of at most 30 words. For each tool they recorded its
version, maintainer, kind, license and price, platforms, the limits its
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
different words were merged; capabilities a modeler would look for
separately were kept apart; a capability documented by one tool only was
kept if relevant to modeling; general software capabilities and duplicates
within a tool were left out with a reason; features whose only source was
neither the tool's documentation nor a peer-reviewed paper about it were left
out. In the second, one agent joined the six groups, merged duplicates across
them, settled the areas and gave each master feature an id
(`reconcile-brief.md`), and mapped each limit stated by a tool's
documentation to the master features it concerns, as absent or restricted.
A tool feature that bundles several capabilities was mapped to its main one;
after the join, agents listed the other master features that its own text
names (`bundle-brief.md`, protocol deviation 3), and each such link counts
toward its tool's marks like a mapping. Every decision is in the logs:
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
   agent's judgment of whether each add-on is part of the tool as surveyed;
   PExEasy's rating split among four agents.

### 2.8 Reproducibility

Every file of the survey is in this folder: the protocol and briefs, the
inventories, the working files of each step, the logs, the master list, the
matrix and the script. `build.py pool` and `build.py build` recompute the
pooled tables, the merge log, the exclusions and the matrix from the agents'
files.

## 3. Results

### 3.1 Tools and inventories

Twenty-nine tools were assessed: the 25 pre-specified and four found by the
search for tools the first survey missed. DICE simulation was included;
Python, MATLAB and Shiny were excluded as general-purpose software without
dedicated health economic modeling features (`tool-selection.md`; their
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
study's judgment of a tool's ease of use); each is in `exclusions.csv` with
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
| D. Inputs, parameters and data | 19 | Model inputs are defined, computed and organized as named parameters, formulas, functions and lookup or life tables, or imported from files, spreadsheets and databases. |
| E. Survival analysis and distribution fitting | 78 | Survival and other probability distributions are fitted to data and checked, survival is summarized, patient data are reconstructed from published curves, and survival curves become model inputs. |
| F. Calibration, optimization and statistical analysis | 12 | Unknown parameters are calibrated to targets, decisions are optimized over a model, and data are analyzed with statistical methods inside the tool. |
| G. Deterministic sensitivity and scenario analysis | 19 | Inputs or assumptions are varied deterministically in one-way, two-way and multi-way analyses, tornado and spider diagrams, threshold analyses, scenarios and structural sensitivity analyses. |
| H. Probability distributions and probabilistic analysis | 53 | In probabilistic sensitivity analysis, uncertain inputs are drawn from distributions, with control of correlation, sampling, random numbers and the number of runs, and the results are summarized in tables and plots. |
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
and open-source license (17 tools), probabilistic sensitivity analysis (16),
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

To be added.

### 3.5 PExEasy against the master list

To be added.

## 4. Limitations

- Documentation is not behavior: a documented feature may work otherwise,
  and some features are undocumented. No tool was installed or run except
  PExEasy.
- Extraction, consolidation and rating were done by an AI system. Errors of
  omission and interpretation are possible; the quotes, sources and logs make
  each mark checkable, and the re-checked sample estimates how often a
  feature is not supported by its source.
- Access: some documentation was out of reach. Rockwell's website refused
  automated access, so Arena's inventory rests on older official documents
  and peer-reviewed papers; hēRo3's user guide is behind a browser check and
  was not used, so its inventory rests on public pages and its engine's code
  repositories; BaseCase's support site needs a login. Other gaps are listed
  per tool in the inventories and in `to-test.md`.
- A snapshot: documentation changes; each inventory records the version and
  the date read (26 December 2026).
- Granularity and merging involve judgment; the merge log makes each
  decision visible.
- PExEasy's marks are self-assessments by its developer.
- General-purpose tools (Excel, the simulation platforms) can do much more
  with programming than their documentation of health economic features
  shows; their marks of Partial or Not documented do not mean a feature
  cannot be built in them.

## 5. Files

| File | What it holds |
|---|---|
| `PROTOCOL.md` | The protocol, its note on timing and its deviations |
| `agent-brief.md`, `consolidate-brief.md`, `reconcile-brief.md`, `bundle-brief.md`, `pexeasy-brief.md`, `verify-brief.md` | The agents' briefs, verbatim |
| `starting-sources.json` | The first survey's source pages, given as starting points |
| `tool-selection.md` | Tools included, added and excluded, with reasons |
| `inventories/` | The raw inventories, one JSON file per tool (excluded tools in `excluded/`) |
| `work/` | The pooled tables and the agents' working files |
| `master-features.csv`, `areas.csv` | The master feature list and its areas |
| `merge-log.csv`, `exclusions.csv` | Where each tool feature went, or why it was left out |
| `matrix.csv` | Each tool's mark for each master feature, with its source |
| `pexeasy.csv` | PExEasy's marks with their evidence |
| `work/verification.csv` | The re-checked sample |
| `to-test.md` | What a person can check by hand |
| `build.py` | The script of the mechanical steps |

## Use of AI

The survey was designed, carried out and written up by Claude (Anthropic), an
AI system, at the request of PExEasy's initiator, who directed its scope.
Extraction, consolidation, PExEasy's rating and the re-check were done by
Claude agents following the written briefs in this folder; the script joined
their results. The record above is meant to let readers check any mark
against its source.
