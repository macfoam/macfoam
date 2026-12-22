# macfoam

Builds [OpenFOAM 14](https://openfoam.org) from the OpenFOAM Foundation natively on macOS, without Docker or a virtual machine.

> **Status: experimental.** Tested on one Apple silicon Mac. One case has been [compared with Linux](#comparison-with-linux) and agrees. Check your own type of case before relying on the results.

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

## Comparison with Linux

`motorBikeSteady`, 500 iterations on 6 cores, against the official openfoam.org Ubuntu packages (`14-a4867fc914c1`). The case files are identical, and none of the 18 upstream commits between the two versions affects this case.

**Same mesh.** Volume-weighted RMS difference from the macOS result, relative to the RMS of the field:

| Field | Linux (ARM) | macOS again, mesh split differently between cores |
|---|---|---|
| `U` | 0.07% | 0.12% |
| `p` | 1.0% | 1.7% |
| `k` | 2.9% | 4.5% |
| `omega` | 3.7% | 3.6% |
| `nut` | 0.09% | 0.10% |

Changing to Linux moves the result about as much as, or less than, changing the parallel decomposition on the same Mac.

**Each platform's own mesh.** Force coefficients averaged over the last 100 iterations:

| Meshed on | Cells | Cd | Cl |
|---|---|---|---|
| macOS (Apple silicon) | 354,514 | 0.4011 | 0.0763 |
| Linux (ARM) | 354,641 | 0.4030 | 0.0726 |
| Linux (Intel, emulated; solved on Linux ARM) | 354,375 | 0.4022 | 0.0656 |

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

This project is not affiliated with or endorsed by OpenCFD Ltd or the OpenFOAM Foundation. OPENFOAM® is a registered trade mark of OpenCFD Ltd.

Licensed under the GPL v3, like OpenFOAM.
