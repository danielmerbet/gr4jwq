# Water-balance outputs of every unit

Needs a run with \`outputs = "all"\`. All matrices days x units of the
run period.

## Usage

``` r
gr_outputs(run)
```

## Arguments

- run:

  a \[gr_run()\].

## Value

list: dis (m3/s), qtot (the unit's own runoff before routing, mm/day),
evap (actual evaporation, mm/day), potevap (reference PET, mm/day), swe
(mean over the CemaNeige layers, mm), prod and rout (GR4J production and
routing stores, mm), abstraction (m3/s), resstor (m3) and resout (m3/s)
at units with a reservoir, tas (deg C).

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
n <- x$network
net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
                  upstream_area_km2 = n$upstream_area_km2)
m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
              hypso = x$hypso, elevation = x$elevation,
              all_gauged = TRUE)
run <- gr_run(m, gr_param_table(m, x$params_global), outputs = "all")
o <- gr_outputs(run)
names(o)
#>  [1] "dates"       "dis"         "qtot"        "evap"        "potevap"    
#>  [6] "swe"         "prod"        "rout"        "abstraction" "resstor"    
#> [11] "resout"      "tas"        
```
