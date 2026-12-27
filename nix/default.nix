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
  version = "2.0.3";
  src = pkgs.fetchurl {
    url = "https://github.com/cjshell/cjsh/releases/download/v${version}/cjsh-v${version}-linux-musl-${cpu}.tar.gz";
    sha256 = {
      x86_64 = "ba038257e9af5451764b61ef27c0019264b50be4870a5c3d02c4f354d3501afd";
      arm64 = "ecbdcc6336b302a3a9dbae855526e3a426e7cfa1efb89cac5e6abaec91969f2a";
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
