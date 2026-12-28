# Brief: marking every capability a bundled tool feature names (protocol deviation 3)

Read `PROTOCOL.md` in this folder first. In consolidation, each tool feature
was mapped to one master feature, its main capability. Some tool features
bundle several capabilities that are separate master features (for example
"cost-effectiveness plane, CEAC and EVPI plots"), so their tool would get no
mark for the others although its documentation names them. You list those
other capabilities.

## Input
- `work/pool.csv`: every tool feature (`key`, `tool`, `name`,
  `description`, `status`, `source_url`, `evidence`).
- `merge-log.csv`: the master feature each kept tool feature was mapped to
  (`master_id`, `key`).
- `master-features.csv`: the master features (`id`, `area`, `feature`,
  `description`).
- Your task names the keys you check (a range of the pool's rows).

## Task
For each tool feature of your range that was mapped (it is in
`merge-log.csv`), read its name, description and evidence. If they clearly
name one or more capabilities that are other master features (not the one it
was mapped to), list each of them. Add a link only where the tool feature's
own text names the capability, not where it merely could do it; when in
doubt, leave it out.

## Second task: add-ons
A capability that a tool provides only through an add-on or companion
counts as Partial (protocol, step 4), unless the add-on is part of the tool
as surveyed. For each tool feature of your range whose `how` is "add-on or
companion", say whether it is part of the tool:
- `yes`: the tool's name in `work/tools.csv` names it (for example a
  companion package in "flexsurv with flexsurvcure"), or the feature's text
  or source says it ships with the tool at no extra cost;
- `no`: the text or source says it is installed, bought or licensed
  separately (for example a paid option or another vendor's product);
- `unclear`: neither is stated. Open the source only when the text does not
  settle it.

## Output
`work/also-covers-<part>.csv` (your task names the part): `key, id, words`,
one row per added link, where `words` quotes the few words of the tool
feature's text that name the capability.

`work/addons-<part>.csv`: `key, part_of_tool, why`, one row for every
add-on feature of your range, where `part_of_tool` is `yes`, `no` or
`unclear` and `why` says in a few words what settles it.

## Final message
The number of tool features checked, links added, the counts of add-ons
that are part of the tool, separate and unclear, and the five judgements
you found hardest, one line each. Keep it short.
