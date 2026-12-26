# Brief: joining the groups into the master feature list (step 3b)

Read `PROTOCOL.md` in this folder first. Six agents consolidated six groups of
areas into candidate master features (step 3a). You join them into one master
list and map each tool's stated limits to it.

## Input (in `work/`)
- `master_g1.csv` to `master_g6.csv`: `local_id, feature, description,
  area_name`.
- `map_g1.csv` to `map_g6.csv`: `key, local_id, excluded_reason` (`key` is
  `<tool slug>:<number>`); use them to see how many tools each candidate
  covers (`pool.csv` has the tool features themselves).
- `limits.csv`: `key, tool, what, source_url`, the limits each tool's
  documentation states (things it does not do).
- `tools.csv`: the tools surveyed.

## Tasks
1. Duplicates across groups: the groups were split by the extraction agents'
   areas, so one capability can appear in two groups. Merge candidates that are
   the same capability (same rules as step 3a: keep apart capabilities a
   modeller would look for separately).
2. Areas: settle 8 to 14 areas, named from the content and described in one
   sentence each; put every master feature in one.
3. Ids: give each master feature an id, the area's letter and a two-digit
   number (A01, A02, ...), ordered sensibly within the area.
4. Limits: for each row of `limits.csv`, name the master feature(s) the tool's
   documentation says it does not have, or none if the limit is about
   something not on the list (such as a file size); a limit that only
   restricts a capability (for example "at most 10 strategies") names it as
   restricting, not as absent.

## Output
- `master-features.csv` (in this folder): `id, area, feature, description`.
- `areas.csv` (in this folder): `letter, area, description`.
- `work/reconcile.csv`: `local_id, id`, one row for every candidate of the six
  groups (several local ids may share an id).
- `work/limits-map.csv`: `key, id, kind, note`, one row per limit and master
  feature it names (`kind` is `absent` or `restricted`), or one row with `id`
  blank when it names none.

## Checks before finishing
- Every candidate of the six groups is in `work/reconcile.csv` exactly once;
  every id used there is in `master-features.csv`; every area letter used is
  in `areas.csv`.
- Every key of `limits.csv` appears in `work/limits-map.csv`.
- The files parse (UTF-8, header row, quoted text); print the counts.

## Final message
The number of master features per area, how many candidates were merged
across groups, the number of limits mapped as absent and restricted, and the
five hardest decisions in one line each. Keep it short.
