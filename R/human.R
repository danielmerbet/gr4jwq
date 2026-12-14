# Direct human influence: land cover, irrigation and water use. All inputs are plain tables; yearly data are
# matrices years x units with the years as row names.

#' Expand yearly values to days
#'
#' @param m matrix years x units, row names = years.
#' @param years year of each day whose values apply (e.g. the calendar year, or a fixed year for a
#'   fixed-human-forcing run). Years outside the rows take the nearest available year.
#' @return matrix days x units.
#' @examples
#' m <- matrix(c(0.1, 0.2), 2, 1, dimnames = list(c("2000", "2001"), "u1"))
#' yearly_to_daily(m, c(1999, 2000, 2001, 2002))
#' @export
yearly_to_daily <- function(m, years) {
  yr <- as.integer(rownames(m)); stopifnot(!anyNA(yr))
  y <- pmin(pmax(years, min(yr)), max(yr))
  out <- m[match(y, yr), , drop = FALSE]
  if (anyNA(out)) stop("yearly table has gaps: every year between its first and last row is needed")
  rownames(out) <- NULL
  out
}

# Land cover (applied in gr_setup):
# - forest: land-cover crop coefficient on the reference PET (FAO-56 ETc = Kc ET0): GR4J gets
#   ET0 x (1 + (kc_forest - 1) x forest fraction); kc_forest = 1.2 was chosen on observed discharge at 47 gauges
#   that lost forest; short vegetation Kc = 1.
# - urban: urban_direct (0.5, WaterGAP 2.2d, Mueller Schmied et al. 2021, GMD 14, 1037, sect. 4.4.3) of the rain on
#   the urban fraction runs off directly to the river of the unit; units whose urban fraction stays below urban_min
#   get no direct-runoff node.

#' Land-cover options
#' @param forest,urban yearly fractions of the unit area (matrices years x units, row names = years), or NULL.
#' @param kc_forest crop coefficient of forest.
#' @param urban_direct share of the rain on urban land that runs off directly.
#' @param urban_min smallest urban fraction that gets a direct-runoff node.
#' @return a list of land-cover options for [gr_setup()].
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' lc <- gr_landcover(forest = x$forest, urban = x$urban)
#' @export
gr_landcover <- function(forest = NULL, urban = NULL, kc_forest = 1.2, urban_direct = 0.5, urban_min = 0.01)
  list(forest = forest, urban = urban, kc_forest = kc_forest, urban_direct = urban_direct, urban_min = urban_min)

# --- irrigation -----------------------------------------------------------------------------------------------
# Net irrigation requirement (consumptive use), Doell & Siebert (2002, WRR 38, 1037, eqs. 1-2):
#   Inet = max(0, Kc * ET0 - Peff), Peff from the 10-day mean precipitation P10 (3-day mean for rice),
#   Peff = P10 (4.17 - 0.2 P10) / 4.17 for P10 < 8.3 mm/d, 4.17 + 0.1 P10 otherwise (USDA SCS, Smith 1992).
# Crop coefficients FAO-56 (Allen et al. 1998, Table 12; stage lengths Table 11, scaled to the crop calendar).

#' Default crop table (FAO-56 crop coefficients and stage lengths)
#'
#' Groups follow the GGCMI crop groups. kc_ini where Table 12 gives only group values: cereals 0.3,
#' legumes 0.4, roots and tubers 0.5, oil crops 0.35; perennials (c3per, c4per) irrigated all year with a constant
#' Kc. p_days: days of the trailing precipitation mean in Peff (3 for rice).
#' @importFrom utils read.csv
#' @format data.frame: group, kc_ini, kc_mid, kc_end (crop coefficients), l_ini, l_dev, l_mid, l_late (stage lengths,
#'   days), p_days (days of the precipitation mean).
#' @export
KC_TABLE <- utils::read.csv(text = "
group,kc_ini,kc_mid,kc_end,l_ini,l_dev,l_mid,l_late,p_days
wwh,0.30,1.15,0.25,20,60,70,30,10
swh,0.30,1.15,0.25,20,60,70,30,10
mai,0.30,1.20,0.60,30,50,60,40,10
ri1,1.05,1.20,0.90,30,30,60,30,3
sor,0.30,1.05,0.55,20,35,40,30,10
bea,0.40,1.15,0.35,20,30,40,20,10
pot,0.50,1.15,0.75,25,30,45,30,10
cas,0.30,0.80,0.30,20,40,90,60,10
soy,0.40,1.15,0.50,15,15,40,15,10
nut,0.40,1.15,0.60,25,35,45,25,10
sun,0.35,1.075,0.35,25,35,45,25,10
rap,0.35,1.075,0.35,25,35,45,25,10
veg,0.70,1.05,0.95,30,50,60,40,10
c3per,0.70,0.70,0.70,1,0,0,0,10
c4per,1.02,1.02,1.02,1,0,0,0,10
", strip.white = TRUE)

kc_curve <- function(k, plant = NA, mature = NA) {           # Kc on day of year 1..366; 0 outside the season
  if (is.na(plant)) return(rep(k$kc_ini, 366))
  L <- (mature - plant) %% 365; if (L == 0) L <- 365
  b <- cumsum(c(k$l_ini, k$l_dev, k$l_mid, k$l_late)); b <- b / b[4]
  t <- ((1:366 - plant) %% 365) / L
  ifelse(t < b[1], k$kc_ini,
  ifelse(t < b[2], k$kc_ini + (k$kc_mid - k$kc_ini) * (t - b[1]) / (b[2] - b[1]),
  ifelse(t < b[3], k$kc_mid,
  ifelse(t < 1, k$kc_mid + (k$kc_end - k$kc_mid) * (t - b[3]) / (1 - b[3]), 0))))
}

peff <- function(P, n) {
  Pm <- apply(P, 2, function(x) { s <- stats::filter(x, rep(1 / n, n), sides = 1); s[is.na(s)] <- x[is.na(s)]; s })
  Pm <- matrix(Pm, nrow(P))
  ifelse(Pm < 8.3, Pm * (4.17 - 0.2 * Pm) / 4.17, 4.17 + 0.1 * Pm)
}

#' Net irrigation requirement
#'
#' @param P,E daily precipitation and reference PET (mm/day), matrices days x units (column names = unit ids).
#' @param dates daily dates.
#' @param irr_frac named list, one element per crop group of `kc_table`: irrigated fraction of the unit area,
#'   matrix years x units (row names = years, column names = unit ids; units may be a subset).
#' @param calendar data.frame unit, group, plant, mature (day of year) for seasonal crops.
#' @param years year of each day whose irrigated area applies (default: the calendar year).
#' @param kc_table crop table, default [KC_TABLE].
#' @return matrix days x units, mm/day over the whole unit; attribute "irrigated" = irrigated fraction.
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' d <- x$dates; doy <- as.numeric(format(d, "%j"))
#' E0 <- sapply(seq_len(nrow(x$network)), function(j)
#'   pet_hargreaves(doy, x$network$lat[j], x$tmean[, j], x$tmin[, j], x$tmax[, j]))
#' colnames(E0) <- x$network$id
#' irr <- irrigation_need(x$precip, E0, d, x$irr_frac, x$crop_calendar)
#' summary(colMeans(irr) * 365)   # mm/yr over each unit
#' @export
irrigation_need <- function(P, E, dates, irr_frac, calendar, years = as.integer(format(dates, "%Y")),
                            kc_table = KC_TABLE) {
  units <- colnames(P); doy <- as.integer(format(dates, "%j"))
  out <- matrix(0, length(dates), length(units), dimnames = list(NULL, units)); area <- out
  pe <- list(); for (n in unique(kc_table$p_days)) pe[[as.character(n)]] <- peff(P, n)
  for (g in intersect(kc_table$group, names(irr_frac))) {
    f <- irr_frac[[g]]; m <- match(units, colnames(f)); have <- which(!is.na(m))
    if (!length(have)) next
    F <- yearly_to_daily(f[, m[have], drop = FALSE], years)
    if (!any(F > 0)) next
    k <- kc_table[kc_table$group == g, ]; cg <- calendar[calendar$group == g, ]
    Pe <- pe[[as.character(k$p_days)]]
    for (jj in seq_along(have)) {
      j <- have[jj]; if (!any(F[, jj] > 0)) next
      r <- match(units[j], as.character(cg$unit))
      kc <- if (k$l_dev == 0) kc_curve(k) else if (is.na(r)) next else kc_curve(k, cg$plant[r], cg$mature[r])
      out[, j] <- out[, j] + F[, jj] * pmax(0, kc[doy] * E[, j] - Pe[, j])
      area[, j] <- area[, j] + F[, jj]
    }
  }
  attr(out, "irrigated") <- area
  out
}

#' Water-use options
#'
#' Water use is net abstraction: only the consumptive use leaves the river of the unit; the return flow
#' (withdrawal - consumption) stays in it (WaterGAP, Doell et al. 2012, J. Geodyn. 59-60, 143). The abstraction
#' never exceeds the water in the river (airGRiwrm Diversion node, Qmin = 0); the actual abstraction is reported.
#' @param irrigation net irrigation requirement, mm/day over the unit (matrix days x units, e.g. [irrigation_need()]),
#'   or NULL.
#' @param gw_share share of irrigation supplied from groundwater per unit (named vector; missing units 0). Only the
#'   surface-water share leaves the river.
#' @param other other consumptive use from the river (domestic, industry, ...), m3/day (matrix days x units), or NULL.
#' @return a list of water-use options for [gr_setup()].
#' @examples
#' use <- matrix(2e4, 10, 1, dimnames = list(NULL, "u1"))   # m3/day
#' wu <- gr_wateruse(other = use)
#' @export
gr_wateruse <- function(irrigation = NULL, gw_share = NULL, other = NULL)
  list(irrigation = irrigation, gw_share = gw_share, other = other)
