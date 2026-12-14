# River water temperature from air temperature

T_river = max(0, a + b Ta_k), Ta_k = k-day trailing mean air temperature
(the first k-1 days use the days available). Default coefficients:
regional regressions fitted to GRQA v1.4 river temperatures (19,865
sites, 1981-2025) by Koppen-Geiger main group: A tropical, B arid, C
temperate, D cold + E polar. Supply your own \`coef\` (columns group, a,
b, k) for a local fit.

## Usage

``` r
river_temperature(tas, group, coef = TRIVER_COEF)
```

## Arguments

- tas:

  daily air temperature (deg C), matrix days x units.

- group:

  Koppen-Geiger main group of each unit ("A", "B", "C", "D" or "E").

- coef:

  data.frame group, a, b, k.

## Value

matrix days x units, deg C.

## Examples

``` r
tas <- matrix(10 + 10 * sin(seq(0, 6, length.out = 365)), 365, 1)
summary(river_temperature(tas, "C")[, 1])
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   3.030   5.317  11.972  11.486  17.539  19.809 
```
