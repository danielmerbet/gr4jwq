# Hargreaves-Samani potential evapotranspiration (FAO-56 form)

Hargreaves-Samani potential evapotranspiration (FAO-56 form)

## Usage

``` r
pet_hargreaves(doy, lat, tmean, tmin, tmax)
```

## Arguments

- doy:

  day of year.

- lat:

  latitude (degrees); scalar or the length of \`doy\`.

- tmean, tmin, tmax:

  daily mean, minimum and maximum air temperature (deg C).

## Value

PET in mm/day.

## Examples

``` r
pet_hargreaves(doy = 180, lat = 41, tmean = 22, tmin = 14, tmax = 30)
#> [1] 6.23669
```
