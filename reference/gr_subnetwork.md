# Keep the units upstream of the given outlets

Keep the units upstream of the given outlets

## Usage

``` r
gr_subnetwork(net, outlets)
```

## Arguments

- net:

  a \`gr_network\`.

- outlets:

  unit ids.

## Value

a \`gr_network\` with the units upstream of the outlets.

## Examples

``` r
net <- gr_network(c("a", "b", "c"), c("c", "c", NA), c(800, 600, 500),
                  lat = c(41, 41.4, 41.2), lon = c(-4, -3.6, -3.2))
gr_subnetwork(net, "a")
#>   id down area_km2 upstream_area_km2 lat lon length_km
#> 1  a <NA>      800               800  41  -4        NA
```
