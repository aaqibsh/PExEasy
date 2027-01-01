# A title and axis ranges for the plots

Gives the plots drawn afterwards a title and axis ranges of your own
(L45), as for a figure in a report: the ranges apply to every panel of a
plot, the title to its first panel. The ranges are in the plot's own
units, such as probabilities from 0 to 1 on an axis labelled in per
cent. The app's *Downloaded plots* setting does the same for its
downloads. Plots that draw no axes, such as the model's diagram, keep
their own.

## Usage

``` r
pex_plot_frame(title = NULL, xlim = NULL, ylim = NULL)
```

## Arguments

- title:

  A title, or `NULL` for each plot's own.

- xlim, ylim:

  Two numbers, the lower and the upper end of the axis, or `NULL` for
  each plot's own.

## Value

The settings before, invisibly, to restore them with
`do.call(pex_plot_frame, old)`.

## See also

[`pex_plot_style()`](https://pexeasy.ipen.page/reference/pex_plot_style.md)
for the colours.

## Examples

``` r
old <- pex_plot_frame(title = "Figure 2. Acceptability", xlim = c(0, 50000))
psa <- pex_run_psa(pex_example("hiv"), n_sim = 100, seed = 1)
pex_plot_ceac(pex_ceac(psa, seq(0, 50000, 1000)))

do.call(pex_plot_frame, old)
```
