# Accuracy of reconstructed patient data

How closely patient data rebuilt by
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
reproduce the published curve and numbers at risk (item 120): the
Kaplan-Meier estimate of the rebuilt data against each point read off
the curve, the medians of both, and the rebuilt numbers at risk and
events against the published ones. Small differences in survival and
matching medians and numbers at risk are the usual checks of the method
(Guyot et al. 2012).

## Usage

``` r
pex_ipd_accuracy(ipd, events = NULL)

# S3 method for class 'pex_ipd_accuracy'
print(x, ...)

# S3 method for class 'pex_ipd_accuracy'
plot(x, ...)
```

## Arguments

- ipd:

  Patient data from
  [`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md).

- events:

  The published total number of events, if any, to compare with the
  rebuilt events.

- x:

  A `pex_ipd_accuracy` object.

- ...:

  Not used.

## Value

An object of class `pex_ipd_accuracy`: `summary`, a data frame of
measures (`measure`, `value`): the largest, mean absolute and root mean
square difference in survival over the points, the medians read off the
curve and of the rebuilt data (the first time survival is at or below
0.5; `NA` if it never is), the largest difference in the numbers at
risk, and the events; `points`, each point's `time`, `survival` read
off, `rebuilt` survival and `difference`; and `at_risk`, as
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
gives it. [`print()`](https://rdrr.io/r/base/print.html) shows the
summary and [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
draws the rebuilt curve over the points read off.

## References

Guyot P, Ades AE, Ouwens MJNM, Welton NJ. Enhanced secondary analysis of
survival data: reconstructing the data from published Kaplan-Meier
survival curves. *BMC Medical Research Methodology*. 2012;12:9.

## See also

[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)

## Examples

``` r
curve <- data.frame(time = c(0, 1, 2, 3, 4, 5),
                    survival = c(1, 0.85, 0.7, 0.58, 0.49, 0.41))
at_risk <- data.frame(time = c(0, 2, 4), n = c(100, 66, 44))
ipd <- pex_reconstruct_ipd(curve, at_risk)
acc <- pex_ipd_accuracy(ipd)
acc
#> Accuracy of the reconstructed patient data
#>  Measure                                   Value 
#>  Largest difference in survival            0.0064
#>  Mean absolute difference in survival      0.0033
#>  Root mean square difference in survival   0.0040
#>  Median read off the curve                 4     
#>  Median of the rebuilt data                4     
#>  Largest difference in the numbers at risk 0     
#>  Time of that difference                   0     
#>  Events, rebuilt                           46    
plot(acc)
```
