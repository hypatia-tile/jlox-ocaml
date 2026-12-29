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
              filter =
                path: type:
                let
                  base = baseNameOf path;
                in
                !(lib.hasSuffix ".nix" base)
                && base != "flake.lock"
                && base != ".git"
                && base != "result"
                && base != "docs"
                && base != "vendor"
                && base != "examples";
            };

            propagatedBuildInputs = with ocamlPackages; [ angstrom ];

            checkInputs = with ocamlPackages; [ alcotest ];

            doCheck = true;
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
            cli-smoke =
              pkgs.runCommand "lox-cli-smoke"
                { nativeBuildInputs = [ lox ]; }
                ''
                  set +e
                  lox a b
                  code=$?
                  set -e
                  test "$code" -eq 64
                  mkdir -p "$out"
                  echo ok > "$out/result"
                '';
            conformance =
              pkgs.runCommand "lox-conformance"
                { nativeBuildInputs = [ lox ]; }
                ''
                  lox-conformance ${./vendor/craftinginterpreters-tests} "$(command -v lox)"
                  mkdir -p "$out"
                  echo ok > "$out/result"
                '';
            # The package source leaves out examples/, so build the demos here.
            learning-demos =
              pkgs.runCommandCC "lox-learning-demos"
                {
                  nativeBuildInputs = with ocamlPackages; [
                    ocaml
                    dune_3
                    findlib
                  ];
                  buildInputs = with ocamlPackages; [
                    angstrom
                    alcotest
                  ];
                }
                ''
                  cp ${./dune-project} dune-project
                  cp -r ${./examples/learning} learning
                  chmod -R u+w learning
                  dune build ./learning
                  for demo in angstrom/backtracking angstrom/numbers alcotest/demo; do
                    "./_build/default/learning/$demo.exe"
                  done
                  mkdir -p "$out"
                  echo ok > "$out/result"
                '';
          };
        }
      );
}
