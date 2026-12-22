#!/bin/bash
# Smoke test: serial run, parallel run with Scotch, floating point trapping
cd "$(dirname "$0")" || exit 1
source ./env.sh

work=$(mktemp -d) || exit 1
trap 'rm -rf "$work"' EXIT
fail() { echo "FAIL: $*"; tail -20 "$work"/log.*; exit 1; }

cp -R "$FOAM_TUTORIALS/incompressibleFluid/cavity" "$work/serial" && cd "$work/serial" \
    || fail "cavity tutorial not found"
blockMesh > "$work/log.blockMesh" 2>&1 || fail blockMesh
cp -R . "$work/parallel"; cp -R . "$work/trap"

# Through a system shell, which clears DYLD_LIBRARY_PATH as in user scripts
/bin/sh -c foamRun > "$work/log.serial" 2>&1 || fail "serial run"
echo "PASS: serial run"

cd "$work/parallel" || exit 1
cat > system/decomposeParDict <<'D'
FoamFile { format ascii; class dictionary; object decomposeParDict; }
numberOfSubdomains 4;
method scotch;
D
/bin/sh -c decomposePar > "$work/log.decompose" 2>&1 || fail "Scotch decomposition"
mpirun --oversubscribe -np 4 foamRun -parallel > "$work/log.parallel" 2>&1 || fail "parallel run"
reconstructPar -latestTime > "$work/log.reconstruct" 2>&1 || fail reconstructPar
# Solver tolerances allow small differences between serial and parallel
python3 - "$work"/serial/10/U "$work"/parallel/10/U <<'P' || fail "parallel result differs from serial"
import re, sys
def read(path):
    text = open(path).read()
    block = re.search(r"internalField\s+nonuniform List<vector>\s+\d+\s*\((.*?)\n\)", text, re.S).group(1)
    return [float(x) for x in re.findall(r"[-+\d.eE]+", block)]
a, b = map(read, sys.argv[1:])
assert len(a) == len(b) > 0
diff = max(abs(x - y) for x, y in zip(a, b))
print(f"largest velocity difference, serial vs parallel: {diff:.1e} m/s")
sys.exit(diff > 1e-3)
P
echo "PASS: parallel run"

# An overflowing velocity must abort the run instead of producing Inf
cd "$work/trap" || exit 1
foamDictionary -entry internalField -set 'uniform (1e200 1e200 0)' 0/U > "$work/log.dict" 2>&1 \
    || fail foamDictionary
if FOAM_SIGFPE=true foamRun > "$work/log.trap" 2>&1
then fail "overflow was not trapped"
else grep -q 'sigFpe' "$work/log.trap" && echo "PASS: floating point trapping" || fail "stopped, but not by trapping"
fi
