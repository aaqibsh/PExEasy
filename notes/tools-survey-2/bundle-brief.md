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

## Output
`work/also-covers-<part>.csv` (your task names the part): `key, id, words`,
one row per added link, where `words` quotes the few words of the tool
feature's text that name the capability.

## Final message
The number of tool features checked, links added, and the five links you
found hardest to judge, one line each. Keep it short.
