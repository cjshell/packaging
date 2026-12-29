{ pkgs ? import <nixpkgs> { } }:
let
  targets = {
    x86_64-linux = "x86_64";
    aarch64-linux = "arm64";
  };
  cpu = targets.${pkgs.stdenv.hostPlatform.system};
in
pkgs.stdenvNoCC.mkDerivation rec {
  pname = "cjsh";
  version = "2.2.1";
  src = pkgs.fetchurl {
    url = "https://github.com/cjshell/cjsh/releases/download/v${version}/cjsh-v${version}-linux-musl-${cpu}.tar.gz";
    sha256 = {
      x86_64 = "c2f55e4dc249deb25d12cc00c86447e79aa9a6428ad1b05dd886c0f236b4b744";
      arm64 = "5b0c5a2ebb0287a8c876f63b322f9d1d8d2631afc2790803f7050560844fdde2";
    }.${cpu};
  };
  # The release binary uses static linking and contains no debug symbols.
  dontPatchELF = true;
  dontStrip = true;
  installPhase = ''
    install -Dm755 cjsh "$out/bin/cjsh"
    install -Dm644 -t "$out/share/man/man1" cjsh.1
    install -Dm644 -t "$out/share/licenses/cjsh" LICENSE THIRD_PARTY_NOTICES
  '';
  # NixOS needs this path before it accepts cjsh as a login shell.
  passthru.shellPath = "/bin/cjsh";
  doInstallCheck = true;
  installCheckPhase = ''
    "$out/bin/cjsh" --version | grep -F "cjsh v$version "
    test "$("$out/bin/cjsh" -c 'echo hello')" = hello
  '';
  meta = {
    description = "A POSIX shell with interactive completion and syntax highlighting";
    homepage = "https://github.com/cjshell/cjsh";
    license = pkgs.lib.licenses.mit;
    platforms = builtins.attrNames targets;
    mainProgram = "cjsh";
  };
}
