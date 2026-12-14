# Example case: the Douro (Duero) upstream of two GRDC gauges

`douro.rds`: 24 units of the DDM30 0.5° river network (Döll & Lehner 2002) upstream of GRDC gauges 6212410 and
6212510, daily 1979–2016. Built with `tools/make_example_douro.R` from the gr4j-cemaneige-ceab inputs.

| Element | Content | Source | Licence |
|---|---|---|---|
| `network`, `hypso`, `elevation` | units, downstream links, areas; elevation percentiles | DDM30 (ISIMIP); ETOPO 2022 60″ (NOAA NCEI) | CC0 (ISIMIP); public domain (NOAA) |
| `precip`, `tmean`, `tmin`, `tmax` | daily, mm/day and °C | ISIMIP4a GSWP3-ERA5 obsclim | CC0 |
| `discharge`, `gauges` | daily mm/day over the GRDC catchment area (`area_obs_km2`) | GRDC-Caravan v0.6 (Färber et al., Zenodo 10.5281/zenodo.15349031) | CC BY 4.0 |
| `forest`, `urban`, `irr_frac` | yearly fractions of the unit area | ISIMIP4a histsoc land use (15 crops) | CC0 |
| `crop_calendar` | planting and maturity day of irrigated crops | GGCMI phase 3 crop calendar (Jägermeyr et al. 2021, Zenodo 10.5281/zenodo.5062513) | CC BY 4.0 |
| `water_use` | domestic + industrial consumption, m3/yr | ISIMIP3a histsoc water abstraction | CC0 |
| `dams` | 48 dams: year, capacity, area, irrigation purpose | GRanD v1.3 (Lehner et al. 2011), as mapped to DDM30 by ISIMIP | CC BY 4.0 |
| `n_agri`, `n_nat`, `n_point` | N land budgets, kg/yr | gr4j-cemaneige-ceab, from ISIMIP4a N fertiliser and deposition (CC0), manure N of Zhang et al. 2017 (PANGAEA 10.1594/PANGAEA.871980, CC BY 3.0), crop fixation rates of Herridge et al. 2022, wastewater from ISIMIP population and GDP | CC BY 4.0 |
| `p_point`, `land_km2` | P point sources (kg/yr), land area for the P background (km2) | gr4j-cemaneige-ceab | CC BY 4.0 |
| `lakes` | lakes ≥ 50 km² on the main stem | HydroLAKES v1.0 (Messager et al. 2016) | CC BY 4.0 |
| `params_gr4j_cemaneige_ceab` | parameters of every unit in the global run (field v10) | gr4j-cemaneige-ceab | CC0 |

**Not included:** agricultural phosphorus inputs (fertiliser and manure P). The gr4j-cemaneige-ceab budgets use
HaPi (Bian et al. 2026, ESSD 18, 7125; figshare 10.6084/m9.figshare.29930279), whose data record states no licence.
Download HaPi and aggregate it to your units to add `p_agri`; without it the example's TP is the background and
point sources only.

Forcing values are rounded to 0.01 mm/day and 0.01 °C, so runs differ slightly from the global run.
