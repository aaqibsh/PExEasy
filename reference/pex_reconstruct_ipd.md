# Patient data from a published Kaplan-Meier curve

Rebuilds the time of each person's event or censoring from a published
Kaplan-Meier curve with the algorithm of Guyot et al. (2012), the usual
way to fit survival curves to a trial whose patient data are not
published. It takes the points read off the curve with a digitizer, the
numbers at risk printed under it and, if published, the total number of
events. The rebuilt data can then be fitted with
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
like patient data from the trial (NICE DSU TSD 14).

## Usage

``` r
pex_reconstruct_ipd(curve, at_risk, events = NULL)
```

## Arguments

- curve:

  A data frame with the columns `time` and `survival`: the points read
  off the curve, in any order. Survival is a proportion (from 0 to 1); a
  point at time 0 must have survival 1.

- at_risk:

  A data frame with the columns `time` and `n`: the numbers at risk
  printed under the curve, with times increasing from 0 and in the unit
  of the curve's times. Or one number, the people at the start, when no
  others are published. Numbers at risk after the curve's last time are
  not used.

- events:

  The total number of events, if published, or `NULL`.

## Value

A data frame with a row per person: the `time` of the event or
censoring, in the unit of the curve, and `event` (1 for the event, 0 for
censored), in order of time with events first at equal times. Two
attributes show how the data were built:

- `points`:

  A data frame with a row per cleaned point: its `time` and `survival`,
  the people `at_risk` there, the `events` at it, the people `censored`
  between it and the next point, and `rebuilt`, the Kaplan-Meier
  estimate of the rebuilt data at its time.

- `at_risk`:

  A data frame with the `published` and `rebuilt` number at risk at each
  `time` used.

## Details

The points are first cleaned as Guyot et al. ask their users to do by
hand. They are put in order of time, with the higher survival first at
equal times, and a reading above an earlier one is lowered to it, with a
warning, since a Kaplan-Meier curve never rises. The point (0, 1) is
added if missing, and a point is added at each time with a number at
risk, with the survival of the curve's step at that time.

Between two times with a number at risk, the algorithm looks for the
number of people censored that, spread evenly over the interval, makes
the events read off the curve leave the published number at risk at its
end. After the last time with a number at risk, people are censored at
the average rate before it; with a total of events, this censoring is
changed until the events add up to the total. Events are at the points'
times and censored people half way between two points; the people still
at risk after the last point are censored at its time.

The counts at each point are those of the authors' published R code
wherever that code finishes with valid numbers (see the validation
article). Where it does not, `pex_reconstruct_ipd()` keeps the events at
0 or more, with none once the rebuilt curve is at 0. It redoes without
censoring an interval that would end with fewer than 0 people at risk,
and censors no one in a last interval of one point. The censoring rate
is measured up to the last time at risk when every point before that
time is at time 0. When the events at the last time at risk already pass
the total, there are no events or censoring after it, as the code does
when the events before that time pass the total. A search for a number
censored that would repeat itself, or that runs 1,000 times, keeps the
number that comes nearest.

The more points, the closer the rebuilt data: read both ends of each
drop where the figure allows. A rebuilt number at risk lower than the
published one, with a warning, means that the curve drops more than the
numbers at risk allow, often because of a misread point.

## References

Guyot P, Ades AE, Ouwens MJNM, Welton NJ. Enhanced secondary analysis of
survival data: reconstructing the data from published Kaplan-Meier
survival curves. *BMC Medical Research Methodology*. 2012;12:9.
[doi:10.1186/1471-2288-12-9](https://doi.org/10.1186/1471-2288-12-9)

Latimer N. *NICE DSU Technical Support Document 14: survival analysis
for economic evaluations alongside clinical trials - extrapolation with
patient-level data*. 2011 (updated 2013).

## See also

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
to fit curves to the rebuilt data.

## Examples

``` r
# Points read off a curve of overall survival, in months: both ends of
# each drop
curve <- data.frame(
  time = c(3, 3, 7, 7, 10, 10, 15, 15, 21, 21, 26, 26, 30),
  survival = c(1, 0.94, 0.94, 0.85, 0.85, 0.79, 0.79, 0.68, 0.68, 0.58,
               0.58, 0.52, 0.52)
)
at_risk <- data.frame(time = c(0, 6, 12, 18, 24),
                      n = c(120, 107, 89, 75, 61))
ipd <- pex_reconstruct_ipd(curve, at_risk, events = 53)
attr(ipd, "at_risk")
#>   time published rebuilt
#> 1    0       120     120
#> 2    6       107     107
#> 3   12        89      89
#> 4   18        75      75
#> 5   24        61      61
head(attr(ipd, "points"))
#>   time survival at_risk events censored   rebuilt
#> 1    0     1.00     120      0        3 1.0000000
#> 2    3     1.00     117      0        0 0.9401709
#> 3    3     0.94     117      7        3 0.9401709
#> 4    6     0.94     107      0        0 0.9401709
#> 5    7     0.94     107      0        0 0.8523045
#> 6    7     0.85     107     10        1 0.8523045
fits <- pex_fit_survival(ipd, "time", "event", "os", unit = "months",
                         distributions = c("weibull", "lognormal"))
plot(fits, max_time = 60)
```
