# Sub-basin area of each gauge

The area between a gauge and the gauges upstream of it: the units whose
first gauge downstream (themselves included) is this gauge.

## Usage

``` r
gr_subbasin_area(net, gauge_units)
```

## Arguments

- net:

  a \[gr_network()\].

- gauge_units:

  unit ids of the gauges.

## Value

named vector (by gauge unit) of km2.
