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

For a release, update `pkgver` and reset `pkgrel` to 1.
Verify the tag before you update the checksum with `makepkg -g`.
Regenerate the metadata with `makepkg --printsrcinfo > .SRCINFO`.
Copy both files and `cjsh.install` into the existing AUR checkout after the checks pass.
Follow the [AUR submission guide](https://wiki.archlinux.org/title/AUR_submission_guidelines) to publish them.

## Debian, Fedora, and Alpine Linux

To install the published packages, follow the [installation guide](https://cjshell.github.io/cjsh/how-to/install/#package-managers).

The build uses the static Linux binaries from [GitHub Releases](https://github.com/cjshell/cjsh/releases).
It verifies both archives against [the pinned checksums](linux/SHA256SUMS) before it runs nFPM.

1. Install Docker, curl, tar, and shasum.
2. Run `./linux/build.sh` to create DEB, RPM, and APK files in `linux/dist/` for x86-64 and ARM64.
3. Run `./linux/test.sh` to test each package in an isolated container. Docker must support both architectures.

These commands create local packages. The packages add `/usr/bin/cjsh` to `/etc/shells`.

### Publish a release

The [publish workflow](.github/workflows/publish.yml) uploads the packages to the `cjshell` account on [Gemfury](https://gemfury.com).
It needs a Gemfury push token in the `GEMFURY_PUSH_TOKEN` repository secret.

1. Update the version in [the build script](linux/build.sh).
2. Copy the two `linux-musl` checksums from the `SHA256SUMS` file of the cjsh release into [the checksum file](linux/SHA256SUMS).
3. Set `release` to 1 in [the package settings](linux/nfpm.yaml). If only the packaging changes, keep the version and increase `release`.
4. Merge the change into `main`.
5. Push a tag with the version and the release number, such as `v2.0.3-1`.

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

For a release, update the version and both archive hashes in [the Nix expression](nix/default.nix).
