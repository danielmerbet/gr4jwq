# Net irrigation requirement

Net irrigation requirement

## Usage

``` r
irrigation_need(
  P,
  E,
  dates,
  irr_frac,
  calendar,
  years = as.integer(format(dates, "%Y")),
  kc_table = KC_TABLE
)
```

## Arguments

- P, E:

  daily precipitation and reference PET (mm/day), matrices days x units
  (column names = unit ids).

- dates:

  daily dates.

- irr_frac:

  named list, one element per crop group of \`kc_table\`: irrigated
  fraction of the unit area, matrix years x units (row names = years,
  column names = unit ids; units may be a subset).

- calendar:

  data.frame unit, group, plant, mature (day of year) for seasonal
  crops.

- years:

  year of each day whose irrigated area applies (default: the calendar
  year).

- kc_table:

  crop table, default \[KC_TABLE\].

## Value

matrix days x units, mm/day over the whole unit; attribute "irrigated" =
irrigated fraction.

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
d <- x$dates; doy <- as.numeric(format(d, "%j"))
E0 <- sapply(seq_len(nrow(x$network)), function(j)
  pet_hargreaves(doy, x$network$lat[j], x$tmean[, j], x$tmin[, j], x$tmax[, j]))
colnames(E0) <- x$network$id
irr <- irrigation_need(x$precip, E0, d, x$irr_frac, x$crop_calendar)
summary(colMeans(irr) * 365)   # mm/yr over each unit
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>   0.000   0.000   7.882  25.177  29.776 157.279 
```
