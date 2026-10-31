# Pinned frp build — mirrors nixpkgs master's pkgs/by-name/fr/frp (0.71.1),
# not the nixos-26.05 expression (0.66.0): upstream now embeds npm-built
# dashboards (web/*/dist) into the binaries, so the go build needs the
# dashboard derivations copied in first. Keeps frps from drifting with
# nixpkgs bumps (frpc clients must be <= frps at handshake).
# To bump: update `version` + the three hashes (`nix build .#frp` prints the
# wanted hash on each mismatch), cross-checked against nixpkgs master.
{
  lib,
  buildGoModule,
  buildNpmPackage,
  fetchFromGitHub,
}:

let
  version = "0.71.1";

  src = fetchFromGitHub {
    owner = "fatedier";
    repo = "frp";
    tag = "v${version}";
    hash = "sha256-s+D8CL0wGfnl9xPHFQ0poIHaV55hpKHKOt/be27YJvA=";
  };

  # frpc/frps admin dashboards, go:embed'ed as web/<name>/dist by the go build.
  dashboard = name:
    buildNpmPackage {
      pname = "${name}-dashboard";
      inherit version src;
      sourceRoot = "source/web";
      preBuild = ''
        pushd ${name}
      '';
      installPhase = ''
        runHook preInstall
        cp -r dist $out
        runHook postInstall
      '';
      # One web/package-lock.json covers both dashboards.
      npmDepsHash = "sha256-yiQK196bsGijjA9VyWSnWgK9k6o39a098YELOTfyScU";
      meta = {
        description = "Dashboard for frp";
        license = lib.licenses.asl20;
      };
    };
in
buildGoModule {
  pname = "frp";
  inherit version src;

  vendorHash = "sha256-2JLUcSfvZjwTWPbvdJbhgi6eE9m4ep+75vLpF7ILrRQ=";

  doCheck = false;

  subPackages = [
    "cmd/frpc"
    "cmd/frps"
  ];

  preBuild = ''
    cp -r ${dashboard "frpc"} web/frpc/dist
    cp -r ${dashboard "frps"} web/frps/dist
  '';

  meta = {
    description = "Fast reverse proxy";
    homepage = "https://github.com/fatedier/frp";
    license = lib.licenses.asl20;
  };
}
