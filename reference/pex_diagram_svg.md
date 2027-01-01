# State-transition, event or tree diagram as SVG

Draws the states of a model and the transitions of one strategy: alive
states in rows, dead states below, an arrow for every transition that is
not 0, labelled with its formula (hover to see long formulas in full).
States that track the time spent in them (their formulas use
`cycle_in_state` or `time_in_state`) are marked "time in state". For a
partitioned survival model the arrows, without formulas, join each alive
state to the next one and to death.

## Usage

``` r
pex_diagram_svg(
  model,
  strategy = NULL,
  values = FALSE,
  interactive = FALSE,
  collapse = NULL,
  reduce = FALSE,
  labels = c("name", "description"),
  shares = NULL,
  rules = FALSE,
  open = Inf,
  front = TRUE
)
```

## Arguments

- model:

  A `pex_model`.

- strategy:

  Strategy whose transitions, reactions or tree are drawn; the first by
  default. All strategies of a partitioned survival model have the same
  diagram, as do those of a simulation when no reaction is for one
  strategy.

- values:

  For a decision tree, `TRUE` writes each node's expected cost and QALYs
  under it, from
  [`pex_tree_rollback()`](https://pexeasy.ipen.page/reference/pex_tree_rollback.md)
  (D270).

- interactive:

  For a Markov model, `TRUE` marks each state and arrow with its name
  (`data-state`, `data-from`, `data-to`) and gives each arrow a wider
  invisible stroke, so that the app knows which was clicked (D312).

- collapse:

  For a decision tree, names of nodes whose branches are hidden, each
  drawn with a plus (item 186), for a large tree.

- reduce:

  For a decision tree, `TRUE` hides the branches whose probability is 0
  in the strategy, and the nodes after them: the reduced tree of a
  policy from
  [`pex_tree_policies()`](https://pexeasy.ipen.page/reference/pex_tree_policies.md),
  with the chosen branches only (item 183).

- labels:

  For a decision tree, `"name"` (the default) writes each node's name on
  its branch, `"description"` its description, in which `{name}` shows
  the base value of a parameter or a calculation (item 186).

- shares:

  For a Markov or partitioned survival model, each state's share of the
  cohort, named by state, such as a row of the trace of
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md): written
  under the state's name and filling its box from the bottom (item 196).

- rules:

  For a simulation, `TRUE` writes under each event the items its
  reactions set and gives its hover text each rule, `item = formula` and
  its condition (item 243).

- open:

  For a decision tree, how many levels of linked subtrees (item 106) are
  drawn open, copied where they are linked (survey L13): `Inf` (the
  default) all, `0` none, each linked node then drawn as a circle with
  an arrow whose hover text names the node whose branches it takes.

- front:

  For a Markov model with a tree in front
  ([`pex_tree_front()`](https://pexeasy.ipen.page/reference/pex_tree_front.md)),
  `TRUE` (the default) draws the tree and the states as one picture: the
  tree from the left, each end node leading to its state in a column of
  the states, and the transitions between the states as arcs beside the
  column; `FALSE` draws the state diagram alone.

## Value

A string with an SVG image, whose `width` and `height` give its natural
size in pixels (that of its `viewBox`). Arrowheads are drawn with each
arrow rather than as markers, so the image defines no ids and several
images can share a page.

## Details

For a patient-level simulation it draws the events instead, with what
the reactions of one strategy change: a box for the start of each
patient's simulation, one for each event in the order of the events
table and one for the end when a reaction ends the simulation. An arrow
joins the start or an event to each event its reactions schedule, change
the time of (labelled "changes time") or remove (labelled "removes"), to
the event a release of a resource gives the next patient in its queue
(labelled "next in the queue"), and to the end; it is dashed when each
reaction it stands for has a condition. Hover over an arrow to see its
reactions, and over an event to see its description and the items it
sets. Reactions that name an event or an action the model does not have
are left out.

For a decision tree it draws the tree of one strategy from left to
right: a square for the decision, with the strategy's name on its branch
to the root, a circle for each chance node and a triangle for each end
node. Each branch has the name of the node it leads to above it and the
formula of its probability below; it is grey and dashed where the
probability is missing or 0. End nodes are a row apart, and a chance
node is level with the middle of its children. Hover over a node to see
its description and its values in the strategy.

## See also

[`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md)
lists what each event of a simulation changes.

## Examples

``` r
svg <- pex_diagram_svg(pex_example("sick_sicker"), strategy = "B")
substr(svg, 1, 60)
#> [1] "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"-396 -89 79"
events <- pex_diagram_svg(pex_example("ipd_sim"), strategy = "int")
tree <- pex_diagram_svg(pex_example("migraine_tree"),
                        strategy = "Sumatriptan")
```
