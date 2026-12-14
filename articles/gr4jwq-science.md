# GR4J-WQ: river nitrogen and phosphorus

GR4J-WQ simulates daily total nitrogen (TN) and total phosphorus (TP)
loads and concentrations in every unit of the river network, and splits
them into dissolved and particulate, inorganic and organic forms. This
document gives its equations, the origin and evidence of each choice,
how the default parameters were obtained, and its limitations. Function:
[`gr4jwq()`](https://danielmerbet.github.io/gr4jwq/reference/gr4jwq.md);
inputs:
[`wq_inputs()`](https://danielmerbet.github.io/gr4jwq/reference/wq_inputs.md);
forms:
[`wq_forms()`](https://danielmerbet.github.io/gr4jwq/reference/wq_forms.md).

## 1. Design

- **Simple and robust.** Yearly land budgets are turned into river
  sources with runoff-dependent export fractions (the structure of
  Global NEWS-2, Mayorga et al. 2010); retention in streams, rivers,
  lakes and reservoirs follows the equations of IMAGE-GNM (Beusen et
  al. 2015). The soil, groundwater and riparian processes of IMAGE-GNM
  are not modelled: they have more parameters than global observations
  can constrain.
- **One-way coupling.** Nutrients do not change the water, so GR4J-WQ
  runs after the hydrology on its daily fluxes
  (`gr_run(..., outputs = "all")`): the unit’s own runoff, the routed
  discharge, the actual abstraction, reservoir storage and release, and
  air temperature. The result is the same as running inside the
  hydrological time loop, and much cheaper to rerun when nutrient
  parameters change.
- **Daily step.** Sources are yearly; their timing within the year
  follows the simulated runoff.

## 2. Sources

Per unit and year (kg/yr), with R the unit’s own simulated runoff of the
year (m/yr):

    N:  agricultural diffuse = e_agri · R^a · N_agri
        natural diffuse      = e_nat  · R^a · N_nat
        point                = N_point
    P:  agricultural diffuse = e_agri · R^a · P_agri
        background           = e_bg   · R^a · land area (km²)
        point                = P_point

- **Land budgets** (inputs;
  [`wq_inputs()`](https://danielmerbet.github.io/gr4jwq/reference/wq_inputs.md)):
  - N_agri: N applied to cropland and pasture: mineral fertiliser,
    manure, crop biological fixation, atmospheric deposition on
    agricultural land, and the wastewater of people without a sewer
    (which goes to land; Strokal et al. 2016).
  - N_nat: N on natural land: deposition and natural biological
    fixation.
  - P_agri: fertiliser P, manure P, deposition on agricultural land and
    the excreta of people without a sewer.
  - Point sources: wastewater reaching rivers through sewers, after
    treatment.
- **Export fraction** e R^a: one coefficient per source and one exponent
  per element, global. The fraction rises with runoff, as in NEWS-2
  (Mayorga et al. 2010, Eqs. 8–9, 14, 16). The P background (NEWS-2 Eq.
  10, weathering) here also stands for erosion-borne P, since the fit is
  on TP.
- **Daily timing:** diffuse and background sources are spread over the
  days of the year in proportion to the day’s runoff (constant
  concentration within a year); point sources evenly.

**How the default budgets were built** (for users who build their own,
any equivalent data can be used):

| Term | Data and method |
|----|----|
| N fertiliser, deposition, land use | ISIMIP4a socioeconomic inputs (15 crop groups) |
| Manure N | Zhang et al. (2017), total production |
| Crop N fixation | Herridge et al. (2022) global 2018 totals for soybean, pulses and groundnut, divided by their crop areas |
| Natural N fixation | BNF = 0.0234 ET − 0.172 kg N/ha/yr (Cleveland et al. 1999, Fig. 1), ET from the hydrology |
| Fertiliser and manure P, P deposition | HaPi (Bian et al. 2026) |
| Wastewater N and P | protein intake from GDP per person (van Puijenbroek et al. 2019), N excretion 0.16 × protein × 0.97 and P = N/10 (Morée et al. 2013), detergent P (Van Drecht et al. 2009), sewer connection and treatment from GDP per person, removal per treatment level (Van Drecht et al. 2009) |

The natural share of diffuse N is large (about 60 %). We tested whether
this was an artefact: a crop-export term and a split of natural
deposition and fixation were fitted separately. Neither improved the
cross-validated fit, and without natural fixation the fit needed more N
than is deposited. The observations ask for this natural background.

## 3. Retention

The fraction of the incoming load removed in a water body (Beusen et
al. 2015, Eq. 23):

    R = 1 − exp(−vf / HL)

with vf the net uptake velocity (m/yr) and HL the hydraulic load (m/yr;
discharge / water surface area).

- **Uptake velocity** (Beusen et al. 2015, Eqs. 26–28):
  - vf,N = 35 f(t) f(C_N) × m_vf; vf,P = 44.5 f(t) × m_vf;
  - f(t) = α^(t − 20), α = 1.0717 (N), 1.06 (P). For N, t is the 30-day
    trailing mean air temperature, floored at 0 °C; for P the annual
    mean (as IMAGE-GNM). The daily temperature gave N a seasonal cycle
    of denitrification and improved the timing of TN at observation
    sites (Spearman 0.48 → 0.59 and 0.06 → 0.15 in two test basins); for
    P it brought no gain.
  - f(C_N) = 7.2 at 10⁻⁴ mg/L, 1 at 1 mg/L and 0.37 at 100 mg/L (Beusen
    et al. 2015), interpolated in log–log space and constant outside.
- **Small streams inside a unit** (stream orders 1–5; Beusen et
  al. 2015, Eqs. 29–37): order n has length 1.6 · 2.3^(n−1) km,
  catchment 2.6 · 4.7^(n−1) km², and 4.5^(6−n) streams; width W = 8.3
  Q^0.52. The unit’s own runoff of the day sets the discharge of each
  order; the load is split over the orders and routed downstream through
  them. Skipped in units with a lake or reservoir.
- **Main river** (order 6): HL = Q / (W L), Q = routed discharge before
  abstraction, L = routing length (the square root of the unit area at
  outlets).
- **Lakes** on the main river (e.g. HydroLAKES ≥ 50 km²): a completely
  mixed lake of constant volume V and area A, outflow = the river flow,
  first-order loss k = vf A / V. Its steady state is R = (vf/HL) / (1 +
  vf/HL) (Kirchner & Dillon 1975 form). Applying Eq. 23 to each day’s
  flow instead removed nearly all N and P in large lakes: TP at
  observation sites in lake cells rose from 0.46 to 0.94 of the observed
  with the mixed lake. Natural lakes regulated by a dam use the same
  form with the dam’s release as outflow.
- **Reservoirs:** a mass balance on the daily storage V and release Q of
  the hydrology, M_t = (M_t−1 + M_in) / (1 + Q Δt / V + k Δt). By
  default (“plug”) k is chosen so that the steady state equals Eq. 23
  with the year’s mean flow: k = (exp(vf A / Q_y) − 1) Q_y / V_y. The
  completely mixed alternative (k = vf A / V) retained too little P
  below large dams.
- **N in lakes and reservoirs:** with the stream value of vf, chains of
  reservoirs removed practically all N (simulated TN \< 0.01 mg/L on 4.9
  % of the sampling days, with observed medians of 0.7 mg/L). Lakes and
  reservoirs therefore use the apparent settling velocities of Harrison
  et al. (2009): 4.6 m/yr (lakes) and 9.1 m/yr (reservoirs), without
  temperature or concentration factors (`lentic_n = "harrison"`, the
  default for N). Days below 0.01 mg/L fell to 0.9 %, and the fit
  improved (within a factor 2: 0.67 → 0.70).
- **Abstraction** removes N and P at the river concentration.
- **Routing:** the same lag as the hydrology.

## 4. Forms

Applied to the routed daily totals
([`wq_forms()`](https://danielmerbet.github.io/gr4jwq/reference/wq_forms.md)),
fitted to same-day GRQA samples (form / total):

- **N:** dissolved = 0.78 TN (PN = 0.22 TN). DIN / TN = 0.78 ·
  logistic(0.49 + 0.86 (ln TN − 0.11)), with ln TN clipped to the
  observed range (0.11–6.1 mg/L): 0.21 of TN at 0.1 mg/L, 0.65 at 6
  mg/L. DON = dissolved − DIN. The simulated TN was the best single
  predictor of the DIN share (Spearman 0.54); one fraction per source
  type did not improve it.
- **P:** fixed fractions of TP: DIP 0.41, DOP 0.10, PP 0.50 (no tested
  predictor improved them).

## 5. Default parameters and their fit

`WQ_PARAMS` were fitted to the long-term mean TN and TP concentrations
of GRQA v1.4 (Virro et al. 2021) at 648 TN and 907 TP river sites
worldwide (sites with ≥ 20 samples), with the gr4jwq hydrology and the
budgets of section 2. Objective: the mean over sites of ln(simulated /
observed)², simulated values taken on the sampling days. Validation:
two-fold cross-validation by basin group (a SPARROW-style global fit;
Smith et al. 1997).

|  | e_agri | e_nat / e_bg | a | m_vf | within ×2 (CV folds) | median abs. ln ratio (CV) |
|----|----|----|----|----|----|----|
| N | 0.062 | 0.218 | 0.35 | 1.33 | 0.68 / 0.70 | 0.39 / 0.43 |
| P | 0.062 | 20.9 kg P/km²/yr | 0.31 | 1.0 | 0.56 / 0.53 | 0.58 / 0.65 |

Full runs at these parameters against GRQA: TN median ratio 0.97 (71 %
of sites within a factor 2), TP 0.93 (57 %). The fitted parameters were
stable between folds for N and for the P background; e_agri of P
differed between folds (0.07 / 0.04). **Refit the parameters for a
regional study when observations are available.**

## 6. Local concentration

`local` is the concentration of the unit’s own diffuse runoff after its
small streams, before lakes, point sources and upstream inflow: the
input for small lakes inside the unit. Point sources are excluded
because a small lake’s catchment does not receive the unit’s sewage. It
is capped at 4.65 mg/L TN and 0.231 mg/L TP, the 95th percentiles of
observed means at GRQA sites with catchments \< 1,000 km²: in very dry
units, little runoff carrying yearly loads gave unrealistic values.

## 7. Known limitations

- **TP lacks a sediment term.** Particulate P carried by suspended
  sediment is represented only through the background and the fixed PP
  fraction; rivers with high sediment loads are under-predicted.
- **Arid regions:** TN and TP are under-predicted at the few arid sites
  (about 0.2–0.4 of the observed).
- **Point P in Europe** depends on how fast tertiary treatment and
  P-free detergents spread; a GDP rule misses policy changes (e.g. EU
  detergent limits). Country data on treatment levels improve it.
- **No in-stream biology beyond first-order retention**, no sediment
  storage and release, no form-specific retention.
- **Parameters are global.** Regional differences in agricultural
  practice or point-source treatment that the budgets miss end up in the
  residuals.

## References

- Beusen, A. H. W., et al. (2015). Coupling global models for hydrology
  and nutrient loading to simulate nitrogen and phosphorus retention in
  surface water. Geosci. Model Dev. 8, 4045–4067.
  <doi:10.5194/gmd-8-4045-2015>
- Bian, Z., et al. (2026). History of anthropogenic phosphorus inputs
  (HaPi). Earth Syst. Sci. Data 18, 7125.
  <doi:10.5194/essd-18-7125-2026>
- Cleveland, C. C., et al. (1999). Global patterns of terrestrial
  biological nitrogen (N2) fixation in natural ecosystems. Global
  Biogeochem. Cycles 13, 623–645. <doi:10.1029/1999GB900014>
- Harrison, J. A., et al. (2009). The regional and global significance
  of nitrogen removal in lakes and reservoirs. Biogeochemistry 93,
  143–157. <doi:10.1007/s10533-008-9272-x>
- Herridge, D. F., et al. (2022). Quantifying country-to-global scale
  nitrogen fixation for grain legumes II. Plant Soil 474, 1–15.
  <doi:10.1007/s11104-021-05166-7>
- Kirchner, W. B., Dillon, P. J. (1975). An empirical method of
  estimating the retention of phosphorus in lakes. Water Resour. Res.
  11, 182–183. <doi:10.1029/WR011i001p00182>
- Mayorga, E., et al. (2010). Global Nutrient Export from WaterSheds 2
  (NEWS 2): model development and implementation. Environ. Model. Softw.
  25, 837–853. <doi:10.1016/j.envsoft.2010.01.007>
- Morée, A. L., et al. (2013). Exploring global nitrogen and phosphorus
  flows in urban wastes during the twentieth century. Global Biogeochem.
  Cycles 27, 836–846. <doi:10.1002/gbc.20072>
- Smith, R. A., Schwarz, G. E., Alexander, R. B. (1997). Regional
  interpretation of water-quality monitoring data. Water Resour. Res.
  33, 2781–2798. <doi:10.1029/97WR02171>
- Strokal, M., et al. (2016). The MARINA model (Model to Assess River
  Inputs of Nutrients to seAs): model description and results for China.
  Sci. Total Environ. 562, 869–888.
  <doi:10.1016/j.scitotenv.2016.04.071>
- Van Drecht, G., et al. (2009). Global nitrogen and phosphate in urban
  wastewater for the period 1970 to 2050. Global Biogeochem. Cycles 23,
  GB0A03. <doi:10.1029/2009GB003458>
- van Puijenbroek, P. J. T. M., Beusen, A. H. W., Bouwman, A. F. (2019).
  Global nitrogen and phosphorus in urban waste water based on the
  Shared Socio-economic pathways. J. Environ. Manage. 231, 446–456.
  <doi:10.1016/j.jenvman.2018.10.048>
- Virro, H., et al. (2021). GRQA: Global River Water Quality Archive.
  Earth Syst. Sci. Data 13, 5483–5507. <doi:10.5194/essd-13-5483-2021>
- Zhang, B., et al. (2017). Global manure nitrogen production and
  application in cropland during 1860–2014. Earth Syst. Sci. Data 9,
  667–678. <doi:10.5194/essd-9-667-2017>
