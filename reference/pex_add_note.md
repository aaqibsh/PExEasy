# Add a reviewer's note to a row of a model

Adds a note on a row of the model to its `review_notes` (D325): a
reviewer's question or a point to check, and its answer once given.
Notes are kept in the model file; the app shows them on Build \> 8.
Check, where they can be answered and resolved, and the report lists
them. They change no result.

## Usage

``` r
pex_add_note(
  model,
  section,
  row,
  note,
  author = "",
  reply = "",
  status = c("open", "resolved")
)
```

## Arguments

- model:

  A `pex_model`.

- section:

  The part of the model: one of its sections, such as `"parameters"` or
  `"transitions"`.

- row:

  The row's name or key, such as a parameter's name.

- note:

  The note.

- author:

  Who wrote it.

- reply:

  An answer, if there is one.

- status:

  `"open"` (the default) or `"resolved"`.

## Value

The model with the note added.

## See also

[`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
and
[`pex_compare_versions()`](https://pexeasy.ipen.page/reference/pex_compare_versions.md)
for what changed between versions.

## Examples

``` r
m <- pex_add_note(pex_example("hiv"), "parameters", "rr",
                  "Which trial gives the relative risk?")
m$review_notes
#>      section row                                 note reply status author
#> 1 parameters  rr Which trial gives the relative risk?         open       
```
