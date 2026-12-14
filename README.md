# gr4jceab

A semi-distributed rainfall–runoff and river water-quality model for any river network: grid cells or sub-basins,
from one catchment to a continent. It is the model behind the global ISIMIP4 simulations **gr4j-cemaneige-ceab**,
packaged so it can be applied to your own case study.

Built on [airGR](https://cran.r-project.org/package=airGR) (GR4J, Perrin et al. 2003; CemaNeige, Valéry et al. 2014)
and [airGRiwrm](https://cran.r-project.org/package=airGRiwrm) (networks, routing, water use, reservoirs).

## What it adds to airGR / airGRiwrm

| Module | Function | Method |
|---|---|---|
| River network | `gr_network()` | any units with a downstream link; routing lengths from coordinates |
| Potential evapotranspiration | `pet_hargreaves()` | Hargreaves–Samani, FAO-56 form (Oudin also available) |
| Land cover | `gr_landcover()` | forest crop coefficient on the reference PET (Kc 1.2); urban direct runoff (WaterGAP) |
| Irrigation | `irrigation_need()` | net requirement, Döll & Siebert (2002), FAO-56 crop coefficients |
| Water use | `gr_wateruse()` | net abstraction from the river, never more than the river holds |
| Reservoirs | `gr_reservoirs()` | Hanasaki et al. (2006) rule, recomputed on every run (also during calibration) |
| Calibration | `gr_calibrate()` | KGE' on daily or monthly flows, upstream-to-downstream with simulated inflow |
| Ungauged units | `gr_transfer()` | parameters of the first gauge downstream, X4 scaled with area^0.3 |
| Water quality | `gr4jwq()` | daily TN and TP: export-coefficient sources, IMAGE-GNM retention in streams, channels, lakes and reservoirs |
| River temperature | `river_temperature()` | air–water regression by Köppen–Geiger group (GRQA v1.4) |

## Install

```r
install.packages(c("airGR", "airGRiwrm"))
# from a local copy of this repository:
install.packages("path/to/gr4jceab", repos = NULL, type = "source")
```

## Use

```r
library(gr4jceab)
net <- gr_network(id, down, area_km2, lat, lon)                       # your units
m   <- gr_setup(net, dates, precip, tmean, tmin, tmax, elevation = z,
                gauges = data.frame(gauge_id = "G1", unit = "u17"),
                wateruse = gr_wateruse(other = use_m3_per_day),
                reservoirs = gr_reservoirs(dams))
cb  <- gr_calibrate(m, obs_mm_per_day, cal_days)
run <- gr_run(m, cb$param, outputs = "all")
q   <- gr_discharge(run)                                                # m3/s, every unit
wq  <- gr4jwq(run, wq_inputs(n_agri, n_nat, n_point, p_agri, p_point))   # TN, TP
```

Inputs are plain matrices (days × units, column names = unit ids) and tables; yearly data are matrices years × units
with the years as row names. See `?gr_setup` and the vignette.

## Tests

`tests/test_synthetic.R` runs every module on a synthetic network (run by `R CMD check`). `tools/test_reference.R`
checks that the package reproduces the gr4j-cemaneige-ceab code on a real basin (Douro): discharge, abstraction,
reservoir storage and TN/TP agree to float32 precision.

## Licence

GPL-3. Model output you produce is yours; the gr4j-cemaneige-ceab ISIMIP output is CC0.
