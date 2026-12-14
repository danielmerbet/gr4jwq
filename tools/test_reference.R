# Development test: the package reproduces the project's R/calibrate.R on an exported basin.
#   Rscript tools/test_reference.R <case.rds> <ref dir A (fixed parameters, --isimip)> [<ref dir B (calibration)>]
args <- commandArgs(TRUE)
suppressMessages(library(gr4jceab))
x <- readRDS(args[1])
sub_days <- function(y0, y1) which(as.integer(format(x$dates, "%Y")) >= y0 & as.integer(format(x$dates, "%Y")) <= y1)
setup <- function(k, gauges = NULL, all = FALSE) {
  d <- x$dates[k]; hy <- pmax(as.integer(format(d, "%Y")), 1901L)
  P <- x$precip[k, ]; E <- pet_hargreaves  # placeholder to keep names short
  net <- gr_network(x$net$id, x$net$down, x$net$area_km2, x$net$lat, x$net$lon,
                    upstream_area_km2 = x$net$upstream_area_km2)
  E0 <- sapply(seq_len(nrow(net)), function(j) pet_hargreaves(as.numeric(format(d, "%j")), net$lat[j], x$tmean[k, j],
                                                              x$tmin[k, j], x$tmax[k, j]))
  colnames(E0) <- net$id
  irr <- irrigation_need(x$precip[k, ], E0, d, x$irr_frac, x$calendar, years = hy)
  gr_setup(net, d, x$precip[k, ], x$tmean[k, ], x$tmin[k, ], x$tmax[k, ], hypso = x$hypso, elevation = x$elevation,
           gauges = gauges, all_gauged = all,
           landcover = gr_landcover(forest = x$forest, urban = x$urban),
           wateruse = gr_wateruse(irrigation = irr, gw_share = x$gw_share, other = x$domestic[k, ]),
           reservoirs = gr_reservoirs(x$dams), human_years = hy)
}

# --- A: every unit with its own parameters, 1981-2019 (3 warm-up years) ---------------------------------
k <- sub_days(1978, 2019)
m <- setup(k, all = TRUE); print(m)
r <- gr_run(m, gr_param_table(m, x$cellparams), warmup_years = 3, outputs = "all")
o <- gr_outputs(r)
dA <- file.path(args[2], list.files(args[2], pattern = "^basin_")[1], "isimip")
cells <- readLines(file.path(dA, "cells.txt")); nd <- length(readLines(file.path(dA, "dates.txt")))
rdb <- function(v) matrix(readBin(file.path(dA, sprintf("%s_daily.bin", v)), "numeric", nd * length(cells), size = 4),
                          nd, byrow = TRUE, dimnames = list(NULL, cells))
cmp <- function(name, a, b) {
  b <- b[, colnames(a)]; d <- max(abs(a - b) / pmax(abs(b), 1e-3))
  cat(sprintf("A %-12s max relative difference %.2e %s\n", name, d, if (d < 1e-5) "OK" else "DIFFERENT"))
  d < 1e-5
}
ok <- c(cmp("dis", o$dis, rdb("dis")), cmp("qtot", o$qtot / 86400, rdb("qtot")),
        cmp("abstraction", o$abstraction, rdb("abstraction")), cmp("resstor", o$resstor, rdb("resstor")),
        cmp("resout", o$resout, rdb("resout")))
dk <- r$model$dates[r$run]
sA <- read.csv(file.path(args[2], list.files(args[2], pattern = "^basin_")[1], "scores.csv"))
for (g in seq_len(nrow(x$gauges))) {
  u <- x$gauges$unit[g]; q <- gr_discharge(r, u, "mm")[, 1]
  val <- kge(q, ifelse(x$val[k, g][m$dates %in% m$dates], x$obs[k, g], NA)[r$run])
  cat(sprintf("A %s KGE' val package %.4f, reference %.4f\n", x$gauges$gauge_id[g], val[["KGE"]],
              sA$KGE_val[sA$gauge_id == x$gauges$gauge_id[g]]))
}

# --- A, water quality: compare with the Python GR4J-WQ on the reference hydrology (<ref A>/../wqA) -----------
wqdir <- file.path(dirname(args[2]), "wqA")
if (!is.null(x$wq) && dir.exists(wqdir)) {
  w <- x$wq
  wq <- gr4jwq(r, wq_inputs(w$n_agri, w$n_nat, w$n_point, w$p_agri, w$p_point, land_km2 = w$land_km2, lakes = w$lakes,
                            regulated_lakes = w$regulated_lakes, dam_area = w$dam_area, dam_depth = w$dam_depth))
  npy <- function(f) {                                   # float32 2-D .npy
    con <- file(f, "rb"); on.exit(close(con)); readBin(con, "raw", 8)
    hl <- readBin(con, "integer", 1, size = 2, signed = FALSE, endian = "little"); h <- rawToChar(readBin(con, "raw", hl))
    sh <- as.integer(strsplit(sub(".*'shape': \\(([0-9, ]+)\\).*", "\\1", h), ",\\s*")[[1]])
    matrix(readBin(con, "numeric", prod(sh), size = 4, endian = "little"), sh[1], sh[2], byrow = TRUE)
  }
  wc <- readLines(file.path(wqdir, "cells.txt"))
  for (v in c("tn_load", "tn_conc", "tp_load", "tp_conc", "tn_local", "tp_local")) {
    ref <- npy(file.path(wqdir, paste0(v, ".npy"))); colnames(ref) <- wc
    el <- if (substr(v, 2, 2) == "n") "N" else "P"; what <- sub("^t[np]_", "", v)
    a <- wq[[el]][[what]][, wc]; fin <- is.finite(ref) & is.finite(a)
    d <- max(abs(a[fin] - ref[fin]) / pmax(abs(ref[fin]), 1e-6))
    cat(sprintf("WQ %-9s max relative difference %.2e (%d values; NaN pattern %s) %s\n", v, d, sum(fin),
                if (identical(is.finite(ref), is.finite(a))) "same" else "DIFFERENT", if (d < 1e-4) "OK" else "DIFFERENT"))
    ok <- c(ok, d < 1e-4)
  }
}

# --- B: calibration of the gauges ------------------------------------------------------------------------
if (length(args) >= 3) {
  y0 <- min(as.integer(format(x$dates[apply(x$cal, 1, any)], "%Y"))) - 3
  y1 <- max(as.integer(format(x$dates[apply(x$val, 1, any)], "%Y")))
  k <- sub_days(y0, y1)
  m <- setup(k, gauges = x$gauges); print(m)
  cb <- gr_calibrate(m, x$obs[k, , drop = FALSE], x$cal[k, , drop = FALSE], warmup_years = 3)
  cat(sprintf("B calibration %.1f min\n", cb$minutes))
  r <- gr_run(m, cb$param, warmup_years = 3)
  ref <- readRDS(file.path(args[3], list.files(args[3], pattern = "^basin_")[1], "params.rds"))
  sB <- read.csv(file.path(args[3], list.files(args[3], pattern = "^basin_")[1], "scores.csv"))
  for (g in seq_len(nrow(x$gauges))) {
    u <- x$gauges$unit[g]; q <- gr_discharge(r, u, "mm")[, 1]
    val <- kge(q, ifelse(x$val[k, g], x$obs[k, g], NA)[r$run])
    dp <- max(abs(cb$param[[u]] - ref$param[[u]]) / pmax(abs(ref$param[[u]]), 1e-6))
    cat(sprintf("B %s params max rel diff %.1e; KGE' val package %.4f, reference %.4f\n", x$gauges$gauge_id[g], dp,
                val[["KGE"]], sB$KGE_val[sB$gauge_id == x$gauges$gauge_id[g]]))
  }
}
cat(if (all(ok)) "A: all outputs identical\n" else "A: DIFFERENCES\n")
