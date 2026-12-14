# Set up the model

Every unit is one airGRiwrm node running CemaNeige-GR4J. Routing between
units is airGRiwrm lag routing (parameter: celerity in m/s) over
\`length_km\`. Units with a gauge in \`gauges\` are calibrated; the
others are "Ungauged" and take the parameters of the first gauge
downstream (X4 scaled with area^0.3, Lobligeois 2014, airGRiwrm).
Without gauges (or with \`all_gauged = TRUE\`) every unit gets its own
parameters (see \[gr_run()\]).

## Usage

``` r
gr_setup(
  net,
  dates,
  precip,
  tmean,
  tmin = NULL,
  tmax = NULL,
  pet = "hargreaves",
  hypso = NULL,
  elevation = NULL,
  gauges = NULL,
  all_gauged = is.null(gauges) || !nrow(gauges),
  landcover = NULL,
  wateruse = NULL,
  reservoirs = NULL,
  human_years = as.integer(format(dates, "%Y")),
  nlayers = 5L
)
```

## Arguments

- net:

  a \[gr_network()\].

- dates:

  daily dates of the forcing (Date or POSIXct), warm-up included.

- precip, tmean:

  daily precipitation (mm/day) and mean air temperature (deg C),
  matrices days x units with the unit ids as column names.

- tmin, tmax:

  daily minimum and maximum air temperature (deg C), needed for
  Hargreaves PET.

- pet:

  "hargreaves", "oudin", or a matrix days x units of reference PET
  (mm/day).

- hypso:

  elevation distribution for CemaNeige: matrix of 101 rows (minimum,
  percentiles 1-99, maximum, m) x units; or NULL to use \`elevation\`
  for every quantile.

- elevation:

  mean elevation of each unit (m), named by unit id.

- gauges:

  data.frame gauge_id, unit: the units whose parameters are calibrated.

- all_gauged:

  every unit is a parameter-carrying node (for runs with a parameter for
  every unit).

- landcover:

  \[gr_landcover()\] or NULL.

- wateruse:

  \[gr_wateruse()\] or NULL.

- reservoirs:

  \[gr_reservoirs()\] or NULL.

- human_years:

  year of each day whose human forcing (land cover, dams) applies;
  default the calendar year. Give a constant to hold the human influence
  at one year (e.g. for scenarios).

- nlayers:

  CemaNeige elevation layers.

## Value

an object of class \`gr_model\`.

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
n <- x$network
net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
                  upstream_area_km2 = n$upstream_area_km2)
m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
              hypso = x$hypso, elevation = x$elevation,
              all_gauged = TRUE, reservoirs = gr_reservoirs(x$dams))
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
m
#> gr_model: 24 units (24 parameter nodes), 1979-01-01 to 2016-12-31
#>   reservoirs: 13 (8 irrigation), 4.07 km3
```
