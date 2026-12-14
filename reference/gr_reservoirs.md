# Reservoir options

Reservoir options

## Usage

``` r
gr_reservoirs(dams, n_down = 5L)
```

## Arguments

- dams:

  data.frame unit, year (first year of operation), cap_m3 (capacity),
  irrigation (TRUE/1 if irrigation is the main purpose).

- n_down:

  number of units downstream whose demand an irrigation reservoir
  serves.

## Value

a list of reservoir options for \[gr_setup()\].

## Examples

``` r
dams <- data.frame(unit = "u1", year = 1975, cap_m3 = 2e8, irrigation = 1)
res <- gr_reservoirs(dams)
```
