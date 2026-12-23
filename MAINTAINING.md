# Maintaining macfoam

| Path | Contents |
|---|---|
| `openfoam-version` | The OpenFOAM version. Every script and the GitHub build read it from here |
| `OpenFOAM-14`, `ThirdParty-14` | Submodules: forks of the official repositories, our changes on their `macos` branch |
| `packaging` | The Mac app |

## Release

Versions are `0.<OpenFOAM version>.<our release>`, such as `0.14.1`. The leading `0` means experimental.

1. Push a tag: `git tag v0.14.1 && git push origin v0.14.1`. GitHub builds, tests and publishes it.
2. In [homebrew-openfoam](https://github.com/macfoam/homebrew-openfoam), set `version` and `sha256` (it is in the release notes) in `Casks/openfoam@14.rb`.

To publish a build from your own Mac instead, run `./package.sh 0.14.1 <output folder>` and create the release yourself. GitHub then only checks it.

## Take in upstream changes

```sh
cd OpenFOAM-14
git remote add upstream https://github.com/OpenFOAM/OpenFOAM-14   # first time only
git fetch --unshallow origin                                      # first time only
git fetch upstream
git switch macos
git tag macos-$(date +%F) && git push origin --tags               # keeps earlier commits of this repository working
git rebase upstream/master
```

Rebuild, run `./test.sh`, push with `--force-with-lease`, then commit the new submodule version here.

## Move to a new OpenFOAM version

The example is 15. Versions install side by side, so 14 keeps working.

1. **Keep 14 maintainable:** `git switch main && git push origin main:openfoam-14`. Fixes for 14 go to that branch, and `v0.14.x` tags on it still publish.
2. **Fork** `OpenFOAM/OpenFOAM-15` and `OpenFOAM/ThirdParty-15` into macfoam:

    ```sh
    for r in OpenFOAM ThirdParty; do gh repo fork OpenFOAM/$r-15 --org macfoam --clone=false; done
    ```

3. **Carry our changes over.** On a case-sensitive disk, for each of the two repositories:

    ```sh
    git clone https://github.com/macfoam/OpenFOAM-15 && cd OpenFOAM-15
    git remote add old https://github.com/macfoam/OpenFOAM-14 && git fetch old
    git remote add old-upstream https://github.com/OpenFOAM/OpenFOAM-14 && git fetch old-upstream
    git switch -c macos
    git cherry-pick old-upstream/master..old/macos
    git push -u origin macos
    ```

    Then make `macos` the default branch: `gh repo edit macfoam/OpenFOAM-15 --default-branch macos`.
4. **Switch this repository** on a disk named `OpenFOAM-15` (see "build it from source" in the README):

    ```sh
    echo 15 > openfoam-version
    for r in OpenFOAM ThirdParty; do
        git rm -q $r-14
        git submodule add -b macos --depth 1 https://github.com/macfoam/$r-15
        git config -f .gitmodules submodule.$r-15.shallow true
        git config -f .gitmodules submodule.$r-15.ignore dirty
    done
    ```

    Replace 14 with 15 in the README, but not in the comparison with Linux: repeat that one.
5. **Build and test:** `./build.sh && ./test.sh`, then release `v0.15.0`.
6. **Homebrew:** `sed 's/14/15/g' Casks/openfoam@14.rb > Casks/openfoam@15.rb`, then set `version` and `sha256`. The tap's test covers every cask in the folder.
7. **Website:** set `openfoam: 15` in `_config.yml` of [macfoam.github.io](https://github.com/macfoam/macfoam.github.io), and update the comparison there once it has been repeated.

On 22 December 2026, our changes merged into OpenFOAM's development version without conflicts. That does not show that it compiles.
