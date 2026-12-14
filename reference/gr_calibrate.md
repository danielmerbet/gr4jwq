# Calibrate the gauged units

Gauges are calibrated from upstream to downstream with simulated
upstream inflow (airGRiwrm). Calibration runs stop at the last
calibration year; the objective is KGE' (airGR::ErrorCrit_KGE2), on
monthly means for the gauges in \`monthly\`.

## Usage

``` r
gr_calibrate(
  model,
  obs,
  cal,
  warmup_years = 3,
  monthly = character(0),
  fixed = list()
)
```

## Arguments

- model:

  a \[gr_setup()\] model with gauges.

- obs:

  observed discharge, mm/day over the upstream area of the gauge unit
  (\`upstream_area_km2\` of the network), matrix days x gauges with
  gauge_id column names; NA where missing.

- cal:

  logical matrix days x gauges (or vector for all gauges): days used in
  calibration.

- warmup_years:

  years at the start used only for warm-up.

- monthly:

  gauge_ids calibrated on monthly KGE'.

- fixed:

  named list gauge_id -\> parameter vector (as returned in \`\$param\`)
  for gauges not to calibrate.

## Value

list(param = airGRiwrm parameter list by node, crit = final criterion by
gauge, minutes).

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
n <- x$network
net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
                  upstream_area_km2 = n$upstream_area_km2)
# \donttest{
g <- x$gauges[1, ]                          # the smaller gauge (6 units)
sub <- gr_subnetwork(net, g$unit)
k <- x$dates < as.Date("1986-01-01")         # 1979-1985: 3 warm-up and 4 calibration years
m <- gr_setup(sub, x$dates[k], x$precip[k, ], x$tmean[k, ], x$tmin[k, ], x$tmax[k, ],
              hypso = x$hypso, elevation = x$elevation,
              gauges = data.frame(gauge_id = g$gauge_id, unit = g$unit))
#> Ungauged node '35468' automatically gets the node '35113' as parameter donor
#> Ungauged node '35467' automatically gets the node '35113' as parameter donor
#> Ungauged node '35114' automatically gets the node '35113' as parameter donor
#> Ungauged node '35111' automatically gets the node '35113' as parameter donor
#> Ungauged node '35112' automatically gets the node '35113' as parameter donor
up <- sub$upstream_area_km2[sub$id == g$unit]
obs <- x$discharge[k, g$gauge_id, drop = FALSE] * g$area_obs_km2 / up  # mm/day, model area
cb <- gr_calibrate(m, obs, x$dates[k] >= as.Date("1982-01-01"))
#> Calibration.GRiwrmInputsModel: Processing sub-basins '35468', '35467', '35114', '35111', '35112', '35113' with '35113' as gauged donor...
#> Grid-Screening in progress (
#> 0%
#>  20%
#>  40%
#>  60%
#>  80%
#>  100%)
#>   Screening completed (2187 runs)
#>       Param =    1.250,  169.017,   -0.020,   83.096,    2.384,    0.705,    3.787
#>       Crit. KGE2[Q]      = 0.7761
#> Steepest-descent local search in progress
#>   Calibration completed (121 iterations, 3858 runs)
#>       Param =    3.750,  215.507,    1.089,   59.467,    2.754,    0.982,    4.029
#>       Crit. KGE2[Q]      = 0.9196
#> Tranferring parameters from node '35113' to node '35468'
#>       Param =  215.507,    1.089,   59.467,    2.747,    0.982,    4.029
#> 
#> Tranferring parameters from node '35113' to node '35467'
#>       Param =  215.507,    1.089,   59.467,    2.747,    0.982,    4.029
#> 
#> Tranferring parameters from node '35113' to node '35114'
#>       Param =  215.507,    1.089,   59.467,    2.754,    0.982,    4.029
#> 
#> Tranferring parameters from node '35113' to node '35111'
#>       Param =  215.507,    1.089,   59.467,    2.754,    0.982,    4.029
#> 
#> Tranferring parameters from node '35113' to node '35112'
#>       Param =    3.750,  215.507,    1.089,   59.467,    2.754,    0.982,    4.029
#> 
cb$crit
#>     35113 
#> 0.9195927 
# }
```
