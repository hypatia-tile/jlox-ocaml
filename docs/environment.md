# Development Environment

## Purpose

The Nix flake pins the OCaml compiler, Dune, Angstrom, Alcotest, and editor
support tools so that `nix develop`, `nix build`, and `nix flake check` do not
depend on globally installed toolchains.

## Quick start

```bash
# Enter the development shell (provides ocaml, dune, utop, ocaml-lsp, …)
nix develop

# Build the interpreter package
nix build
./result/bin/lox path/to/script.lox

# Run automated checks (build + tests)
nix flake check
```

Inside the shell, iterative development uses Dune directly:

```bash
dune build
dune exec -- lox examples/hello.lox
dune runtest
```

## How the pieces interact

1. **Nix flakes** lock inputs in `flake.lock` and define outputs per system.
   See the [Nix flakes tutorial](https://nix.dev/tutorials/first-steps/nix-language)
   and [flake command reference](https://nix.dev/manual/nix/stable/command-ref/new-cli/nix3-flake.html).
2. **nixpkgs `ocamlPackages`** supplies a single consistent package set: the
   `ocaml` compiler and libraries such as `angstrom` are built against each
   other. Mixing libraries from another compiler version is a common source of
   link errors; the flake avoids that by taking all OCaml deps from one set.
3. **Dune** is the OCaml build system ([Dune docs](https://dune.readthedocs.io/)).
   The project’s `dune-project` and `dune` files describe libraries and the
   `lox` executable. Nix invokes Dune through
   [`buildDunePackage`](https://nixos.org/manual/nixpkgs/stable/#ocaml).
4. **Development shell** uses `inputsFrom` on the package so the shell’s
   dependency closure matches the package build, then adds DX tools
   (`ocaml-lsp`, `utop`, `ocamlformat`) that are not required at runtime.

```
flake.lock ──pins──▶ nixpkgs ──▶ ocamlPackages ──▶ buildDunePackage (lox)
                                         │
                                         └──▶ mkShell (nix develop)
```

## Why the environment comes first

Without a pinned toolchain, parser and interpreter work cannot be verified the
same way twice. Establishing the flake as milestone M0 means every subsequent
milestone can add tests that run under `nix flake check` rather than on an
untracked ambient opam switch.

## Platform status

| System | Intent | Verified in this project |
|--------|--------|---------------------------|
| `x86_64-linux` | Support | Yes (development host) |
| `aarch64-linux` | Support via nixpkgs | Not yet verified here |
| `x86_64-darwin` | Support via nixpkgs | Not yet verified here |
| `aarch64-darwin` | Support via nixpkgs | Not yet verified here |

“Support via nixpkgs” means the flake lists the system and uses portable
expressions; it does not claim that a build was executed on that hardware.

## Consequential decisions

See [ADR 0003](adr/0003-nix-flakes-dune.md).

For a conceptual learning path through Nix, Dune, and Angstrom (with standalone
demos), see [deps/README.md](deps/README.md).
