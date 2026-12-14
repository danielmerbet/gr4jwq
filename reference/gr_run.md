# Run the model

Run the model

## Usage

``` r
gr_run(model, param, warmup_years = 3, outputs = c("minimal", "all"))
```

## Arguments

- model:

  a \[gr_setup()\] model.

- param:

  parameter list by node (\[gr_calibrate()\]\$param or
  \[gr_param_table()\]).

- warmup_years:

  years at the start used only for warm-up.

- outputs:

  "minimal" (discharge) or "all" (also GR4J stores and fluxes for
  \[gr_outputs()\]).

## Value

an object of class \`gr_run\`.

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
n <- x$network
net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
                  upstream_area_km2 = n$upstream_area_km2)
m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
              hypso = x$hypso, elevation = x$elevation,
              all_gauged = TRUE)
run <- gr_run(m, gr_param_table(m, x$params_global))
q <- gr_discharge(run, x$gauges$unit)
colMeans(q)   # m3/s
#>    35113    34405 
#> 158.3233 122.2963 
```
