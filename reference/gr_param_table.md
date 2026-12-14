# Parameters for every unit from a table

For a model set up with \`all_gauged = TRUE\`: each unit takes its row
of the table. Units with an upstream unit have 7 parameters (celerity
first); headwater units 6. Reservoir nodes get their capacity.

## Usage

``` r
gr_param_table(model, params)
```

## Arguments

- model:

  a \[gr_setup()\] model.

- params:

  data.frame unit, celerity, X1, X2, X3, X4, CN1, CN2.

## Value

parameter list by node for \[gr_run()\].

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
n <- x$network
net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
                  upstream_area_km2 = n$upstream_area_km2)
m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
              hypso = x$hypso, elevation = x$elevation,
              all_gauged = TRUE)
p <- gr_param_table(m, x$params_global)
p[[1]]
#> [1] 247.15000  -0.60137  83.09600   0.51097   0.29980  13.08800
```
