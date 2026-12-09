# jlox-ocaml

An educational **Lox** tree-walk interpreter written in **OCaml**, using
[Angstrom](https://github.com/inhabitedtype/angstrom) for parsing and
[Nix flakes](https://nix.dev/manual/nix/stable/command-ref/new-cli/nix3-flake.html)
for a reproducible build and test environment.

Lox is the language from Bob Nystrom’s
[Crafting Interpreters](https://craftinginterpreters.com/). This project targets
the same language surface as the book’s jlox implementation, while using
idiomatic OCaml (algebraic data types and pattern matching rather than the
Visitor pattern).

## Quick start

```bash
nix develop          # OCaml, Dune, Angstrom, …
nix build            # ./result/bin/lox
nix flake check      # build + automated checks
```

```bash
./result/bin/lox examples/hello.lox   # once examples exist
./result/bin/lox                      # REPL
```

See [docs/environment.md](docs/environment.md) for how Nix, Dune, and the OCaml
package set interact.

## Documentation map

| Document | Role |
|----------|------|
| [docs/investigation.md](docs/investigation.md) | Pre-design research |
| [docs/design-initial.md](docs/design-initial.md) | Initial scope, architecture, plan |
| [docs/architecture-initial.md](docs/architecture-initial.md) | Proposed architecture |
| [docs/architecture.md](docs/architecture.md) | Final / living architecture (filled in as code lands) |
| [docs/development-plan.md](docs/development-plan.md) | Milestone plan |
| [docs/design-revisions.md](docs/design-revisions.md) | Plan vs reality |
| [docs/adr/](docs/adr/) | Architecture decision records |
| [docs/issues/](docs/issues/) | Significant engineering issues |
| [docs/testing.md](docs/testing.md) | Verification strategy |
| [docs/limitations.md](docs/limitations.md) | Known gaps |
| [docs/reading-guide.md](docs/reading-guide.md) | How to study the project |
| [docs/final-report.md](docs/final-report.md) | Completion summary |

## Status

Bootstrap: reproducible Nix/Dune skeleton and design documentation. Language
implementation milestones are tracked in the development plan.
