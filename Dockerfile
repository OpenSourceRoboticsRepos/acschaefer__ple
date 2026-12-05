# PLE: Probabilistic polyline extraction from 2-D laser scans (Schaefer et al., IROS 2018)
# -- replication image.
#
# The upstream code is pure MATLAB (R2017b/R2018a + Robotics System Toolbox). This image
# runs it under GNU Octave 8.4 (Ubuntu 24.04) instead:
#   - docker/octave.patch: small Octave-compatibility edits, applied to the copy of matlab/
#     inside the image only (classdef abstract-method block, matlab.mixin.Copyable -> handle
#     + copy(), laserscan2.empty, no classdef object concatenation in for-loops, onCleanup
#     with nested function crashes Octave, name-value pairs for inputParser optionals).
#   - docker/octave_compat/: shims for angdiff, ismembertol, timeseries, optimoptions,
#     gunzip (decompress into the temp dir, not next to the source).
#   - octave-statistics provides normrnd/poissrnd/datasample (scan simulation).
# Upstream tracked files in the repository are not modified.
#
# Build:
#   docker build --progress=plain -t osrr/acschaefer__ple:demo .
# Run the demo (README example + a small version of the paper's experiment on real Carmen
# scans and simulated scans; compares the radius RMSE of VVL/PLE/PLE+/IEF with the paper's
# output/eval.mat means; prints "[demo] RESULT: PASS|FAIL"):
#   docker run --rm --name osrr_ple osrr/acschaefer__ple:demo
# Options: -e PLE_NREAL=13 -e PLE_NSIM=13 -e PLE_N="[10 20 30]" -e PLE_SAM=1 (SAM is ~7 min/scan)
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        octave octave-statistics gzip patch ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY matlab /ple/matlab
COPY data /ple/data
COPY docker/octave.patch /opt/ple_docker/octave.patch
RUN cd /ple && patch -p1 < /opt/ple_docker/octave.patch
COPY docker/octave_compat /opt/ple_compat
COPY docker/run_demo.m docker/run_demo.sh /opt/ple_docker/

WORKDIR /ple/matlab
CMD ["/opt/ple_docker/run_demo.sh"]
