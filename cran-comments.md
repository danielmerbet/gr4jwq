## Submission

First submission of gr4jwq.

## Test environments

* local Ubuntu, R 4.3.3
* win-builder, R-devel
* (to be completed)

## R CMD check results

0 errors | 0 warnings | 0 notes (local notes and warnings came only from tools missing on the test machine: qpdf,
LaTeX font inconsolata, tidy)

* New submission.
* The example of gr_calibrate() is in \donttest{} because a calibration takes about 2 minutes (thousands of model
  runs); all other examples run in under 5 s.
* Example data in inst/extdata (2 MB): redistributable open data, sources and licences in inst/extdata/README_douro.md.
