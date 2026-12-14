# Development tool: export one DDM30 basin of the gr4j-cemaneige-ceab project (~/GR4J) into the plain inputs of
# the package, for the reproduction tests. Run from the project directory:
#   Rscript ~/gr4jceab/tools/export_ddm30_case.R <basin> <first year> <last year> <out.rds> [cellparams.csv]
# The output holds project data (ISIMIP forcing, GRDC discharge, dam data): for local tests only, not for release.
args <- commandArgs(TRUE)
basin <- as.integer(args[1]); y0 <- as.integer(args[2]); y1 <- as.integer(args[3]); out <- args[4]
cpf <- if (length(args) >= 5) args[5] else NULL
source("R/npy.R"); source("R/irrigation.R")
forcing <- "data/forcing_cells/calib_subset_v3"
net <- read.csv("data/network/ddm30_cells.csv")
G <- read.csv("data/gauges/calib_gauges.csv", stringsAsFactors = FALSE)
G <- G[net$basin[match(G$cell, net$cell)] == basin, ]
ups <- split(net$cell, net$down)
upstream_of <- function(c) { out <- c; q <- c
  while (length(q)) { q <- unlist(ups[as.character(q)], use.names = FALSE); out <- c(out, q) }
  out }
cells <- unique(unlist(lapply(G$cell, upstream_of)))
b <- net[match(cells, net$cell), ]; b <- b[order(b$order), ]
ids <- as.character(b$cell)
dates <- seq(as.Date(sprintf("%d-01-01", y0)), as.Date(sprintf("%d-12-31", y1)), by = "day")
rows <- match(b$cell, read.csv(file.path(forcing, "subset_cells.csv"))$cell); stopifnot(!anyNA(rows))
rd <- function(v) { m <- read_cells(forcing, v, rows, as.POSIXct(dates, tz = "UTC")); colnames(m) <- ids; m }
hy <- read.csv("data/network/ddm30_hypso.csv"); hy <- hy[match(b$cell, hy$cell), ]
H <- t(as.matrix(hy[, c("z_min", sprintf("q%02d", 1:99), "z_max")])); colnames(H) <- ids
yearly <- function(f, cells_col = "cell") {          # rows cells, columns years -> years x units
  x <- read.csv(f, check.names = FALSE); x <- x[match(b$cell, x[[cells_col]]), ]
  m <- t(as.matrix(x[, -1])); colnames(m) <- ids; m[is.na(m)] <- 0; m }
groups <- KC_TABLE$group
irr <- lapply(setNames(groups, groups), function(g) {
  f <- read.csv(sprintf("data/irrigation/irr_frac_%s.csv.gz", g), check.names = FALSE)
  f <- f[f$cell %in% b$cell, ]; if (!nrow(f)) return(NULL)
  m <- t(as.matrix(f[, -1])); colnames(m) <- as.character(f$cell); m })
irr <- irr[!sapply(irr, is.null)]
cal <- read.csv("data/irrigation/irr_calendar.csv"); cal <- cal[cal$cell %in% b$cell, ]; names(cal)[names(cal) == "cell"] <- "unit"
gw <- read.csv("data/irrigation/irr_gw_frac.csv"); gw <- gw[gw$cell %in% b$cell, ]
SOC_YEAR <- NULL
dom <- wateruse(b$cell, as.POSIXct(dates, tz = "UTC"))$wc; colnames(dom) <- ids
dams <- read.csv("data/reservoirs/dams_ddm30.csv"); dams <- dams[dams$cell %in% b$cell, ]
fl <- read.csv(gzfile("data/gauges/streamflow_mm_d.csv.gz"), check.names = FALSE)
obs <- sapply(seq_len(nrow(G)), function(k)
  fl[[G$gauge_id[k]]][match(dates, as.Date(fl[[1]]))] * G$area_obs_km2[k] / G$upstream_area_km2[k])
obs <- matrix(obs, length(dates), dimnames = list(NULL, G$gauge_id))
yr <- as.integer(format(dates, "%Y"))
calm <- sapply(seq_len(nrow(G)), function(k) yr >= G$cal_start[k] & yr <= G$cal_end[k])
valm <- sapply(seq_len(nrow(G)), function(k) yr >= G$val_start[k] & yr <= G$val_end[k])
colnames(calm) <- colnames(valm) <- G$gauge_id
x <- list(
  net = data.frame(id = ids, down = ifelse(b$down %in% b$cell, as.character(b$down), NA), area_km2 = b$area_km2,
                   upstream_area_km2 = b$upstream_area_km2, lat = b$lat, lon = b$lon),
  dates = dates, precip = rd("pr") * 86400, tmean = rd("tas") - 273.15, tmin = rd("tasmin") - 273.15,
  tmax = rd("tasmax") - 273.15, hypso = H, elevation = setNames(hy$z_mean, ids),
  gauges = data.frame(gauge_id = G$gauge_id, unit = as.character(G$cell)), obs = obs, cal = calm, val = valm,
  forest = yearly("data/landuse/forest_cells_1901_2025.csv.gz"), urban = yearly("data/landuse/urban_cells_1901_2025.csv.gz"),
  irr_frac = irr, calendar = cal, gw_share = setNames(gw$gw_frac, as.character(gw$cell)), domestic = dom,
  dams = data.frame(unit = as.character(dams$cell), year = dams$year, cap_m3 = dams$cap_m3, irrigation = dams$irrigation))
# GR4J-WQ inputs: land budgets (cells x years in npz, read with reticulate-free numpy loader below), lakes, dam areas
npz <- function(f) {                                   # unzip the .npz and read the arrays with R/npy.R's header
  d <- tempfile(); utils::unzip(f, exdir = d)
  lapply(setNames(nm = sub("\\.npy$", "", list.files(d))), function(a) {
    con <- file(file.path(d, paste0(a, ".npy")), "rb"); magic <- readBin(con, "raw", 6); ver <- readBin(con, "integer", 2, size = 1)
    hl <- if (ver[1] == 1) readBin(con, "integer", 1, size = 2, signed = FALSE, endian = "little") else readBin(con, "integer", 1, size = 4, endian = "little")
    h <- rawToChar(readBin(con, "raw", hl))
    shape <- as.integer(strsplit(sub(".*'shape': \\(([0-9, ]*)\\).*", "\\1", h), ",\\s*")[[1]]); shape <- shape[!is.na(shape)]
    ty <- sub(".*'descr': '([^']+)'.*", "\\1", h); n <- prod(shape)
    v <- switch(ty, "<f4" = readBin(con, "numeric", n, size = 4, endian = "little"), "<f8" = readBin(con, "numeric", n, size = 8, endian = "little"),
                "<i8" = readBin(con, "integer", n, size = 8, endian = "little"), "<i4" = readBin(con, "integer", n, size = 4, endian = "little"),
                stop("dtype ", ty)); close(con)
    if (length(shape) == 2) matrix(v, shape[1], shape[2], byrow = TRUE) else v })
}
bud <- function(f, keys) { z <- npz(f); gi <- match(b$cell, z$cell); stopifnot(!anyNA(gi))
  lapply(setNames(nm = keys), function(k) { m <- t(z[[k]][gi, , drop = FALSE]); dimnames(m) <- list(z$year, ids); m }) }
nb <- bud("data/wq_inputs/nbudget_histsoc.npz", c("n_agri", "n_nat", "n_point"))
pb <- bud("data/wq_inputs/pbudget_histsoc.npz", c("p_agri", "p_bg", "p_point"))
lk <- read.csv("data/wq/lakes_ddm30.csv"); lk <- lk[lk$cell %in% b$cell, ]
rl <- if (file.exists("data/wq/lakes_regulated_ddm30.csv")) read.csv("data/wq/lakes_regulated_ddm30.csv") else lk[0, ]
rl <- rl[rl$cell %in% b$cell, ]
alld <- read.csv("data/reservoirs/dams_ddm30.csv"); ok <- alld$area_km2 > 0
x_wq <- list(n_agri = nb$n_agri, n_nat = nb$n_nat, n_point = nb$n_point, p_agri = pb$p_agri, p_point = pb$p_point,
             land_km2 = pb$p_bg,
             lakes = data.frame(unit = as.character(lk$cell), area_km2 = lk$lake_area_km2, volume_m3 = lk$lake_vol_mcm * 1e6),
             regulated_lakes = data.frame(unit = as.character(rl$cell), area_km2 = rl$lake_area_km2, volume_m3 = rl$lake_vol_mcm * 1e6),
             dam_area = data.frame(unit = as.character(dams$cell), year = dams$year, area_km2 = dams$area_km2, cap_m3 = dams$cap_m3),
             dam_depth = median(alld$cap_m3[ok] / (alld$area_km2[ok] * 1e6)))
x$wq <- x_wq
if (!is.null(cpf)) { cp <- read.csv(cpf); cp <- cp[match(b$cell, cp$cell), ]; cp$unit <- as.character(cp$cell); x$cellparams <- cp }
saveRDS(x, out); cat("wrote", out, length(ids), "units,", nrow(G), "gauges\n")
