# Monthly KGE' criterion for airGR / airGRiwrm calibration

KGE' (Kling et al. 2012) of the monthly means of the days with
observations. For gauges that report monthly values: give the monthly
mean on every day of the month in the observations.

## Usage

``` r
crit_kge_monthly(dates)
```

## Arguments

- dates:

  dates of the calibration run period (the days of \`InputsCrit\$Obs\`).

## Value

a function of class FUN_CRIT.

## Examples

``` r
f <- crit_kge_monthly(seq(as.Date("2000-01-01"), by = "day", length.out = 730))
class(f)
#> [1] "FUN_CRIT" "function"
```
