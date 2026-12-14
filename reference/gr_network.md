# Build a river network

Build a river network

## Usage

``` r
gr_network(
  id,
  down,
  area_km2,
  lat,
  lon,
  length_km = NULL,
  upstream_area_km2 = NULL
)
```

## Arguments

- id:

  unit identifiers (anything that converts to character; must be
  unique).

- down:

  identifier of the next unit downstream, \`NA\` at outlets.

- area_km2:

  area of each unit (km2), its own area, not the upstream area.

- lat, lon:

  unit centre (degrees); used for the routing length when \`length_km\`
  is missing and for PET.

- length_km:

  routing length to the next unit (km). Default: great-circle distance
  between centres.

- upstream_area_km2:

  upstream area of each unit including itself. Default: computed from
  \`area_km2\`. Give it when an external value must be kept (e.g. the
  DDM30 table), so results match that set-up exactly.

## Value

a data.frame of class \`gr_network\`, rows in the order given.

## Examples

``` r
net <- gr_network(id = c("a", "b", "c"), down = c("c", "c", NA), area_km2 = c(800, 600, 500),
                  lat = c(41.0, 41.4, 41.2), lon = c(-4.0, -3.6, -3.2))
net
#>   id down area_km2 upstream_area_km2  lat  lon length_km
#> 1  a    c      800               800 41.0 -4.0  70.62639
#> 2  b    c      600               600 41.4 -3.6  40.13867
#> 3  c <NA>      500              1900 41.2 -3.2        NA
```
