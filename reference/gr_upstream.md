# Units upstream of a unit (itself included)

Units upstream of a unit (itself included)

## Usage

``` r
gr_upstream(net, unit)
```

## Arguments

- net:

  a \`gr_network\`.

- unit:

  one unit id.

## Value

character vector of unit ids.

## Examples

``` r
net <- gr_network(c("a", "b", "c"), c("c", "c", NA), c(800, 600, 500),
                  lat = c(41, 41.4, 41.2), lon = c(-4, -3.6, -3.2))
gr_upstream(net, "c")
#> [1] "c" "a" "b"
```
