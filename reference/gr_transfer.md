# Parameters for every unit from calibrated gauges ("hybrid" field)

A unit with a calibrated gauge downstream takes that gauge's parameters,
with X4 scaled by (unit area / gauge sub-basin area)^0.3 (Lobligeois
2014, as airGRiwrm's transfer to ungauged nodes; at least 0.5) and the
gauge's celerity. Other units take \`fallback\` (e.g. a regression on
catchment descriptors).

## Usage

``` r
gr_transfer(net, gauge_params, fallback = NULL)
```

## Arguments

- net:

  a \[gr_network()\].

- gauge_params:

  data.frame unit, celerity (NA for headwater gauges), X1, X2, X3, X4,
  CN1, CN2, and area_km2 = the gauge's sub-basin area (default
  \[gr_subbasin_area()\]).

- fallback:

  data.frame unit, celerity, X1..CN2 for units without a gauge
  downstream, or NULL.

## Value

data.frame unit, celerity, X1..CN2, source ("gauge" or "fallback"),
donor (gauge unit) for \[gr_param_table()\].

## Examples

``` r
net <- gr_network(c("a", "b", "c"), c("c", "c", NA), c(800, 600, 500),
                  lat = c(41, 41.4, 41.2), lon = c(-4, -3.6, -3.2))
gp <- data.frame(unit = "c", celerity = 1.2, X1 = 350, X2 = -0.5, X3 = 60, X4 = 1.8,
                 CN1 = 0.4, CN2 = 3)
gr_transfer(net, gp)
#>   unit celerity  X1   X2 X3       X4 CN1 CN2 source donor
#> 1    a      1.2 350 -0.5 60 1.388588 0.4   3  gauge     c
#> 2    b      1.2 350 -0.5 60 1.273772 0.4   3  gauge     c
#> 3    c      1.2 350 -0.5 60 1.205973 0.4   3  gauge     c
```
