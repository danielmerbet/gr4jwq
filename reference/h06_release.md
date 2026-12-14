# Hanasaki release of one reservoir

Hanasaki release of one reservoir

## Usage

``` r
h06_release(dates, inflow, Cd, irrigation, demand = NULL, S0 = max(Cd)/2)
```

## Arguments

- dates:

  daily dates, or a calendar from the internal h06_calendar().

- inflow, demand:

  m3/day.

- Cd:

  capacity on each day (m3).

- irrigation:

  logical.

- S0:

  initial storage (m3).

## Value

list(release, storage).

## Examples

``` r
d <- seq(as.Date("2000-01-01"), as.Date("2002-12-31"), by = "day")
inflow <- 1e6 * (1 + sin(2 * pi * as.numeric(format(d, "%j")) / 365))   # m3/day
h <- h06_release(d, inflow, Cd = rep(2e8, length(d)), irrigation = FALSE)
range(h$storage)
#> [1]  50540156 200000000
```
