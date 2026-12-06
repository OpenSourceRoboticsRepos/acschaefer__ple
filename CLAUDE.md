# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

PLE (Probabilistic Line Extraction) -- MATLAB implementation of Schaefer, Buescher, Luft,
Burgard, "A Maximum Likelihood Approach to Extract Polylines from 2-D Laser Range Scans",
IROS 2018. Input: a 2-D laser scan. Output: a polyline map (`polymap`). Two steps:
1. Polyline extraction: connect neighbouring endpoints (dropping no-returns and edges longer
   than `lmax`), then greedily remove the vertex whose removal costs least measurement
   likelihood (squared radial error along the rays) until `n` vertices remain or the error
   exceeds `emax`.
2. Polyline optimization (`'optimize', true`, "PLE+" in the paper): `fminsearch` moves the
   vertices (polar parameters) to maximize the measurement likelihood.

Upstream target: MATLAB R2017b/R2018a with the Robotics System Toolbox (`angdiff`). No
compilation needed.

## Layout

- `matlab/@laserscan2/` -- 2-D scan class (handle). Methods: `extrlin` (the method),
  `xpm` (ray radii to the first intersection with a polymap), `visvalingam` (VVL baseline),
  `itepf` (iterative end-point fit, IEF), `splam` (split-and-merge, SAM; uses
  `script/lslns.m` and `fminunc`).
- `matlab/laserscan.m` (abstract base, `matlab.mixin.Copyable`), `polypoint.m`,
  `polyline.m`, `polygon.m` (incl. `polygon.rand`), `polymap.m` (incl. `samplels` scan
  simulation), `carmenread.m` (Carmen log reader), `log2polymap.m` (Veeck results).
- `matlab/script/` -- `extrlin.m` (README example), `gendata.m`, `runexp.m`, `evalexp.m`,
  `ploteval.m`, `inspectresult.m`.
- `matlab/output/` -- the paper's results: `dataset.mat`, `extrlin.mat` (contain MATLAB
  classdef objects, not loadable in Octave), `eval.mat` (numeric: rmse, rmsec, f, fnr, a,
  iou; size 2 datasets x 260 scans x 6 algorithms x 5 vertex budgets n=10..50), `*.fig`.
- `data/carmen/` -- 13 corrected Carmen logs (.log.gz); `data/veeck/` -- Veeck's results.

## Run (upstream, MATLAB)

`cd matlab; startup; extrlin` for the example; `gendata`, `runexp` (hours), `evalexp`,
`ploteval` for the experiments.

## Docker (Octave replication)

`Dockerfile` (Ubuntu 24.04, Octave 8.4 + octave-statistics). Upstream files are not edited;
inside the image `docker/octave.patch` is applied to the copy of `matlab/`:
- `laserscan.m`: `handle` instead of `matlab.mixin.Copyable`; abstract-method block removed
  (Octave only allows method declarations in @-folders). `laserscan2.m`: `copy()` and a
  static `empty()` added.
- `for x = horzcat(cell{:})` loops over classdef objects (Octave cannot concatenate classdef
  objects) rewritten as index loops in `extrlin`, `visvalingam`, `polygon.rmedge`.
- `carmenread.m`: `onCleanup` with a nested function aborts Octave
  (`break_closure_cycles: invalid object`); cleanup done explicitly at the end.
- `splam`/`itepf`: Octave's `inputParser.addOptional` does not take name-value pairs and needs
  validators that return true.

`docker/octave_compat/` shims: `angdiff`, `ismembertol` (ByRows), `timeseries`,
`optimoptions` (-> optimset), `gunzip` (decompress into the given folder).

`docker/run_demo.m` (via `run_demo.sh`): README example, then VVL/PLE/PLE+/IEF on 6 real
Carmen scans (middle scan of each of the first 6 logs, lmax=1) and 6 scans simulated from
random polygons (lmax=Inf), n = 10 and 20; prints mean rmse/rmsec/f/time next to the
paper's `eval.mat` means and `[demo] RESULT: PASS` if PLE+ has the lowest common-ray RMSE.

```bash
docker build --progress=plain -t osrr/acschaefer__ple:demo .
docker run --rm --name osrr_ple osrr/acschaefer__ple:demo
# larger: -e PLE_NREAL=13 -e PLE_NSIM=13 -e PLE_N="[10 20 30]" ; SAM: -e PLE_SAM=1 (~7 min/scan)
```

To change the patch: copy `matlab/` twice (orig/work), edit work, `diff -ruN` with `a/`/`b/`
prefixes into `docker/octave.patch` (applied with `patch -p1` in `/ple`).

<!-- osrr-prebuilt-image -->
- Prebuilt image (instead of building): the fork's GitHub Actions workflow (`.github/workflows/osrr-docker.yml`)
  builds this Dockerfile on every push to `osrr-replication` and publishes it as a public package (linux/amd64):
  `docker pull ghcr.io/opensourceroboticsrepos/acschaefer__ple:demo`
  `docker tag ghcr.io/opensourceroboticsrepos/acschaefer__ple:demo osrr/acschaefer__ple:demo`
  then use the same `docker run` command as above. The demo itself still runs locally (data/GPU as noted above).
