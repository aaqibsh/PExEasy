# Protocol: a bottom-up survey of health economic modelling tools

Version 1, written on 26 December 2026 before any results were read, and kept
unchanged. Any later change is listed under "Deviations" at the end with its
date and reason.

## Background and aim

A first survey (25 December 2026, `dev/surveys/tools-survey-1/tools-comparison-method.md`) rated 25
tools on 88 features chosen from PExEasy's own list. That design favours
PExEasy: a feature that another tool has and PExEasy lacks could not appear.
This survey reverses the order. Each tool's own documentation is read first and
its features listed; the master list is the union of those features; PExEasy is
rated against that list last.

Aim: to describe which features health economic modelling tools document, and
where PExEasy stands among them, with every judgement traceable to a source.

## Design

A documentary analysis of software documentation, in four steps:

1. Tool selection.
2. Feature extraction: one inventory per tool, from its own documentation.
3. Consolidation: a master feature list built from all inventories.
4. Rating: each tool and PExEasy rated against the master list.

## Step 1: tool selection

- The 25 tools of the first survey: TreeAge Pro Healthcare, Microsoft Excel
  with VBA, @RISK and the DecisionTools Suite, Oracle Crystal Ball, Simul8,
  AnyLogic, Arena, Amua, OpenMarkov, SilverDecisions, hēRo3, BaseCase, and
  the R packages and apps heemod, hesim, dampack, BCEA and BCEAweb, voi,
  survHE, flexsurv with flexsurvcure, rdecision, WARDEN, simmer, SAVI, the
  DARTH tools and IPDfromKM.
- Up to 4 more, found by a search of published evidence on the software that
  health economic modellers and HTA submissions use, ranked by use.
- Excluded by design: evidence synthesis and network meta-analysis tools (a
  separate project), infectious-disease transmission tools (outside PExEasy's
  scope) and general statistics packages without dedicated health economic
  modelling features.

## Step 2: feature extraction

- Who: Claude research agents (an AI system), six in parallel, each given the
  same written brief (`agent-brief.md`, verbatim) and a set of tools.
- Sources: each tool's official documentation (manuals, help centres,
  reference indexes, vignettes, release notes, official feature pages) and
  peer-reviewed papers about it, read on 26 December 2026. Starting points
  were the source pages of the first survey (`starting-sources.json`), which
  hold pages, not features.
- What is recorded per feature: name, one-sentence description, area, how it
  is provided (graphical interface, function or code, add-on, user must
  program), status (documented, partial, marketing only), source URL and a
  short quote or paraphrase.
- Also per tool: version, maintainer, kind, licence and price, platforms,
  documented limits, and claims that could not be confirmed ("to test"), each
  with a concrete check a person could run.
- Rules: memory is not a source; silence is not absence; no rating or
  comparison at this step.
- Output: one JSON file per tool (`inventories/`).

## Step 3: consolidation into a master list

- Pool every feature of every inventory.
- Merge features that describe the same capability in different words into
  one master feature, keeping the link to every tool feature it came from.
- Granularity: one master feature is one capability a modeller would look
  for (a manual section or a function's purpose). A capability documented by
  one tool only is kept if it is relevant to health economic modelling.
- Group master features into areas; areas are named from the features, not
  fixed in advance.
- Leave out general software capabilities that say nothing about modelling
  (for example a spreadsheet's text formatting), and record each such
  exclusion.
- Who: a Claude agent applying these rules, with a log of each merge and
  exclusion; checked by Claude.

## Step 4: rating

- For each tool and master feature: Yes (documented in the tool's inventory
  with a source), Partial (limited, or needs substantial manual work,
  programming or an add-on), No (the tool's documentation says it does not do
  it), Not documented (not found in the pages read, which is not evidence of
  absence), Out of scope (PExEasy only: left out on purpose).
- A tool's marks come from its own inventory: the master feature's links to
  its tool features.
- PExEasy is rated by the same rules from its own documentation and code
  (function, file, decision record), by a Claude agent with access to the
  repository, checked by Claude. Conflict of interest: PExEasy's ratings are
  made by its developer (Claude) and are self-assessments.
- Verification by a person: every "to test" item, and a random sample of the
  other marks, is listed for the user to check by hand (`to-test.md`).

## Outputs

- `inventories/*.json`: the raw extraction, one file per tool.
- `master-features.csv`: the master list (id, area, feature, description) and
  `merge-log.csv`: which tool features each master feature came from.
- `matrix.csv`: one row per tool and master feature, with mark, source and
  note; `pexeasy.csv`: PExEasy's marks with their evidence.
- `to-test.md`: claims and marks for a person to check, with how.
- `REPORT.md`: methods, results and limitations, written to be submitted.

## Limitations stated in advance

- Documentation is not behaviour: a documented feature may work differently,
  and some features may be undocumented. No tool was installed or run, except
  PExEasy.
- Extraction and consolidation were done by an AI system; errors of omission
  and of interpretation are possible. The quotes and URLs make each mark
  checkable.
- Access: some manuals are behind logins or licences; their features may be
  missed. These are listed as limits of access.
- A snapshot: documentation changes; the date read is recorded.
- Granularity and merging involve judgement; the merge log makes it visible.
- PExEasy's ratings are self-assessments by its developer.

## Note on timing (added 26 December 2026)

The extraction brief (`agent-brief.md`) was written and the six extraction
agents were started before this protocol was written. When it was written,
two inventories (Amua and heemod) were complete and had been checked for
format, with ten of their features read; no consolidation or rating had
been done. "Before any results were read" in the first paragraph should be
read in that sense.

## Deviations

1. 26 December 2026, before consolidation started. Step 3 was split in two
   because about 3,000 tool features are more than one agent can read at
   once: six agents each consolidate one group of the extraction agents'
   areas (`consolidate-brief.md`), then one agent joins the groups, merges
   duplicates across them, settles the areas and maps each tool's stated
   limits to the list (`reconcile-brief.md`). The marks of step 4 for the
   tools surveyed are then computed from these mappings by a script
   (`build.py`), not by an agent. The rules are unchanged.
2. 26 December 2026, before consolidation started. Added: a random sample of
   the extracted features, two per tool, is re-checked against its source
   page by a separate agent that did not extract it (`verify-brief.md`), to
   estimate how often a feature is not supported by its source.
3. 26 December 2026, after two of the six group agents reported and before
   the groups were joined. A tool feature that bundles several capabilities
   was mapped to one master feature only, so its tool got no mark for the
   others although its documentation names them; this would bias the
   comparison against the tools surveyed. After the join, agents list, for
   each mapped tool feature, the other master features its own text names
   (`bundle-brief.md`); each such link counts towards its tool's marks like
   a mapping and is shown as such in the merge log.
4. 26 December 2026, after the six group agents reported and before the
   groups were joined. The group agents read "a peer-reviewed paper about
   the tool" in two ways: most kept features whose only source was a
   peer-reviewed paper describing a model built with the tool, one left such
   a feature out. The reading was settled for all groups: a peer-reviewed
   paper that describes the tool, or how it was used in a model, is an
   eligible source; third parties' lists, course materials and technical
   support documents are not. One feature changed (dice:26, restored to its
   candidate); the change is logged in `work/adjustments.csv`.
5. 26 December 2026, after the join and before any rating. Step 4's rule
   that a capability needing programming or an add-on is Partial was not
   applied by the script, which read only the extraction's status; it now
   also reads how each tool feature is provided. Whether an add-on is part
   of the tool as surveyed (a companion named in the tool's name in
   `work/tools.csv`, or a component that ships with the tool) is judged
   for each add-on feature by the agents of deviation 3 (`bundle-brief.md`);
   PExEasy's brief states the same rule for PExEasy. Ratings in the PExEasy
   rating step are split by area among four agents, as consolidation was.
6. 26 December 2026, after the results. Three checks added, which change no
   mark (`checks-brief.md`): a re-check of a random sample of the tools'
   marks against their sources; a search of each tool's documentation for a
   random sample of its Not documented features, to estimate how often a
   documented feature was missed; and a blind second rating of a random
   sample of PExEasy's features by an agent that did not see the first,
   from the repository as it was when PExEasy was rated, to estimate the
   agreement of the self-assessment.
