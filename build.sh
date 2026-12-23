#!/bin/bash
# Build Scotch and OpenFOAM. Limit parallel jobs with WM_NCOMPPROCS=4 ./build.sh
cd "$(dirname "$0")" || exit 1

die() { echo "Error: $*" >&2; exit 1; }

[ "$(uname -s)" = Darwin ] || die "this script is for macOS"
command -v mpicc >/dev/null || die "Open MPI not found, run: brew install open-mpi"

# The sources contain files whose names differ only in case
touch .casetest && [ ! -e .CASETEST ]; caseSensitive=$?; rm -f .casetest
[ $caseSensitive = 0 ] || die "this folder is not on a case-sensitive volume, see README.md"

v=$(cat openfoam-version)
[ -f OpenFOAM-$v/etc/bashrc ] && [ -f ThirdParty-$v/Allwmake ] \
    || git submodule update --init --depth 1 || die "could not fetch the sources"

source ./env.sh
# Oldest macOS the build runs on
export MACOSX_DEPLOYMENT_TARGET=${MACOSX_DEPLOYMENT_TARGET:-15.0}
export WM_NCOMPPROCS=${WM_NCOMPPROCS:-$(sysctl -n hw.ncpu)}

(cd ThirdParty-$v && ./Allwmake) > log.thirdparty 2>&1 \
    || die "Scotch build failed, see log.thirdparty"
(cd OpenFOAM-$v && ./Allwmake) > log.openfoam 2>&1 \
    || die "OpenFOAM build failed, see log.openfoam"
echo "Build finished. Check it with ./test.sh"
