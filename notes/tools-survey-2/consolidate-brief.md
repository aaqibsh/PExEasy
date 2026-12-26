# Brief: consolidating one group of areas into candidate master features (step 3a)

Read `PROTOCOL.md` in this folder first. The tool features of all inventories
were pooled and split into six groups by the area the extraction agents gave
them. You consolidate one group; a later agent joins the six groups' results
and merges duplicates across groups (step 3b).

## Input
`work/pool_<group>.csv`: `key, area, name, description, how, status`, one row
per tool feature (`key` is `<tool slug>:<number>`). The full rows, with
`source_url` and `evidence`, are in `work/pool.csv` if you need them to judge
a feature.

## Output (in `work/`)
1. `master_<group>.csv`: `local_id, feature, description, area_name`. One row
   per candidate master feature. `local_id` is the group and a three-digit
   number (`g2-001`, ...). `feature` is at most 8 words, plain; `description`
   is one sentence saying what the capability is, without naming any tool;
   `area_name` is a short name for the area it belongs in, chosen by you from
   the content (it may differ from the extraction agents' area).
2. `map_<group>.csv`: `key, local_id, excluded_reason`. One row for every row
   of `pool_<group>.csv`: either `local_id` filled (merged into that candidate)
   or `excluded_reason` filled (left out, with its reason).

## Rules
- Build the list from these tool features only, not from any outside list.
- Merge tool features that are the same capability in different words or at a
  slightly different granularity. Keep apart capabilities a modeller would
  look for separately: one-way, two-way, tornado and threshold analyses stay
  four features; a Weibull fit and a spline fit stay two.
- When one tool feature bundles several capabilities that other tools list
  separately, map it to the candidate that is its main capability and say
  nothing else; the later steps use the mapping only to mark tools, so a
  bundle maps to its main capability.
- Keep a capability that only one tool documents if it is relevant to health
  economic or decision-analytic modelling work.
- Leave out a tool feature whose only source is neither the tool's own
  documentation nor a peer-reviewed paper about the tool (for example a
  third party's list of accepted software); reason: "source not eligible
  (protocol, step 2)". Open `work/pool.csv` for the source of any feature
  you doubt.
- Leave out general software capabilities that say nothing about modelling
  work (for example a spreadsheet's text formatting or a programming
  language's generic data structures), and features that are duplicates
  within the same tool (reason: "duplicate of <key>").
- Infectious-disease or transmission features stay in.
- Work in steps: load the rows with Python, sort them by name and area, read
  them all, decide the candidates, then write the two files with Python
  (`csv` module, UTF-8, quoted text).

## Checks before finishing
- Every key of `pool_<group>.csv` is in `map_<group>.csv` exactly once, with
  exactly one of `local_id` and `excluded_reason` filled; every `local_id`
  used exists in `master_<group>.csv`.
- Print the counts: rows read, candidates, rows mapped, rows excluded.

## Final message
The counts above, the number of candidates documented by only one tool, and
the five hardest merge decisions in one line each. Keep it short.
