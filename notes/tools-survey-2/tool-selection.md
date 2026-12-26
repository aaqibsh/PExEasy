# Tool selection log (step 1)

Recorded on 26 December 2026, after the extraction agents reported and
before consolidation started.

## Pre-specified tools (protocol, step 1)

The 25 tools of the first survey, inventoried as 25 files: TreeAge Pro
Healthcare, Microsoft Excel with VBA, @RISK and the DecisionTools Suite,
Oracle Crystal Ball, Simul8, AnyLogic, Arena, Amua, OpenMarkov,
SilverDecisions, hēRo3, BaseCase, heemod, hesim, dampack, BCEA with BCEAweb
(one file), voi, survHE, flexsurv with flexsurvcure (one file), rdecision,
WARDEN, simmer, SAVI, the DARTH tools (one file) and IPDfromKM.

## Search for omitted tools

The omissions agent searched published evidence on the software used for
health economic models and HTA submissions and proposed six tools, ranked by
use (`inventories/_omissions.json`): Python with its scientific libraries,
MATLAB, Shiny, DICE simulation, ICER Analytics and Julia. It inventoried the
first four. It left out Stata and SAS (used about as often as R in one
review, but with no dedicated health economic features), WinBUGS (an
evidence synthesis tool) and the Python package pyheor (first released in
October 2026, no sign of use).

## Decisions

| Tool | Decision | Reason |
|---|---|---|
| DICE simulation | Included | A framework built for health economic models (discretely integrated condition event simulation in Excel), used in published evaluations and offered by the NICE DSU as a version of its example model. |
| Python | Excluded (assessed) | A general-purpose programming environment without dedicated health economic modelling features: the protocol's step-1 exclusion, the same ground on which Stata and SAS were left out. Its only health economic package (pyheor) has no sign of use yet. |
| MATLAB | Excluded (assessed) | As Python: general-purpose numerical computing without dedicated health economic modelling features. |
| Shiny | Excluded (assessed) | A framework for web applications, not a modelling tool: it is how R models are put behind a browser interface, and the R packages surveyed already document their Shiny apps where they have them. |
| ICER Analytics | Not inventoried | Ranked fifth; a subscription platform whose documentation is not public. |
| Julia | Not inventoried | Ranked sixth; the agent found little evidence of use. |

Microsoft Excel stays although it is general-purpose software: the protocol
named it in advance as the reference platform for HTA models, and its
inventory lists the generic capabilities modellers use (data tables,
scenario manager, solver, macros), marked as needing programming where they
do.

The three excluded inventories are kept in `inventories/excluded/` and are
not pooled. Tools surveyed: 26 (25 pre-specified and DICE), plus PExEasy.
