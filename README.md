# Packages for cjsh

This repository contains recipes for [CJ’s Shell](https://github.com/cjshell/cjsh).
For Homebrew, use [cjshell/tap](https://github.com/cjshell/homebrew-tap).

## Arch Linux

The [source recipe](aur/cjsh/PKGBUILD) builds the release tag and verifies its checksum.
The [AUR listing](https://aur.archlinux.org/packages/cjsh) can differ until the maintainer publishes the update.
Another maintainer manages [cjsh-bin](https://aur.archlinux.org/packages/cjsh-bin).

On Arch Linux, install `base-devel` and Git. Review the recipe.
Run these commands as a regular user.

```sh
cd aur/cjsh
makepkg -si
```

The [update workflow](#releases) changes the recipe for each release.
Copy `PKGBUILD`, `.SRCINFO`, and `cjsh.install` into the existing AUR checkout.
Follow the [AUR submission guide](https://wiki.archlinux.org/title/AUR_submission_guidelines) to publish them.

## Debian, Fedora, and Alpine Linux

To install the published packages, follow the [installation guide](https://cjshell.github.io/cjsh/how-to/install/#package-managers).

The build uses the static Linux binaries from [GitHub Releases](https://github.com/cjshell/cjsh/releases).
It verifies both archives against [the pinned checksums](linux/SHA256SUMS) before it runs nFPM.

1. Install Docker, curl, tar, and shasum.
2. Run `./linux/build.sh` to create DEB, RPM, and APK files in `linux/dist/` for x86-64 and ARM64.
3. Run `./linux/test.sh` to test each package in an isolated container. Docker must support both architectures.

These commands create local packages. The packages add `/usr/bin/cjsh` to `/etc/shells`.

### Publish to Gemfury

The [publish workflow](.github/workflows/publish.yml) uploads the packages to the `cjshell` account on [Gemfury](https://gemfury.com).
It needs a Gemfury push token in the `GEMFURY_PUSH_TOKEN` repository secret.

If only the packaging changes, publish the same version again:

1. Increase `release` in [the package settings](linux/nfpm.yaml).
2. Merge the change into `main`.
3. Push a tag with the version and the release number, such as `v2.0.3-2`.

Gemfury rejects a version that it already has. If an upload fails, run the workflow again to send the remaining files.
The second run reports an error for each file that the first run sent.

Gemfury makes the first upload of each package type private. Open the package in the Gemfury dashboard and make it public.
Later versions stay public.

## Nix

On x86-64 or ARM64 Linux, use Nix with a configured `nixpkgs` channel.

```sh
nix-build ./nix
./result/bin/cjsh --version
```

The [update workflow](#releases) changes [the Nix expression](nix/default.nix) for each release.

## Releases

The [update workflow](.github/workflows/update.yml) requests a check for a new cjsh release every ten minutes. GitHub can delay or skip these checks. For a new release, it does these steps:

1. Check the signature of the release checksums.
2. Run `./update.sh` to change the version and the checksums in all recipes.
3. Run the package checks.
4. Merge the change into `main`, and push the tag of the new packages.
5. Start the publish workflow.

To start the update immediately, run `gh workflow run update.yml -R cjshell/packaging`.
If a check fails, the workflow keeps the change on an `update/` branch. The schedule does not try that version again.
Correct the cause, and then start the workflow manually.

GitHub stops the schedule after 60 days without a commit. Start the workflow manually then.

Only the AUR needs a manual step. Another maintainer updates `cjsh-bin`.
