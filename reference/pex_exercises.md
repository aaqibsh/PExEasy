# Exercises for courses

Lists the exercises that come with PExEasy, reads one from a file, and
checks a step of an exercise against a model (D310). Each step has a
check of one of these kinds, so that an exercise never runs code:
`setting` (a setting has a value), `has` (a section has rows with these
names), `count` (a section has at least `n` rows), `parameter` (a
parameter has a value), `runs` (the model runs) and `answer` (a number
matches a result of the model: the `cost`, `qaly`, `life_years`, `icer`
or `inmb` of a strategy, the last two against the comparator, within a
relative `tolerance`, by default 1%). The app's card *Exercises for
courses* runs them step by step.

## Usage

``` r
pex_exercises()

pex_exercise(id = NULL, file = NULL)

pex_check_step(model, exercise, step, answer = NULL)
```

## Arguments

- id:

  A built-in exercise's id, from `pex_exercises()`.

- file:

  A JSON file of an exercise of your own: `id`, `title`, `intro`,
  `example` (an example to open first, or empty) and `steps`, each with
  `text`, `check` (its `type` and fields) and, if you like, `hint`.

- model:

  The student's model.

- exercise:

  An exercise, from `pex_exercise()`.

- step:

  The step's number.

- answer:

  The student's number, for an `answer` step.

## Value

`pex_exercises()`: a data frame of the built-in exercises (`id`,
`title`, `steps`). `pex_exercise()`: the exercise, a list.

`pex_check_step()`: a list of `pass` (`TRUE` or `FALSE`) and `feedback`,
a sentence for the student.

## Examples

``` r
pex_exercises()
#>            id                           title steps
#> 1 discounting        Discounting and the ICER     3
#> 2  correction  Counting people within a cycle     2
#> 3 first_model A three-state model of your own     4
ex <- pex_exercise("discounting")
m <- pex_example("hiv")
pex_check_step(m, ex, 1)
#> $pass
#> [1] FALSE
#> 
#> $feedback
#> [1] "Not yet: the setting discount_costs is 0.06. Hint: The page shows rates as percentages: type 3.5."
#> 
m$settings$discount_costs <- 0.035
pex_check_step(m, ex, 1)
#> $pass
#> [1] TRUE
#> 
#> $feedback
#> [1] "Done."
#> 
```
