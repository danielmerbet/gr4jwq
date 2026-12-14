# Potential evapotranspiration (mm/day) from daily temperature.
#
# pet_hargreaves(): Hargreaves & Samani (1985), Appl. Eng. Agric. 1(2), 96-99, in the FAO-56 form
#   (Allen et al. 1998, FAO Irrigation and Drainage Paper 56, eq. 52):
#   PET = 0.0023 * Ra * (Tmean + 17.8) * sqrt(Tmax - Tmin), Ra in mm/day (= 0.408 * MJ m-2 day-1).
#   Ra: extraterrestrial radiation, FAO-56 eqs. 21-25 (checked: FAO-56 example 8, 32.2 MJ m-2 d-1).
# pet_oudin(): Oudin et al. (2005), J. Hydrol. 303, 290-306, the airGR implementation (airGR::PE_Oudin).

ra_fao56 <- function(doy, lat) {          # MJ m-2 day-1
  phi <- lat * pi / 180
  dr  <- 1 + 0.033 * cos(2 * pi * doy / 365)
  dec <- 0.409 * sin(2 * pi * doy / 365 - 1.39)
  ws  <- acos(pmin(1, pmax(-1, -tan(phi) * tan(dec))))
  24 * 60 / pi * 0.0820 * dr * (ws * sin(phi) * sin(dec) + cos(phi) * cos(dec) * sin(ws))
}

#' Hargreaves-Samani potential evapotranspiration (FAO-56 form)
#' @param doy day of year.
#' @param lat latitude (degrees); scalar or the length of `doy`.
#' @param tmean,tmin,tmax daily mean, minimum and maximum air temperature (deg C).
#' @return PET in mm/day.
#' @examples
#' pet_hargreaves(doy = 180, lat = 41, tmean = 22, tmin = 14, tmax = 30)
#' @export
pet_hargreaves <- function(doy, lat, tmean, tmin, tmax) {
  ra <- 0.408 * ra_fao56(doy, lat)
  pmax(0, 0.0023 * ra * (tmean + 17.8) * sqrt(pmax(0, tmax - tmin)))
}

#' Oudin potential evapotranspiration (airGR::PE_Oudin)
#' @inheritParams pet_hargreaves
#' @param tmean daily mean air temperature (deg C).
#' @return PET in mm/day.
#' @examples
#' pet_oudin(doy = 180, lat = 41, tmean = 22)
#' @export
pet_oudin <- function(doy, lat, tmean) {
  airGR::PE_Oudin(JD = doy, Temp = tmean, Lat = lat, LatUnit = "deg")
}

# PET matrix (days x units) for a network and forcing
pet_matrix <- function(method, dates, net, Ta, Tn = NULL, Tx = NULL) {
  doy <- as.numeric(format(dates, "%j"))
  E <- sapply(seq_len(nrow(net)), function(k)
    if (method == "hargreaves") pet_hargreaves(doy, net$lat[k], Ta[, k], Tn[, k], Tx[, k])
    else pet_oudin(doy, net$lat[k], Ta[, k]))
  matrix(E, length(dates), dimnames = list(NULL, net$id))
}
