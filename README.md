# macfoam

Builds [OpenFOAM 14](https://openfoam.org) from the OpenFOAM Foundation natively on macOS, without Docker or a virtual machine.

> **Status: experimental.** Tested on one Apple silicon Mac and not yet compared with a Linux build. Do that before relying on the results.

Tested on macOS 27.2:

- `cavity`: serial, and parallel on 4 cores with Scotch, with matching results
- `motorBikeSteady`: parallel `snappyHexMesh` with PT-Scotch and 500 iterations on 6 cores
- `coded` function objects, and stopping on floating point errors (`FOAM_SIGFPE`)

## Install

You need Apple's command line tools (`xcode-select --install`), [Homebrew](https://brew.sh) and about 5 GB of free space.

OpenFOAM needs a case-sensitive disk, which Macs don't have by default. This creates one as a single file in your home folder:

```sh
brew install open-mpi
hdiutil create -size 30g -type SPARSEBUNDLE -fs 'Case-sensitive APFS' -volname macfoam ~/macfoam.sparsebundle
hdiutil attach ~/macfoam.sparsebundle
git clone --recurse-submodules --shallow-submodules https://github.com/macfoam/macfoam /Volumes/macfoam/macfoam
cd /Volumes/macfoam/macfoam
./build.sh
./test.sh
```

The build uses all CPU cores. To keep the Mac responsive, limit it: `WM_NCOMPPROCS=4 ./build.sh`.

## Use

After a restart, attach the disk again. Then load OpenFOAM in each new terminal:

```sh
hdiutil attach ~/macfoam.sparsebundle
source /Volumes/macfoam/macfoam/env.sh
```

View results with the [ParaView app](https://www.paraview.org/download/).

## Limitations

- METIS, ParMETIS and Zoltan are not included. Use `scotch`, `simple` or `hierarchical` for parallel runs.
- Runs print harmless `using fallback library name` warnings: cases ask for Linux `.so` libraries and get the `.dylib` version.
- Not tested on Intel Macs.
- The ParaView reader plugins are not built. Open the case through an empty `.foam` file instead.

## How it is organised

| Path | Contents |
|---|---|
| `OpenFOAM-14` | Submodule: [fork](https://github.com/macfoam/OpenFOAM-14) of the official source, changes on the `macos` branch |
| `ThirdParty-14` | Submodule: [fork](https://github.com/macfoam/ThirdParty-14) of the official third-party package, changes on the `macos` branch |

To take in upstream changes:

```sh
cd OpenFOAM-14
git remote add upstream https://github.com/OpenFOAM/OpenFOAM-14   # first time only
git fetch --unshallow origin                                      # first time only
git fetch upstream
git switch macos
git rebase upstream/master
```

Rebuild, run `./test.sh`, push the branch with `--force-with-lease`, then commit the new submodule version here. Tag the old `macos` commit first, so earlier versions of this repository keep working.

## Credits

The macOS port is by Sebastian Rath ([rathse/openfoam-macos](https://github.com/rathse/openfoam-macos)) and builds on Alexey Matveichev's [openfoam-os-x](https://github.com/mrklein/openfoam-os-x).

This project is not affiliated with or endorsed by OpenCFD Ltd or the OpenFOAM Foundation. OPENFOAM® is a registered trade mark of OpenCFD Ltd.

Licensed under the GPL v3, like OpenFOAM.
