# The tools comparison: method, limits and fair use

> **Superseded (26 December 2026).** A second, bottom-up survey reads each
> tool's own documentation first and builds the feature list from the tools,
> then rates PExEasy against it, which removes this comparison's main bias
> (limitation 1 below). Its protocol, data and report are in
> `dev/surveys/tools-survey-2/`; use it in place of this one. This note is kept as
> the record of the first survey.

A guide for anyone who uses the feature comparison of 25 December 2026 later,
for example on the website, in a paper, in a talk or when talking to an HTA
body. The comparison itself is in `dev/surveys/tools-survey-1/tools-comparison.md` (per-tool
profiles, matrices, sources and caveats) and `dev/surveys/tools-survey-1/tools-comparison.csv` (one
row per tool and feature, with the source of each cell); a private page shows it
as a matrix (artifact d121d3b5-3a79-4db2-b03a-d5ad82d51a9b).

## What it is

- **Question:** which features do commonly used health economic modelling tools
  document, so that PExEasy can be placed among them without wrongly saying that
  another tool lacks a feature.
- **Tools:** 25: TreeAge Pro, Excel with VBA, @RISK with the DecisionTools Suite,
  Crystal Ball, Simul8, AnyLogic, Arena, Amua, OpenMarkov, SilverDecisions,
  hēRo3, BaseCase, and the R packages and apps heemod, hesim, dampack, BCEA, voi,
  survHE, flexsurv (with flexsurvcure), rdecision, WARDEN, simmer, SAVI, the DARTH
  tools and IPDfromKM. PExEasy is a 26th row, rated separately (below).
- **Features:** 88 in five areas: model structures (13), inputs and evidence
  (27), analyses (24), outputs and reporting (9), interface and practicalities
  (15).
- **When:** every page was read on 25 December 2026; versions are in the tool
  profiles; prices are list prices of that day.
- **Who:** a Claude research agent read the sources and marked the cells;
  Claude rated PExEasy's row from the package. No person checked the cells, and
  no tool was installed or run.

## How cells were marked

| Mark | Meaning |
|---|---|
| Yes | The tool's own documentation, manual, reference pages, official website or a peer-reviewed paper about the tool says it has the feature. The source is in the CSV. |
| Partial | Possible only with substantial manual work, an add-on or a companion package, or in a limited form; the note says which. For Excel, its add-ins and the general simulation tools, "the user can program it" is Partial. |
| No | The documentation says the tool does not have it, or the tool's design leaves it out (an EVPPI package builds no model). Most No marks describe a tool's scope, not a shortcoming. |
| Not verified | Not found in the pages read. This is not evidence that the feature is missing. 1,004 of the 2,200 cells of the 25 surveyed tools are Not verified. |
| Out of scope | PExEasy's row only: left out on purpose (infectious disease and transmission models). |

In R packages, Yes means a documented function: the user still writes code. Point
and click use is feature E01.

## Limits that matter when you use it

1. **The feature list favours PExEasy.** The 88 features were chosen with
   PExEasy's own features in mind, next to the usual lists of published
   comparisons. Several are things PExEasy built on purpose and other tools
   rarely document as built in: treatment sequences, utility norms by age,
   inflation and currency helpers, discount rates that change over time, NICE's
   severity modifier, distributional CEA, reporting checklists, submission-style
   tables and plain-language summaries. A list drawn from another tool would show
   PExEasy's gaps instead: agent-based and system dynamics models and
   optimisation (AnyLogic, Simul8, Arena), the depth of a mature graphical tree
   editor (TreeAge), the freedom of a spreadsheet (Excel), multi-state models
   fitted to patient data (hesim), the range of value-of-information methods
   (voi, BCEA), the range of survival models and Bayesian fits (flexsurv, survHE).
   So a count of features says how well a tool covers this list, not how good it
   is.
2. **PExEasy's row is a self-rating.** It was filled from PExEasy's functions
   and decisions by the same assistant that built them, not by the survey's
   method and not by an independent reviewer. Some of those functions have not
   yet been through the full test pass, and none has been tried by outside users.
3. **Not verified is not No.** Where a tool's documentation is closed or large,
   its row has many Not verified cells: Arena (its site refused automated
   access), hēRo3 (its guide needs a login), BaseCase (mostly marketing
   material), and parts of TreeAge (a very large help site). Their counts of Yes
   are lower bounds. TreeAge's 2026 releases added survival fitting, calibration,
   Latin hypercube sampling and correlated inputs, so older reviews understate it.
4. **Documentation, not testing.** No tool was installed and no feature was
   tried. A Yes says that a feature is documented, not that it works well, is
   easy to use or is validated.
5. **Presence, not depth or quality.** One mark covers very different things: a
   "PSA" can be built in with plots and value of information, or a Monte Carlo
   add-in whose output the user turns into a CEAC by hand. The notes say some of
   this; the counts do not.
6. **Not comparable across kinds of tool.** The rows mix full modelling tools,
   general simulation software, spreadsheets and R packages that do one job
   (survival fitting, value of information, reconstructing patient data). A low
   count for such a package is its design.
7. **Dimensions left out.** Speed and scale (large microsimulations), numerical
   accuracy, usability, learning time, support and training, the size of the user
   community, long-term maintenance, version control, audit trails, data security,
   and above all **acceptance by HTA bodies** (one feature, E15) are not measured.
   An agency that wants Excel, or a model that runs without a web platform
   (CDA-AMC), is not moved by a feature count.
8. **Some tools were left out.** Python projects, Stata (trial-based analyses),
   MATLAB, BUGS/JAGS/Stan (evidence synthesis), small R packages and tools with
   only marketing pages have no row; the reasons are in the report. Trial-based
   analysis and evidence synthesis are therefore poorly covered.
9. **A snapshot.** Tools change. Every mark is as of 25 December 2026 and should
   be checked again before any public use.
10. **Machine-gathered.** The agent read pages through automated access and
    search; misreadings are possible. Every Yes, Partial and No has a source, so
    a cell can be checked in a minute.

## Fair use

- Say what was counted and when: "Of the 88 features in our list (December
  2026), PExEasy documents 82 in full; among the 25 tools we surveyed, the most
  we could verify for another tool was 48 (TreeAge Pro), and many cells could not
  be verified." Name the list's origin (limit 1) and the self-rating (limit 2)
  wherever the numbers appear.
- Do not claim "the only tool", "the first" or "more complete than X" from the
  counts. Claim a specific feature only where the comparison has a source for
  each tool's mark, and re-check those sources first.
- Prefer "we could not find X in tool Y's documentation" to "tool Y lacks X".
- Before publishing anything about a named tool, read its current documentation
  again, and consider asking the vendor or authors to check their row.
- For a fair public version, have someone other than the builder rate PExEasy's
  row with the survey's rules, and add features chosen without PExEasy in mind
  (for example from ISPOR-SMDM good practice reports or an agency's checklist).

## How to update it

- **The survey:** the data are in `dev/surveys/tools-survey-1/tools/data_meta.py` (tools and
  features) and `dev/surveys/tools-survey-1/tools/data_status_1.py` and `data_status_2.py` (marks,
  sources and notes); `python3 -I dev/surveys/tools-survey-1/tools/gen.py` rewrites
  `dev/surveys/tools-survey-1/tools-comparison.md` and `.csv` (the report's text is in
  `dev/surveys/tools-survey-1/tools/report_text.py`). Add a tool or a feature in `data_meta.py`, give
  every cell a mark, and keep the marking rules above.
- **PExEasy's row:** `dev/surveys/tools-survey-1/tools/pexeasy_column.py` holds each feature's mark,
  where it is in PExEasy and a note; `python3 -I dev/surveys/tools-survey-1/tools/pexeasy_column.py`
  rewrites `dev/surveys/tools-survey-1/tools-comparison-pexeasy.csv`, `dev/surveys/tools-survey-1/tools/features.csv` and
  `dev/surveys/tools-survey-1/tools/tools.csv`.
- **The page:** its code is copied in `dev/surveys/tools-survey-1/tools/comparison-page.html`; the
  CSV files are uploaded to it and its datasets point at them.
- Write the date of the new reading here and in the report.
