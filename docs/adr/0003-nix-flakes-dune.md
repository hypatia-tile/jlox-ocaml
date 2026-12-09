# ADR 0003: Nix flakes with nixpkgs OCaml and Dune

* Status: Accepted
* Date: 2026-12-09
* Related: `flake.nix`, [docs/environment.md](../environment.md)

## Context

The project requires a reproducible development, build, and test environment via
Nix flakes (`nix develop`, `nix build`, `nix flake check`), supporting Linux and
macOS where practical. An OCaml toolchain, Angstrom, and test tools must come
from the flake rather than ambient global installs.

## Decision

* Use a flake with `nixpkgs` (pinned via `flake.lock`) and
  `flake-utils` for per-system attributes.
* Build the interpreter with nixpkgs `ocamlPackages.buildDunePackage`.
* Depend on `angstrom` and `alcotest` from the same `ocamlPackages` set as the
  compiler to avoid version skew.
* Expose:
  * `packages.default` — the `lox` executable
  * `devShells.default` — compiler, dune, lsp, utop, ocamlformat, project deps
  * `checks` — package build plus automated tests

## Alternatives considered

1. **opam switch inside the repo without Nix** — common for OCaml, but fails the
   flake reproducibility requirement.
2. **opam-nix / custom opam2nix overlays** — powerful for complex opam graphs;
   unnecessary while all dependencies exist in nixpkgs.
3. **nixpkgs + Dune via `buildDunePackage` (selected)** — minimal moving parts,
   documented on the [NixOS OCaml wiki](https://wiki.nixos.org/wiki/OCaml).

## Consequences

* Developers need Nix with flakes enabled; they do not need a global opam switch.
* Lockfile updates are deliberate (`nix flake update`) and reviewed.
* Verified platforms must be distinguished from merely listed `systems`.

## Revisit when

A dependency disappears from nixpkgs or needs an unreleased Angstrom; then
consider an overlay or opam-nix.
