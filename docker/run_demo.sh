#!/bin/bash
# Run the PLE demo under GNU Octave. Prints "[demo] RESULT: PASS|FAIL".
# Env: PLE_NREAL (real Carmen scans, default 6), PLE_NSIM (simulated scans, default 6),
#      PLE_N (vertex budgets, Octave vector, default "[10 20]"), PLE_SAM=1 adds split-and-merge (slow).
exec octave-cli --no-gui --norc --eval "source('/opt/ple_docker/run_demo.m')"
