# Build inst/extdata/douro.rds, the example case of the package, from the gr4j-cemaneige-ceab project (~/GR4J).
# Only redistributable inputs (licences in inst/extdata/README_douro.md). Run from the project directory:
#   Rscript ~/gr4jceab/tools/make_example_douro.R <case.rds from export_ddm30_case.R> ~/gr4jceab/inst/extdata/douro.rds
args <- commandArgs(TRUE)
x <- readRDS(args[1]); out <- args[2]
y0 <- 1979; y1 <- 2016
k <- which(as.integer(format(x$dates, "%Y")) >= y0 & as.integer(format(x$dates, "%Y")) <= y1)
yrs <- as.character(y0:y1)
r2 <- function(m, d) round(m[k, , drop = FALSE], d)
G <- read.csv("data/gauges/calib_gauges.csv", stringsAsFactors = FALSE); G <- G[match(x$gauges$gauge_id, G$gauge_id), ]
obs_caravan <- round(x$obs[k, , drop = FALSE] * G$upstream_area_km2[col(x$obs[k, , drop = FALSE])] /
                       G$area_obs_km2[col(x$obs[k, , drop = FALSE])], 3)          # back to mm/day over the GRDC area
w <- read.csv("data/irrigation/wateruse_cells.csv.gz"); w <- w[w$cell %in% as.integer(x$net$id), ]
use <- with(w, tapply(dom_wc + ind_wc, list(year, cell), sum)); use[is.na(use)] <- 0
use_y <- matrix(0, length(yrs), nrow(x$net), dimnames = list(yrs, x$net$id))
cc <- intersect(colnames(use), x$net$id); yy <- intersect(rownames(use), yrs); use_y[yy, cc] <- use[yy, cc]
for (y in setdiff(yrs, rownames(use))) use_y[y, ] <- use_y[as.character(max(as.integer(rownames(use)))), ]
d <- read.csv("data/reservoirs/dams_ddm30.csv"); d <- d[d$cell %in% as.integer(x$net$id), ]
stopifnot(all(d$id <= 7320))                                                    # GRanD v1.3 ids only (no KSU dams)
cp <- x$cellparams
ex <- list(
  network = x$net, hypso = round(x$hypso, 1), elevation = round(x$elevation, 1),
  dates = x$dates[k], precip = r2(x$precip, 2), tmean = r2(x$tmean, 2), tmin = r2(x$tmin, 2), tmax = r2(x$tmax, 2),
  gauges = data.frame(gauge_id = G$gauge_id, unit = as.character(G$cell), name = G$gauge_name, area_obs_km2 = G$area_obs_km2,
                      cal_start = G$cal_start, cal_end = G$cal_end, val_start = G$val_start, val_end = G$val_end),
  discharge = obs_caravan,
  forest = round(x$forest[yrs, ], 4), urban = round(x$urban[yrs, ], 4),
  irr_frac = lapply(x$irr_frac, function(m) round(m[yrs, , drop = FALSE], 5)), crop_calendar = x$calendar,
  water_use = round(use_y),
  dams = data.frame(unit = as.character(d$cell), name = d$name, year = d$year, cap_m3 = d$cap_m3, area_km2 = d$area_km2,
                    irrigation = d$irrigation, grand_id = d$id),
  n_agri = round(x$wq$n_agri[yrs, ]), n_nat = round(x$wq$n_nat[yrs, ]), n_point = round(x$wq$n_point[yrs, ]),
  p_point = round(x$wq$p_point[yrs, ]), land_km2 = round(x$wq$land_km2[yrs, ], 2),
  lakes = x$wq$lakes,
  params_gr4j_cemaneige_ceab = data.frame(unit = cp$unit, celerity = cp$celerity, X1 = cp$X1, X2 = cp$X2, X3 = cp$X3,
                                          X4 = cp$X4, CN1 = cp$CN1, CN2 = cp$CN2, source = cp$source))
saveRDS(ex, out, compress = "xz")
cat("wrote", out, round(file.size(out) / 1e6, 2), "MB\n")
