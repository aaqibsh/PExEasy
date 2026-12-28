# A chart of one's choice

Draws any variable of a table against another (item 201): lines, points
or bars, one series per group (such as each strategy), in PExEasy's
colors and with its title and axis ranges (see
[`pex_plot_frame()`](https://pexeasy.ipen.page/reference/pex_plot_frame.md)).

## Usage

``` r
pex_chart(
  data,
  x,
  y,
  group = NULL,
  type = c("line", "points", "bars"),
  main = NULL
)
```

## Arguments

- data:

  A data frame, such as one from
  [`pex_chart_data()`](https://pexeasy.ipen.page/reference/pex_chart_data.md).

- x, y:

  The names of its columns to draw across and up; for bars, `x` names
  the bars.

- group:

  The name of a column whose values are the series, or `NULL`.

- type:

  `"line"`, `"points"` or `"bars"`.

- main:

  A title.

## Value

`NULL`, invisibly; the chart is drawn on the current device.

## See also

[`pex_chart_data()`](https://pexeasy.ipen.page/reference/pex_chart_data.md)

## Examples

``` r
d <- pex_chart_data(pex_run(pex_example("hiv")), "cycles")
pex_chart(d, "time", "cost_disc", group = "strategy")
```
