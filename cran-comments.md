## Submission

First submission of gr4jwq.

## Test environments

* local Ubuntu 24.04, R 4.3.3
* win-builder, R-devel (2026-12-12 r91071 ucrt)

## R CMD check results

0 errors | 0 warnings | 1 note

* New submission.
* Possibly misspelled words in DESCRIPTION: author names (Perrin, Valéry, Hanasaki, Kling, Beusen, Siebert,
  Samani), model names (CemaNeige, GNM, KGE), the hydrological terms "evapotranspiration" and "ungauged", and
  "et al."; all are correct.
* The example of gr_calibrate() is in \donttest{} because a calibration takes about 2 minutes (thousands of model
  runs); all other examples run in under 5 s.
* Example data in inst/extdata (2 MB): open data, sources and licences in inst/extdata/README_douro.md.
