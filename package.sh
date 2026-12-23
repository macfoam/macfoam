#!/bin/bash
# Pack a finished build into openfoam14-app.zip:  ./package.sh <version> <output folder>
set -e
cd "$(dirname "$0")"
version=${1:?version missing}; out=${2:?output folder missing}
die() { echo "Error: $*" >&2; exit 1; }

# Library paths are fixed at build time, so the build must already be where the app mounts it
[ "$PWD" = /Volumes/OpenFOAM-14 ] || die "build in /Volumes/OpenFOAM-14, see README.md"
[ -x OpenFOAM-14/platforms/darwin64ClangDPInt32Opt/bin/foamRun ] || die "run ./build.sh first"
[ ! -e "$out/OpenFOAM-14.app" ] || die "$out/OpenFOAM-14.app already exists"
mkdir -p "$out"

app="$out/OpenFOAM-14.app"
resources="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$resources"
clang -Wall -arch arm64 -mmacosx-version-min=15.0 -o "$app/Contents/MacOS/OpenFOAM-14" packaging/launch.c
cp packaging/Info.plist "$app/Contents/"
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$version" "$app/Contents/Info.plist"
cp packaging/icon.icns packaging/openfoam packaging/bashrc packaging/volume LICENSE "$resources/"

# Everything needed to run OpenFOAM and compile against it, without object files and Git data
stage=$(mktemp -d "$PWD/.stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
uuidgen | tee "$stage/.vol_id" > "$resources/vol_id"
rsync -a \
    --exclude .git --exclude '/OpenFOAM-14/platforms/*/src' --exclude '/OpenFOAM-14/platforms/*/applications' \
    --exclude '/ThirdParty-14/Zoltan-*' --exclude '/ThirdParty-14/scotch_*' \
    OpenFOAM-14 ThirdParty-14 env.sh test.sh LICENSE README.md "$stage/"
hdiutil create -quiet -format ULFO -fs 'Case-sensitive APFS' -volname OpenFOAM-14 \
    -srcfolder "$stage" "$resources/OpenFOAM-14.dmg"

xattr -cr "$app"
codesign --force --deep --sign - "$app"
ditto -c -k --keepParent "$app" "$out/openfoam14-app.zip"
shasum -a 256 "$out/openfoam14-app.zip"
