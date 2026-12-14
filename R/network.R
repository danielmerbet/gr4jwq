# River network of spatial units (grid cells, sub-basins, ...).

#' Build a river network
#'
#' @param id unit identifiers (anything that converts to character; must be unique).
#' @param down identifier of the next unit downstream, `NA` at outlets.
#' @param area_km2 area of each unit (km2), its own area, not the upstream area.
#' @param lat,lon unit centre (degrees); used for the routing length when `length_km` is missing and for PET.
#' @param length_km routing length to the next unit (km). Default: great-circle distance between centres.
#' @param upstream_area_km2 upstream area of each unit including itself. Default: computed from `area_km2`.
#'   Give it when an external value must be kept (e.g. the DDM30 table), so results match that set-up exactly.
#' @return a data.frame of class `gr_network`, rows in the order given.
#' @examples
#' net <- gr_network(id = c("a", "b", "c"), down = c("c", "c", NA), area_km2 = c(800, 600, 500),
#'                   lat = c(41.0, 41.4, 41.2), lon = c(-4.0, -3.6, -3.2))
#' net
#' @export
gr_network <- function(id, down, area_km2, lat, lon, length_km = NULL, upstream_area_km2 = NULL) {
  id <- as.character(id); down <- as.character(down); down[down %in% c("", "NA")] <- NA
  n <- length(id)
  stopifnot(!anyDuplicated(id), length(down) == n, length(area_km2) == n, length(lat) == n, length(lon) == n,
            all(is.na(down) | down %in% id), all(area_km2 > 0))
  dn <- match(down, id)
  if (is.null(length_km))
    length_km <- ifelse(is.na(dn), NA_real_, haversine(lat, lon, lat[dn], lon[dn]))
  length_km[is.na(dn)] <- NA_real_
  ord <- topo_order(id, down)
  if (is.null(upstream_area_km2)) {
    ua <- area_km2
    for (k in ord) if (!is.na(dn[k])) ua[dn[k]] <- ua[dn[k]] + ua[k]
    upstream_area_km2 <- ua
  }
  net <- data.frame(id = id, down = down, area_km2 = area_km2, upstream_area_km2 = upstream_area_km2,
                    lat = lat, lon = lon, length_km = length_km, stringsAsFactors = FALSE)
  structure(net, class = c("gr_network", "data.frame"))
}

haversine <- function(la1, lo1, la2, lo2) {
  p <- pi / 180; a <- sin((la2 - la1) * p / 2)^2 + cos(la1 * p) * cos(la2 * p) * sin((lo2 - lo1) * p / 2)^2
  2 * 6371.0072 * asin(sqrt(a))
}

# indices in upstream-to-downstream order; stops on loops
topo_order <- function(id, down) {
  dn <- match(down, id); nup <- tabulate(dn[!is.na(dn)], length(id))
  q <- which(nup == 0); out <- integer(0)
  while (length(q)) {
    k <- q[1]; q <- q[-1]; out <- c(out, k)
    d <- dn[k]
    if (!is.na(d)) { nup[d] <- nup[d] - 1; if (nup[d] == 0) q <- c(q, d) }
  }
  if (length(out) != length(id)) stop("the network has a loop")
  out
}

#' Units upstream of a unit (itself included)
#' @param net a `gr_network`.
#' @param unit one unit id.
#' @return character vector of unit ids.
#' @examples
#' net <- gr_network(c("a", "b", "c"), c("c", "c", NA), c(800, 600, 500),
#'                   lat = c(41, 41.4, 41.2), lon = c(-4, -3.6, -3.2))
#' gr_upstream(net, "c")
#' @export
gr_upstream <- function(net, unit) {
  ups <- split(net$id, net$down); out <- q <- as.character(unit)
  while (length(q)) { q <- unlist(ups[q], use.names = FALSE); out <- c(out, q) }
  out
}

#' Keep the units upstream of the given outlets
#' @param net a `gr_network`.
#' @param outlets unit ids.
#' @return a `gr_network` with the units upstream of the outlets.
#' @examples
#' net <- gr_network(c("a", "b", "c"), c("c", "c", NA), c(800, 600, 500),
#'                   lat = c(41, 41.4, 41.2), lon = c(-4, -3.6, -3.2))
#' gr_subnetwork(net, "a")
#' @export
gr_subnetwork <- function(net, outlets) {
  keep <- unique(unlist(lapply(outlets, function(u) gr_upstream(net, u))))
  s <- net[net$id %in% keep, ]
  s$down[!s$down %in% s$id] <- NA; s$length_km[is.na(s$down)] <- NA
  structure(s, class = c("gr_network", "data.frame"))
}
