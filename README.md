<div align="center">
<img src="images/logo.svg" width="140" alt="">

# macfoam

**[OpenFOAM 14](https://openfoam.org) from the OpenFOAM Foundation as a native Mac app.** No Docker, no virtual machine.

[Website](https://macfoam.github.io)

[![Build](https://github.com/macfoam/macfoam/actions/workflows/build.yml/badge.svg)](https://github.com/macfoam/macfoam/actions/workflows/build.yml)
[![Homebrew install test](https://img.shields.io/github/actions/workflow/status/macfoam/homebrew-openfoam/test.yml?branch=main&label=homebrew%20install)](https://github.com/macfoam/homebrew-openfoam/actions/workflows/test.yml)
[![Release](https://img.shields.io/github/v/release/macfoam/macfoam?include_prereleases&label=release)](https://github.com/macfoam/macfoam/releases)
[![Downloads](https://img.shields.io/github/downloads/macfoam/macfoam/total)](https://github.com/macfoam/macfoam/releases)
[![Homebrew cask](https://img.shields.io/badge/homebrew%20cask-macfoam%2Fopenfoam%2Fopenfoam%4014-informational)](https://github.com/macfoam/homebrew-openfoam)
</div>

## Install

You need an Apple silicon Mac with macOS 15 Sequoia or later, and [Homebrew](https://brew.sh).

```sh
brew install macfoam/openfoam/openfoam@14
```

## Use

Open the **OpenFOAM-14** app, or start a session from a terminal:

```sh
openfoam14
```

Or run a single command. This one copies, meshes and solves the wind-around-buildings tutorial in a few minutes:

```sh
openfoam14 bash -c 'mkdir -p $FOAM_RUN && cp -r $FOAM_TUTORIALS/incompressibleFluid/windAroundBuildings $FOAM_RUN && cd $FOAM_RUN/windAroundBuildings && ./Allrun'
```

> **Experimental.** One case has been compared with Linux and agrees. Check your own type of case before relying on the results.

## Questions

<details><summary><b>How do I update or uninstall it?</b></summary>

- Update: `brew update && brew upgrade --cask openfoam@14`
- Uninstall: `brew uninstall --cask openfoam@14`. Your cases and solvers in `~/OpenFOAM` stay.

Homebrew's warnings are explained [here](https://github.com/macfoam/homebrew-openfoam#questions).
</details>

<details><summary><b>How do I view results in ParaView?</b></summary>

Get the [ParaView app](https://www.paraview.org/download/), create an empty file ending in `.foam` in the case folder, and open it in ParaView. The ParaView reader plugins are not included.
</details>

<details><summary><b>Can I compile my own solvers?</b></summary>

Yes, with Apple's command line tools (`xcode-select --install`). OpenFOAM itself is on a read-only disk image, so put your solvers and libraries in `$FOAM_USER_APPBIN` and `$FOAM_USER_LIBBIN`.
</details>

<details><summary><b>What is a disk called OpenFOAM-14 doing in my Finder?</b></summary>

OpenFOAM needs a case-sensitive disk, so it lives on its own read-only one, mounted while you use it. You can eject it afterwards. Your cases can be anywhere.
</details>

<details><summary><b>What does not work?</b></summary>

- METIS, ParMETIS and Zoltan are not included. Use `scotch`, `simple` or `hierarchical` for parallel runs.
- Intel Macs are untested.
- Apple has not checked (notarised) the app. The Homebrew package removes the download warning.
- Runs print harmless `using fallback library name` warnings, because cases ask for Linux `.so` libraries.
</details>

<details><summary><b>Do the results match Linux?</b></summary>

`motorBikeSteady`, 500 iterations on 6 cores, against the unmodified openfoam.org Ubuntu packages (`14-a4867fc914c1`). The case files are identical, and none of the 18 upstream commits between the two versions affects this case.

Volume-weighted RMS difference from the macOS result, relative to the RMS of the field:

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
</details>

<details><summary><b>I use OpenFOAM from openfoam.com. Is this the same?</b></summary>

No, it is a separate version. For openfoam.com, use [OpenFOAM.app](https://github.com/gerlero/openfoam-app). Both can be installed at the same time.
</details>

<details><summary><b>How do I build it from source?</b></summary>

You need Apple's command line tools and about 5 GB of free space. The build goes on its own case-sensitive disk, stored as one file in your home folder:

```sh
brew install open-mpi
hdiutil create -size 20g -type SPARSEBUNDLE -fs 'Case-sensitive APFS' -volname OpenFOAM-14 ~/OpenFOAM-14-build.sparsebundle
hdiutil attach ~/OpenFOAM-14-build.sparsebundle
cd /Volumes/OpenFOAM-14
git init -b main
git remote add origin https://github.com/macfoam/macfoam
git pull origin main
./build.sh && ./test.sh
source env.sh
```

It uses all CPU cores; limit it with `WM_NCOMPPROCS=4 ./build.sh`. After a restart, attach the disk again before `source env.sh`. Releases and upstream updates are covered in [MAINTAINING.md](MAINTAINING.md).
</details>

## Credits

The macOS port is by Sebastian Rath ([rathse/openfoam-macos](https://github.com/rathse/openfoam-macos)) and builds on Alexey Matveichev's [openfoam-os-x](https://github.com/mrklein/openfoam-os-x). The app and Homebrew package follow the design of [OpenFOAM.app](https://github.com/gerlero/openfoam-app) by Gabriel Gerlero. Licensed under the GPL v3, like OpenFOAM.

<sub>Not affiliated with or endorsed by OpenCFD Ltd or the OpenFOAM Foundation. OPENFOAM® is a registered trade mark of OpenCFD Ltd.</sub>
