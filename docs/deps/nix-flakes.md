# Learning Guide: Nix Flakes (and nixpkgs OCaml)

Nix supplies the **reproducible toolchain** for this project: compiler, Angstrom,
Alcotest, Dune, and editor tools. The interpreter’s language semantics do not
depend on Nix; the *engineering claim* that builds and checks are repeatable does.

## Problem domain

“Works on my machine” fails when compilers, libraries, and CLI tools drift.
Package managers that mutate global state make yesterday’s build hard to
reproduce. Nix describes packages as **pure functions of their inputs** and
stores results in an immutable `/nix/store` paths.

Flakes add a **locked, composable interface** for those descriptions:
inputs (e.g. a `nixpkgs` revision) are pinned in `flake.lock`, and outputs
(`packages`, `devShells`, `checks`) are defined uniformly.

Authoritative references:

* [Nix language tutorial](https://nix.dev/tutorials/first-steps/nix-language)
* [Flake command reference](https://nix.dev/manual/nix/stable/command-ref/new-cli/nix3-flake.html)
* [nixpkgs OCaml chapter](https://nixos.org/manual/nixpkgs/stable/#ocaml) /
  [NixOS Wiki — OCaml](https://wiki.nixos.org/wiki/OCaml)
* [buildDunePackage](https://nixos.org/manual/nixpkgs/stable/#ocaml) (Dune projects inside Nix)

## Design philosophy

* **Purity:** a derivation’s result should depend only on declared inputs (within
  practical sandbox limits).
* **Pinning:** `flake.lock` records exact revisions/hashes so two checkouts agree.
* **One package set for OCaml:** take `ocaml`, `angstrom`, `alcotest`, and `dune`
  from the same `ocamlPackages` attribute set so ABI/compiler versions match.
* **Separate concerns:** `devShells` add DX tools; `packages` are what you ship;
  `checks` are automated gates (`nix flake check`).

## Central abstractions

| Abstraction | In this flake | Meaning |
|-------------|----------------|---------|
| Input | `nixpkgs`, `flake-utils` | External dependency of the flake |
| Lock | `flake.lock` | Concrete revisions of inputs |
| Output | `packages.default`, `devShells.default`, `checks.*` | What `nix build` / `develop` / `check` use |
| Derivation | `buildDunePackage { … }` | Build plan → store path |
| `ocamlPackages` | `pkgs.ocamlPackages` | Compiler-aligned OCaml libraries |
| `buildDunePackage` | wraps this repo’s Dune project | Runs Dune in the Nix sandbox |
| `mkShell` / `inputsFrom` | `devShells.default` | Shell that includes the package’s deps plus tools |

Commands:

```bash
nix develop          # enter shell
nix build            # build packages.default → ./result
nix flake check      # evaluate and build checks
nix flake update     # refresh lock (deliberate)
```

## How operations compose

```
flake.lock
   │ pins
   ▼
nixpkgs ──▶ ocamlPackages ──▶ angstrom, alcotest, dune, ocaml
                 │
                 ├── buildDunePackage (src = filtered repo)
                 │         │
                 │         └── packages.default = lox (+ lox-conformance)
                 │
                 └── mkShell { inputsFrom = [ lox ]; packages = [ utop lsp … ] }

checks.conformance = runCommand { nativeBuildInputs = [ lox ]; }
                       "lox-conformance <vendored-tests> $(command -v lox)"
```

`lib.cleanSourceWith` filters the source copied into the sandbox (e.g. excluding
`docs/` and `vendor/` from the *compile* input). Conformance still sees
`vendor/` because the check derivation references
`${./vendor/craftinginterpreters-tests}` separately.

## Properties, limitations, pitfalls

1. **Flakes need experimental features** (`nix-command` flakes)—documented in
   [environment.md](../environment.md).
2. **Git-tracked sources:** `nix build` uses the Git tree; uncommitted files may
   be invisible to the build. Commit (or `git add`) before trusting `nix build`.
3. **Filter vs need:** excluding `vendor/` from the package `src` keeps builds
   smaller but means unit tests inside `doCheck` cannot see those files unless
   another path is provided.
4. **`systems` vs verified:** listing `aarch64-darwin` means the expression is
   intended to evaluate there; it does not mean this project ran there
   ([limitations.md](../limitations.md)).
5. **Lockfile churn:** `nix flake update` can move the compiler or Angstrom;
   treat updates as reviewed dependency bumps.
6. **Sandbox network:** builds cannot freely download; all deps must come from
   Nix inputs/caches.

## Mapping onto this interpreter

| Project requirement | Nix encoding |
|---------------------|--------------|
| Reproducible OCaml + Angstrom | `propagatedBuildInputs = [ angstrom ]` on `buildDunePackage` |
| Developer REPL/LSP | `devShells.default` packages |
| Gate on unit tests | `doCheck = true` |
| Gate on official Lox suite | `checks.conformance` running `lox-conformance` |
| CLI smoke | `checks.cli-smoke` (exit 64 on bad arity) |
| Learning demos stay buildable | `checks.learning-demos` builds and runs `examples/learning/` |

Nix does not interpret Lox. It guarantees the *same Angstrom and compiler* that
the guides and CI describe.

## Why these APIs / patterns

* **`flake-utils.lib.eachSystem`:** share one expression across intended
  platforms without copy-paste.
* **`buildDunePackage` rather than raw `stdenv.mkDerivation`:** matches Dune’s
  install layout and finds `*.lib` correctly ([ADR 0003](../adr/0003-nix-flakes-dune.md)).
* **`inputsFrom = [ lox ]`:** the shell cannot drift from the package’s dependency
  closure.
* **Separate conformance check:** vendor tree stays out of the compile NAR while
  remaining pinned in-repo for offline checks.

## Recommended learning sequence

1. [What Nix is](https://nix.dev/tutorials/first-steps/) at a conceptual level
   (store paths, derivations)—stay shallow.
2. [Flakes](https://nix.dev/manual/nix/stable/command-ref/new-cli/nix3-flake.html):
   inputs, outputs, lock files.
3. Read this repo’s `flake.nix` top to bottom with [environment.md](../environment.md).
4. Run `nix develop`, `nix build`, `nix flake check` and relate each to an output.
5. [nixpkgs OCaml / buildDunePackage](https://wiki.nixos.org/wiki/OCaml)—why
   Angstrom must come from `ocamlPackages`.
6. Optional: compare to opam-only workflows (not used here) so the flake’s job is
   clear by contrast.

### Check yourself

* What guarantees that `angstrom` in the shell matches `angstrom` linked into
  `./result/bin/lox`?
* Why can `nix build` succeed while a dirty working tree’s `dune build` sees
  newer files?
* Which flake output fails if the official suite regresses?
