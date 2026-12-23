<img src="images/logo.svg" width="120" alt="">

# macfoam

[![Build](https://github.com/macfoam/macfoam/actions/workflows/build.yml/badge.svg)](https://github.com/macfoam/macfoam/actions/workflows/build.yml)
[![Homebrew install test](https://img.shields.io/github/actions/workflow/status/macfoam/homebrew-openfoam/test.yml?branch=main&label=homebrew%20install)](https://github.com/macfoam/homebrew-openfoam/actions/workflows/test.yml)
[![Release](https://img.shields.io/github/v/release/macfoam/macfoam?include_prereleases&label=release)](https://github.com/macfoam/macfoam/releases)
[![Downloads](https://img.shields.io/github/downloads/macfoam/macfoam/total)](https://github.com/macfoam/macfoam/releases)
[![Homebrew cask](https://img.shields.io/badge/homebrew%20cask-macfoam%2Fopenfoam%2Fopenfoam%4014-informational)](https://github.com/macfoam/homebrew-openfoam)

Builds [OpenFOAM 14](https://openfoam.org) from the OpenFOAM Foundation natively on macOS, without Docker or a virtual machine.

> **Status: experimental.** Tested on one Apple silicon Mac. One case has been [compared with Linux](#comparison-with-linux) and agrees. Check your own type of case before relying on the results.

Tested on macOS 27.2:

- `cavity`: serial, and parallel on 4 cores with Scotch, with matching results
- `motorBikeSteady`: parallel `snappyHexMesh` with PT-Scotch and 500 iterations on 6 cores
- `coded` function objects, and stopping on floating point errors (`FOAM_SIGFPE`)

## Install

You need an Apple silicon Mac with macOS 15 Sequoia or later, and [Homebrew](https://brew.sh):

```sh
brew install macfoam/openfoam/openfoam@14
```

This also installs Open MPI.

- Update: `brew update && brew upgrade --cask openfoam@14`
- Remove: `brew uninstall --cask openfoam@14`

Homebrew may print warnings during the install. [What they mean](https://github.com/macfoam/homebrew-openfoam#homebrew-messages).

## Use

Open the **OpenFOAM-14** app, or type `openfoam14` in a terminal, to start a session. To run a single command, put it after the name: `openfoam14 blockMesh`.

- OpenFOAM lives on a read-only disk image that is mounted while you use it, because it needs a case-sensitive disk. You can eject it from the Finder afterwards.
- Keep your cases anywhere you like.
- Your own solvers and libraries go to `$FOAM_USER_APPBIN` and `$FOAM_USER_LIBBIN`. Compiling them needs Apple's command line tools (`xcode-select --install`).
- View results with the [ParaView app](https://www.paraview.org/download/).

Apple has not checked (notarised) the app, so the Homebrew package removes the download warning for it.

## Build from source

You need Apple's command line tools, Homebrew and about 5 GB of free space. The build goes on its own case-sensitive disk, stored as a single file in your home folder:

```sh
brew install open-mpi
hdiutil create -size 20g -type SPARSEBUNDLE -fs 'Case-sensitive APFS' -volname OpenFOAM-14 ~/OpenFOAM-14-build.sparsebundle
hdiutil attach ~/OpenFOAM-14-build.sparsebundle
cd /Volumes/OpenFOAM-14
git init -b main
git remote add origin https://github.com/macfoam/macfoam
git pull origin main
./build.sh
./test.sh
source env.sh
```

The build uses all CPU cores. To keep the Mac responsive, limit it: `WM_NCOMPPROCS=4 ./build.sh`. After a restart, attach the disk again before `source env.sh`.

`./package.sh <version> <output folder>` packs the build into the app. Pushing a tag such as `v0.14.0` makes GitHub build, test and publish it.

The middle number of a version is the OpenFOAM version, and the last one counts our own fixes and updates: `0.14.0`, then `0.14.1`. The leading `0` means experimental. The first package, `0.1.0`, predates this scheme.

## Comparison with Linux

`motorBikeSteady`, 500 iterations on 6 cores, against the unmodified openfoam.org Ubuntu packages (`14-a4867fc914c1`). The case files are identical, and none of the 18 upstream commits between the two versions affects this case.

**Same mesh.** Volume-weighted RMS difference from the macOS result, relative to the RMS of the field:

| Field | Linux (ARM) | macOS again, mesh split differently between cores |
|---|---|---|
| `U` | 0.12% | 0.07% |
| `p` | 1.3% | 1.1% |
| `k` | 3.9% | 2.1% |
| `omega` | 2.9% | 3.1% |
| `nut` | 0.07% | 0.05% |

Changing to Linux moves the result by less than twice as much as changing the parallel decomposition on the same Mac. Average drag on this mesh is 0.4009 on macOS and 0.4007 on Linux.

**Each platform's own mesh.** Force coefficients averaged over the last 100 iterations:

| Meshed on | Cells | Cd | Cl |
|---|---|---|---|
| macOS (Apple silicon) | 354,813 | 0.4006 | 0.0748 |
| Linux (ARM) | 354,641 | 0.4047 | 0.0735 |
| Linux (Intel, emulated; solved on Linux ARM) | 354,375 | 0.4010 | 0.0706 |

`snappyHexMesh` does not give identical meshes on different platforms, including between the two Linux packages. Lift is sensitive to this: the two Linux meshes differ by more than macOS and Linux ARM do.

`surfaceFeatures` finds the same feature edges, but labels 960 of 20,867 differently (convex or concave). All 960 lie between identical back-to-back triangles, where the label depends on rounding.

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

The app and Homebrew package follow the design of [OpenFOAM.app](https://github.com/gerlero/openfoam-app) by Gabriel Gerlero, which provides the separate openfoam.com versions.

This project is not affiliated with or endorsed by OpenCFD Ltd or the OpenFOAM Foundation. OPENFOAM® is a registered trade mark of OpenCFD Ltd.

Licensed under the GPL v3, like OpenFOAM.
