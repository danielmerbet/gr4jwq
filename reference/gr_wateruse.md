# Water-use options

Water use is net abstraction: only the consumptive use leaves the river
of the unit; the return flow (withdrawal - consumption) stays in it
(WaterGAP, Doell et al. 2012, J. Geodyn. 59-60, 143). The abstraction
never exceeds the water in the river (airGRiwrm Diversion node, Qmin =
0); the actual abstraction is reported.

## Usage

``` r
gr_wateruse(irrigation = NULL, gw_share = NULL, other = NULL)
```

## Arguments

- irrigation:

  net irrigation requirement, mm/day over the unit (matrix days x units,
  e.g. \[irrigation_need()\]), or NULL.

- gw_share:

  share of irrigation supplied from groundwater per unit (named vector;
  missing units 0). Only the surface-water share leaves the river.

- other:

  other consumptive use from the river (domestic, industry, ...), m3/day
  (matrix days x units), or NULL.

## Value

a list of water-use options for \[gr_setup()\].

## Examples

``` r
use <- matrix(2e4, 10, 1, dimnames = list(NULL, "u1"))   # m3/day
wu <- gr_wateruse(other = use)
```
