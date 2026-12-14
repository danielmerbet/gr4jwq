# Nutrient inputs for GR4J-WQ

All yearly tables are matrices years x units (row names = years, column
names = unit ids, kg/yr).

## Usage

``` r
wq_inputs(
  n_agri,
  n_nat,
  n_point,
  p_agri,
  p_point,
  land_km2 = NULL,
  lakes = NULL,
  regulated_lakes = NULL,
  dam_area = NULL,
  dam_depth = 17.5
)
```

## Arguments

- n_agri, n_nat, n_point:

  N on agricultural land, N on natural land, N point sources (sewage
  etc.).

- p_agri, p_point:

  P on agricultural land, P point sources.

- land_km2:

  land area of each unit (km2) for the P background source: named vector
  or yearly matrix; default the unit area.

- lakes:

  data.frame unit, area_km2, volume_m3: lakes on the river of the unit
  (e.g. HydroLAKES \>= 50 km2).

- regulated_lakes:

  the same for natural lakes regulated by a dam in the unit (treated as
  a mixed lake with the dam's release as outflow).

- dam_area:

  data.frame unit, year, area_km2 (surface area of each dam, for
  reservoir retention); missing areas are capacity / \`dam_depth\` when
  \`cap_m3\` is given.

- dam_depth:

  mean depth (m) for dams without an area (17.5 m: median capacity/area
  of the GRanD dams).

## Value

a list of inputs for \[gr4jwq()\].

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
inp <- wq_inputs(x$n_agri, x$n_nat, x$n_point, p_agri = x$p_point * 0, p_point = x$p_point,
                 land_km2 = x$land_km2, lakes = x$lakes)
```
