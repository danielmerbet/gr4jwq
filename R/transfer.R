# Parameters for every unit from calibrated gauges, and river temperature.

#' Sub-basin area of each gauge
#'
#' The area between a gauge and the gauges upstream of it: the units whose first gauge downstream (themselves
#' included) is this gauge.
#' @param net a [gr_network()].
#' @param gauge_units unit ids of the gauges.
#' @return named vector (by gauge unit) of km2.
#' @export
gr_subbasin_area <- function(net, gauge_units) {
  d <- donor_of(net, gauge_units)
  a <- tapply(net$area_km2[!is.na(d)], d[!is.na(d)], sum)
  stats::setNames(as.numeric(a[as.character(gauge_units)]), gauge_units)
}

donor_of <- function(net, gauge_units) {     # first gauge downstream of each unit (itself included), NA if none
  dn <- match(net$down, net$id); g <- net$id %in% gauge_units
  sapply(seq_len(nrow(net)), function(k) {
    x <- k; while (!is.na(x) && !g[x]) x <- dn[x]
    if (is.na(x)) NA_character_ else net$id[x]
  })
}

#' Parameters for every unit from calibrated gauges ("hybrid" field)
#'
#' A unit with a calibrated gauge downstream takes that gauge's parameters, with X4 scaled by
#' (unit area / gauge sub-basin area)^0.3 (Lobligeois 2014, as airGRiwrm's transfer to ungauged nodes; at least 0.5)
#' and the gauge's celerity. Other units take `fallback` (e.g. a regression on catchment descriptors).
#' @param net a [gr_network()].
#' @param gauge_params data.frame unit, celerity (NA for headwater gauges), X1, X2, X3, X4, CN1, CN2, and
#'   area_km2 = the gauge's sub-basin area (default [gr_subbasin_area()]).
#' @param fallback data.frame unit, celerity, X1..CN2 for units without a gauge downstream, or NULL.
#' @return data.frame unit, celerity, X1..CN2, source ("gauge" or "fallback"), donor (gauge unit) for [gr_param_table()].
#' @examples
#' net <- gr_network(c("a", "b", "c"), c("c", "c", NA), c(800, 600, 500),
#'                   lat = c(41, 41.4, 41.2), lon = c(-4, -3.6, -3.2))
#' gp <- data.frame(unit = "c", celerity = 1.2, X1 = 350, X2 = -0.5, X3 = 60, X4 = 1.8,
#'                  CN1 = 0.4, CN2 = 3)
#' gr_transfer(net, gp)
#' @export
gr_transfer <- function(net, gauge_params, fallback = NULL) {
  gp <- gauge_params; gp$unit <- as.character(gp$unit)
  if (is.null(gp$area_km2)) gp$area_km2 <- gr_subbasin_area(net, gp$unit)[gp$unit]
  d <- donor_of(net, gp$unit)
  pn <- c("celerity", "X1", "X2", "X3", "X4", "CN1", "CN2")
  out <- data.frame(unit = net$id, matrix(NA_real_, nrow(net), 7, dimnames = list(NULL, pn)), source = NA_character_,
                    donor = d, stringsAsFactors = FALSE)
  if (!is.null(fallback)) {
    f <- fallback[match(net$id, as.character(fallback$unit)), pn]; ok <- !is.na(f$X1)
    out[ok, pn] <- f[ok, ]; out$source[ok] <- "fallback"
  }
  k <- which(!is.na(d)); g <- gp[match(d[k], gp$unit), ]
  out[k, c("X1", "X2", "X3", "CN1", "CN2")] <- g[, c("X1", "X2", "X3", "CN1", "CN2")]
  out$X4[k] <- pmax(0.5, g$X4 * (net$area_km2[k] / g$area_km2)^0.3)
  hc <- is.finite(g$celerity); out$celerity[k[hc]] <- g$celerity[hc]
  out$source[k] <- "gauge"
  out
}

#' Default river temperature regression (GRQA v1.4, 1981-2025, by Koppen-Geiger main group)
#'
#' Least squares on 19,865 sites; 5-fold cross-validation RMSE over sites 2.4 (A), 3.5 (B), 2.4 (C), 2.7 (D+E) deg C.
#' @format data.frame: group (Koppen-Geiger main group), a (deg C), b, k (days of the air temperature mean).
#' @export
TRIVER_COEF <- data.frame(group = c("A", "B", "C", "D"), a = c(8.5065, 4.6407, 3.0273, 2.6172),
                          b = c(0.7105, 0.7943, 0.8392, 0.8261), k = c(3L, 3L, 5L, 5L))

#' River water temperature from air temperature
#'
#' T_river = max(0, a + b Ta_k), Ta_k = k-day trailing mean air temperature (the first k-1 days use the days
#' available). Default coefficients: regional regressions fitted to GRQA v1.4 river temperatures (19,865 sites,
#' 1981-2025) by Koppen-Geiger main group: A tropical, B arid, C temperate, D cold + E polar. Supply your own
#' `coef` (columns group, a, b, k) for a local fit.
#' @param tas daily air temperature (deg C), matrix days x units.
#' @param group Koppen-Geiger main group of each unit ("A", "B", "C", "D" or "E").
#' @param coef data.frame group, a, b, k.
#' @return matrix days x units, deg C.
#' @examples
#' tas <- matrix(10 + 10 * sin(seq(0, 6, length.out = 365)), 365, 1)
#' summary(river_temperature(tas, "C")[, 1])
#' @export
river_temperature <- function(tas, group, coef = TRIVER_COEF) {
  stopifnot(length(group) == ncol(tas))
  g <- ifelse(group == "E", "D", group)
  out <- tas
  for (j in seq_len(ncol(tas))) {
    cf <- coef[coef$group == g[j], ]; if (nrow(cf) != 1) stop("no coefficients for group ", g[j])
    cs <- cumsum(c(0, tas[, j])); i1 <- seq_len(nrow(tas)); i0 <- pmax(i1 - cf$k, 0)
    out[, j] <- pmax(0, cf$a + cf$b * (cs[i1 + 1] - cs[i0 + 1]) / (i1 - i0))
  }
  out
}
