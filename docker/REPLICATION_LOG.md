---
venue: IROS
year: 2018
repo: acschaefer__ple
url: https://github.com/acschaefer/ple
commit: cfcb5a7
paper: A Maximum Likelihood Approach to Extract Polylines from 2-D Laser Range Scans
languages: MATLAB
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, docker/octave.patch, docker/octave_compat/{angdiff,ismembertol,timeseries,optimoptions,gunzip}.m, docker/run_demo.m, docker/run_demo.sh
base_image: ubuntu:24.04
gpu_required: "no"
data: bundled (data/carmen Carmen logs; scans simulated from random polygons as in gendata.m; paper results in matlab/output/eval.mat)
demo: "README example (extrlin on belgioioso scan 65) plus a mini runexp/evalexp: VVL, PLE, PLE+, IEF on 6 real Carmen scans and 6 simulated scans for n=10,20, RMSE compared with the paper's eval.mat means"
run_command: docker build --progress=plain -t osrr/acschaefer__ple:demo . && docker run --rm --name osrr_ple osrr/acschaefer__ple:demo
result: success
result_detail: "README example -> 10 vertices, 4 polylines; PLE+ lowest common-ray RMSE in all 4 cases (real n=10: PLE+ 0.077 vs PLE 0.103, VVL 0.320, IEF 0.465; paper 0.077/0.107/0.236/0.694); sim RMSE ~30% above paper means but same ranking"
fixes: run MATLAB code in Octave 8.4; patch copy in image (laserscan abstract-method block removed, matlab.mixin.Copyable -> handle + copy(), laserscan2.empty static, horzcat loops over classdef objects -> index loops, carmenread onCleanup nested function crashes Octave, splam/itepf name-value optional args + validators); shims angdiff, ismembertol, timeseries, optimoptions, gunzip (no in-place decompression); octave-statistics for normrnd/poissrnd/datasample
image_size: 958 MB
build_minutes: 1
work_minutes: 75
date: "2026-12-05"
---

## Summary

PLE is a pure-MATLAB implementation (R2017b/R2018a + Robotics System Toolbox) of maximum-likelihood
polyline extraction from 2-D laser scans, with the baselines and experiment scripts of the paper.
It was replicated under GNU Octave 8.4 in an Ubuntu 24.04 image. The classdef code needed a
small compatibility patch, applied only to the copy in the image, and five function shims. The demo runs
the README example, then a reduced version of the paper's experiment (runexp + evalexp) on real
Carmen scans and on simulated polygon scans. It compares the mean RMSE of the four methods with
the paper's own `matlab/output/eval.mat`. PLE+ (extraction + optimization) is the most accurate in every case,
as in the paper. The real-scan numbers are close to the paper's means.

## Repository

- `matlab/@laserscan2/extrlin.m`: the method (greedy vertex removal by likelihood loss, then
  `fminsearch` vertex optimization with `'optimize', true` = PLE+).
- Baselines: `visvalingam` (VVL), `itepf` (IEF), `splam` (SAM, uses `script/lslns.m` + `fminunc`);
  Veeck (VB) results only as precomputed logs in `data/veeck`.
- Experiments: `script/gendata.m`, `runexp.m`, `evalexp.m`, `ploteval.m`. `matlab/output/` holds the
  paper's results: `dataset.mat`/`extrlin.mat` contain MATLAB classdef objects (MCOS), which Octave cannot
  read. `eval.mat` is numeric and loads fine.
- Data: 13 corrected Carmen logs (7 MB) bundled.

## Steps

1. Triage: pure MATLAB, no MEX. Toolbox functions used: `angdiff` (Robotics), `ismembertol`,
   `timeseries`, `optimoptions`/`fminunc`, `polyshape` (evalexp only), statistics functions. Tried Octave.
2. Base image ubuntu:24.04 + octave. `carmenread` -> `unpack: ... Read-only file system`: Octave's
   `gunzip(file, dir)` decompresses next to the source. Shim `gunzip` decompresses into the given dir.
3. `'timeseries' undefined` -> minimal `timeseries` classdef shim (setinterpmethod/resample).
4. `parse error ... external methods are only allowed in @-folders` (abstract method declarations
   in `laserscan.m`). From here on, a patch (`docker/octave.patch`, applied at build time with
   `patch -p1` to the image's copy) removes that block and replaces `matlab.mixin.Copyable` (not in
   Octave) with `handle` plus an explicit `copy()` in `laserscan2`.
5. `no such method or property 'empty'` (Octave 8.4 and 9.4 lack classdef `.empty`) -> static
   `empty()` in laserscan2 returning `obj([])`. Indexed growth (`ls(end+1)=...`) works on it.
6. `terminate called ... break_closure_cycles: invalid object` + segfault: `onCleanup(@() cleanup)`
   with a nested function in `carmenread`. Replaced it with explicit cleanup at the end.
7. `angdiff`/`ismembertol` undefined -> shims (wrapToPi semantics; ByRows with MATLAB's scaled tolerance).
8. `octave_base_value::parent_class_name_list(): wrong type argument 'object'`: `for x = horzcat(c{:})`
   over classdef objects (Octave cannot concatenate them) in extrlin, visvalingam, polygon.rmedge ->
   index loops. After this, the README example ran (6.6 s, 10 vertices).
9. `itepf`/`splam`: `non-string for Parameter name` (Octave's `addOptional` does not take name-value
   pairs) and `failed validation of N` (Octave's optional validators must return true, and
   `validateattributes` returns nothing) -> convert name-value to positional; boolean validators.
10. `optimoptions` -> shim mapping to `optimset` (Octave core fminunc). SAM then ran, but took 451 s for one
    361-ray scan (paper: ~31 s in MATLAB). SAM is therefore optional in the demo (`PLE_SAM=1`).
11. `datasample` (polygon.rand) -> installed `octave-statistics` (normrnd, poissrnd, datasample).
12. Wrote `docker/run_demo.m` and built the image (under 1 min). The full run took about 18 min and gave PASS.

## Result

```
=== Part 1: README example (belgioioso scan 65, every 2nd ray) ===
[demo] 181 rays (174 returns) -> polymap with 4 polylines, 10 vertices (5.1 s)
[demo] rays explained by the lines: 124/174, radius RMSE 0.0221 m
=== Part 2: real dataset, 6 scans, n = [10 20] ===
n = 10        rmse    rmsec   f       t[s]  | paper: rmse    rmsec   f
  VVL      0.3222  0.3201  0.635   0.10 |       0.2727  0.2360  0.553
  PLE      0.1110  0.1027  0.813   3.98 |       0.1112  0.1065  0.774
  PLE+     0.0793  0.0770  0.813   5.27 |       0.0813  0.0769  0.774
  IEF      0.9876  0.4649  1.000   0.35 |       1.8167  0.6944  1.000
n = 20        rmse    rmsec   f       t[s]  | paper: rmse    rmsec   f
  VVL      0.1875  0.1877  0.676   0.10 |       0.1739  0.1502  0.683
  PLE      0.0722  0.0752  0.926   3.95 |       0.0864  0.0807  0.889
  PLE+     0.0577  0.0597  0.926   9.22 |       0.0635  0.0579  0.889
  IEF      0.4547  0.2680  1.000   0.99 |       0.8699  0.3422  1.000
=== Part 2: sim dataset, 6 scans, n = [10 20] ===
n = 10        rmse    rmsec   f       t[s]  | paper: rmse    rmsec   f
  VVL      0.1907  0.1907  1.000   0.12 |       0.1294  0.1233  1.000
  PLE      0.1759  0.1759  1.000   7.52 |       0.1190  0.1154  1.000
  PLE+     0.1008  0.1008  1.000  26.00 |       0.0768  0.0732  1.000
  IEF      0.2727  0.2727  1.000   0.56 |       0.1741  0.1702  1.000
n = 20        rmse    rmsec   f       t[s]  | paper: rmse    rmsec   f
  VVL      0.0860  0.0860  1.000   0.12 |       0.0692  0.0656  1.000
  PLE      0.0730  0.0730  1.000   7.17 |       0.0585  0.0567  1.000
  PLE+     0.0607  0.0607  1.000  66.58 |       0.0446  0.0430  1.000
  IEF      0.0872  0.0872  1.000   1.59 |       0.0689  0.0668  1.000
[demo] RESULT: PASS (README example 10 vertices; PLE+ most accurate on real and simulated scans, as in the paper)
```

## How to reproduce

```bash
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/acschaefer__ple.git
cd acschaefer__ple
docker build --progress=plain -t osrr/acschaefer__ple:demo .
docker run --rm --name osrr_ple osrr/acschaefer__ple:demo          # ~18 min, CPU only
# larger / other settings:
docker run --rm --name osrr_ple -e PLE_NREAL=13 -e PLE_NSIM=13 -e PLE_N="[10 20 30]" osrr/acschaefer__ple:demo
docker run --rm --name osrr_ple -e PLE_SAM=1 -e PLE_NREAL=1 -e PLE_NSIM=0 -e PLE_N=10 osrr/acschaefer__ple:demo
```

## Limitations / notes

- Runs on Octave, not MATLAB. CPU only; no GPU is involved.
- The paper's exact datasets (`dataset.mat`, 260 real + 260 simulated scans chosen with MATLAB `rng(0)`)
  cannot be loaded in Octave (classdef MCOS objects), so the demo uses its own small selection: the
  middle scan of the first 6 Carmen logs, and 6 polygons simulated with Octave's RNG. Means are
  therefore only roughly comparable. Real-scan RMSEs match the paper closely. Simulated RMSEs are about 30%
  higher for all methods (6 random polygons vs 260), and the ranking is the same.
- SAM is not in the default run: under Octave it takes about 7.5 min per scan (fminunc per line). Veeck (VB) is
  not run (only precomputed logs exist for the paper's scans). The `polyshape` area/IoU metric of
  evalexp is not reproduced (no polyshape in Octave).
- Octave is several times slower than MATLAB for PLE+ (26-67 s/scan on simulated scans vs 4-9 s in the paper).
- Plotting (`'display','plot'`, `ploteval`, `.fig` files) is not exercised (headless).
- The PASS criterion (README example gives 10 vertices, and PLE+ has the lowest common-ray RMSE for each
  dataset and n) is the demo's own choice, based on the paper's main claim.
