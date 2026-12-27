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
  version = "2.1.0";
  src = pkgs.fetchurl {
    url = "https://github.com/cjshell/cjsh/releases/download/v${version}/cjsh-v${version}-linux-musl-${cpu}.tar.gz";
    sha256 = {
      x86_64 = "433309fc0d1a66877328efe86a13de6e34c1fa263bfcaae35879bb376c3fa569";
      arm64 = "8d420fd6702d1076892ba1be1e1745ae113c705ef3beac1d8ee858a0b627345b";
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
