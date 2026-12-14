# Oudin potential evapotranspiration (airGR::PE_Oudin)

Oudin potential evapotranspiration (airGR::PE_Oudin)

## Usage

``` r
pet_oudin(doy, lat, tmean)
```

## Arguments

- doy:

  day of year.

- lat:

  latitude (degrees); scalar or the length of \`doy\`.

- tmean:

  daily mean air temperature (deg C).

## Value

PET in mm/day.

## Examples

``` r
pet_oudin(doy = 180, lat = 41, tmean = 22)
#> [1] 4.695497
```
