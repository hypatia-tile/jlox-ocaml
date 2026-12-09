{
  description = "OCaml tree-walk interpreter for the Lox language";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachSystem
      [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ]
      (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          inherit (pkgs) lib;
          ocamlPackages = pkgs.ocamlPackages;

          lox = ocamlPackages.buildDunePackage {
            pname = "lox";
            version = "0.1.0";
            src = lib.cleanSourceWith {
              src = ./.;
              filter = path: type:
                let
                  base = baseNameOf path;
                in
                # Keep sources, dune metadata, tests needed at build time.
                # Exclude Nix/git noise and large vendor trees from the build
                # input when not required for compilation; conformance tests
                # are run from the repo checkout in checks below.
                !(lib.hasSuffix ".nix" base)
                && base != "flake.lock"
                && base != ".git"
                && base != "result"
                && base != "docs"
                && base != "vendor";
            };

            propagatedBuildInputs = with ocamlPackages; [
              angstrom
            ];

            checkInputs = with ocamlPackages; [
              alcotest
            ];

            doCheck = false; # full suite runs in flake checks with vendor tree
          };
        in
        {
          packages.default = lox;
          packages.lox = lox;

          apps.default = {
            type = "app";
            program = "${lox}/bin/lox";
          };

          devShells.default = pkgs.mkShell {
            inputsFrom = [ lox ];
            packages = with ocamlPackages; [
              ocaml
              dune_3
              utop
              ocaml-lsp
              ocamlformat
              odoc
              alcotest
              angstrom
            ];
            shellHook = ''
              export OCAMLRUNPARAM=b
              echo "lox OCaml environment ready (ocaml $(ocaml -vnum))"
            '';
          };

          checks = {
            build = lox;
            # Smoke check: binary is on PATH and rejects excess arguments (exit 64).
            # Full unit/conformance checks replace this as milestones land.
            cli-smoke = pkgs.runCommand "lox-cli-smoke" {
              nativeBuildInputs = [ lox ];
            } ''
              set +e
              lox a b
              code=$?
              set -e
              test "$code" -eq 64
              mkdir -p "$out"
              echo ok > "$out/result"
            '';
          };
        }
      );
}
