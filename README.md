# jlox-ocaml

An educational **Lox** tree-walk interpreter in **OCaml**, using
[Angstrom](https://github.com/inhabitedtype/angstrom) for lexical analysis and
[Nix flakes](https://nix.dev/manual/nix/stable/command-ref/new-cli/nix3-flake.html)
for reproducible builds and checks.

Lox is the language from Bob Nystrom’s
[Crafting Interpreters](https://craftinginterpreters.com/). This project targets
the same language surface as jlox, implemented with idiomatic OCaml algebraic
data types and pattern matching (not the Visitor pattern).

## Quick start

```bash
nix develop          # OCaml, Dune, Angstrom, …
nix build            # ./result/bin/lox
nix flake check      # build + CLI smoke + official suite + learning demos
```

```bash
./result/bin/lox examples/hello.lox
./result/bin/lox                      # REPL
```

Inside the shell:

```bash
dune exec -- lox examples/hello.lox
dune runtest
dune exec -- lox-conformance vendor/craftinginterpreters-tests _build/default/src/main.exe
```

See [docs/environment.md](docs/environment.md) for how Nix, Dune, and
`ocamlPackages` interact.

## Verification

On **x86_64-linux**: `nix build` and `nix flake check` succeed; the official
jlox-oriented suite reports **239/239** passes via `lox-conformance`.

## Documentation map

| Document | Role |
|----------|------|
| [docs/investigation.md](docs/investigation.md) | Pre-design research |
| [docs/design-initial.md](docs/design-initial.md) | Initial scope and plan |
| [docs/architecture.md](docs/architecture.md) | Current architecture |
| [docs/adr/](docs/adr/) | Architecture decision records |
| [docs/issues/](docs/issues/) | Significant engineering issues |
| [docs/testing.md](docs/testing.md) | Verification strategy |
| [docs/reading-guide.md](docs/reading-guide.md) | How to study the project |
| [docs/deps/](docs/deps/) | Learning guides for Angstrom, Dune, Nix, Alcotest |
| [docs/final-report.md](docs/final-report.md) | Completion summary |
| [docs/limitations.md](docs/limitations.md) | Known gaps |

## Layout

```
src/           interpreter library, CLI, conformance harness
test/unit/     Alcotest cases
vendor/        official Crafting Interpreters .lox tests
docs/          design, ADRs, issues, guides
examples/      sample programs
flake.nix      reproducible environment
```
