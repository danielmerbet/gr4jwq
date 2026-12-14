# Simulated discharge

Simulated discharge

## Usage

``` r
gr_discharge(run, units = run$model$net$id, unit = c("m3s", "mm"))
```

## Arguments

- run:

  a \[gr_run()\].

- units:

  unit ids (default all).

- unit:

  "m3s" or "mm" (mm/day over the upstream area).

## Value

matrix days x units of the run period, with attribute dates.
