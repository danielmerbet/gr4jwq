# Expand yearly values to days

Expand yearly values to days

## Usage

``` r
yearly_to_daily(m, years)
```

## Arguments

- m:

  matrix years x units, row names = years.

- years:

  year of each day whose values apply (e.g. the calendar year, or a
  fixed year for a fixed-human-forcing run). Years outside the rows take
  the nearest available year.

## Value

matrix days x units.

## Examples

``` r
m <- matrix(c(0.1, 0.2), 2, 1, dimnames = list(c("2000", "2001"), "u1"))
yearly_to_daily(m, c(1999, 2000, 2001, 2002))
#>       u1
#> [1,] 0.1
#> [2,] 0.1
#> [3,] 0.2
#> [4,] 0.2
```
