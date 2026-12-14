# Land-cover options

Land-cover options

## Usage

``` r
gr_landcover(
  forest = NULL,
  urban = NULL,
  kc_forest = 1.2,
  urban_direct = 0.5,
  urban_min = 0.01
)
```

## Arguments

- forest, urban:

  yearly fractions of the unit area (matrices years x units, row names =
  years), or NULL.

- kc_forest:

  crop coefficient of forest.

- urban_direct:

  share of the rain on urban land that runs off directly.

- urban_min:

  smallest urban fraction that gets a direct-runoff node.

## Value

a list of land-cover options for \[gr_setup()\].

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
lc <- gr_landcover(forest = x$forest, urban = x$urban)
```
