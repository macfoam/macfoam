#!/bin/bash
# Pack a finished build into an app, zipped as openfoam<OpenFOAM version>-app.zip:  ./package.sh <version> <output folder>
set -e
cd "$(dirname "$0")"
version=${1:?version missing}; out=${2:?output folder missing}
v=$(cat openfoam-version)
name=OpenFOAM-$v
die() { echo "Error: $*" >&2; exit 1; }

# Library paths are fixed at build time, so the build must already be where the app mounts it
[ "$PWD" = /Volumes/$name ] || die "build in /Volumes/$name, see README.md"
[ -x $name/platforms/darwin64ClangDPInt32Opt/bin/foamRun ] || die "run ./build.sh first"
[ ! -e "$out/$name.app" ] || die "$out/$name.app already exists"
mkdir -p "$out"

app="$out/$name.app"
resources="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$resources"
clang -Wall -arch arm64 -mmacosx-version-min=15.0 -o "$app/Contents/MacOS/$name" packaging/launch.c
cp packaging/Info.plist "$app/Contents/"
for key in CFBundleExecutable CFBundleName; do plutil -replace $key -string "$name" "$app/Contents/Info.plist"; done
plutil -replace CFBundleIdentifier -string "io.github.macfoam.openfoam$v" "$app/Contents/Info.plist"
plutil -replace CFBundleShortVersionString -string "$version" "$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$version" "$app/Contents/Info.plist"
cp packaging/icon.icns packaging/openfoam packaging/bashrc packaging/volume openfoam-version LICENSE "$resources/"

# Everything needed to run OpenFOAM and compile against it, without object files and Git data
stage=$(mktemp -d "$PWD/.stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
uuidgen | tee "$stage/.vol_id" > "$resources/vol_id"
rsync -a \
    --exclude .git --exclude "/$name/platforms/*/src" --exclude "/$name/platforms/*/applications" \
    --exclude "/ThirdParty-$v/Zoltan-*" --exclude "/ThirdParty-$v/scotch_*" \
    $name ThirdParty-$v openfoam-version env.sh test.sh LICENSE README.md "$stage/"
hdiutil create -quiet -format ULFO -fs 'Case-sensitive APFS' -volname $name \
    -srcfolder "$stage" "$resources/$name.dmg"

xattr -cr "$app"
codesign --force --deep --sign - "$app"
ditto -c -k --keepParent "$app" "$out/openfoam$v-app.zip"
shasum -a 256 "$out/openfoam$v-app.zip"
