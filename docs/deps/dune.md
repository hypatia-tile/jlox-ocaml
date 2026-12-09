# Learning Guide: Dune

Dune is the OCaml build system used for every compile, test, and executable in
this repository. Nix invokes Dune inside `buildDunePackage`; day-to-day hacking
uses the same Dune project from `nix develop`.

## Problem domain

Building OCaml libraries and programs involves compiling modules in dependency
order, linking executables, running tests, and installing artifacts. Doing this
by hand (or with ad-hoc Makefiles) repeats low-level rules for every project.
Dune takes **high-level declarations** (library, executable, tests) and generates
the concrete build graph.

Authoritative docs:

* [Overview](https://dune.readthedocs.io/en/stable/overview.html)
* [Mental model](https://dune.readthedocs.io/en/stable/explanation/dune-mental-model.html)
* [Quickstart](https://dune.readthedocs.io/en/stable/quick-start.html)
* Stanza reference: [library](https://dune.readthedocs.io/en/stable/reference/dune/library.html),
  [executable](https://dune.readthedocs.io/en/stable/reference/dune/executable.html),
  [tests](https://dune.readthedocs.io/en/stable/reference/dune/tests.html)

## Design philosophy

* **Convention over configuration:** one library per directory is recommended;
  Dune discovers modules unless you constrain them with `modules`.
* **Workspace-relative:** builds run from the project root; outputs land under
  `_build/`.
* **Same rules for local and installed dependencies:** libraries named in
  `(libraries …)` resolve whether they come from nixpkgs/opam or another folder
  in the workspace.
* **Aliases** such as `@runtest` and `@install` name goals that are not single
  files ([aliases](https://dune.readthedocs.io/en/stable/reference/aliases.html)).

## Central abstractions

| Concept | Where it appears | Role |
|---------|------------------|------|
| Project | `dune-project` | Name, language version, package metadata |
| Stanza | `dune` files | Declares libraries, executables, tests, … |
| Library | `(library (name …) (libraries …))` | Reusable module set; may have `public_name` |
| Executable | `(executable (name …) (public_name …))` | Binary linked from modules + libraries |
| Module list | `(modules …)` | Explicit ownership when multiple stanzas share a directory |
| Alias | `dune build @runtest` | Named goal (tests, docs, …) |
| Package | `(package …)` in `dune-project` / `.opam` | Installable unit for opam/Nix |

Important commands:

```bash
dune build                 # default targets
dune exec -- lox file.lox  # build and run
dune runtest               # @runtest
dune clean
```

## How pieces compose

```
dune-project  ──defines──▶  package "lox"
      │
      ▼
src/dune      ──library lox_lib──▶  modules (scan, parse, …)
      │              │
      │              └──executable main (public_name lox)
      │              └──executable conformance (public_name lox-conformance)
      ▼
test/unit/dune ──(tests)──▶  link against lox_lib + alcotest
```

Composition is **declaration, not scripting**: adding a module file under `src/`
is enough for Dune to compile it *if* it is listed in `(modules …)` (this project
lists modules explicitly because several stanzas share `src/`).

## Properties and pitfalls

1. **One module, one stanza.** If `main.ml` is visible to both a library and an
   executable without `modules` fields, Dune errors. This project hit that during
   bootstrap and fixed it with explicit `(modules …)`.
2. **Wrapped libraries.** A library named `lox_lib` exposes `Lox_lib.Scan` unless
   you open it (`-open Lox_lib` on the executable) or use `(wrapped false)`.
3. **`public_name` vs internal `name`.** Install/Nix see `public_name` (`lox`,
   `lox.lib`); Dune `(libraries lox_lib)` uses the internal name.
4. **Tests need libraries on the stanza.** `(tests (libraries lox_lib alcotest))`
   — forgetting `alcotest` fails linkage even if the shell has the package.
5. **Dune does not fetch packages.** Dependencies must already be on the
   findlib path (here: provided by the Nix shell / `buildDunePackage` inputs).

## Mapping onto this interpreter

| Build need | Dune encoding |
|------------|---------------|
| Share AST/eval across CLI and tests | `(library (name lox_lib) …)` |
| User-facing binary | `(executable … (public_name lox))` |
| Suite harness binary | `(executable … (public_name lox-conformance))` |
| Angstrom / Unix | `(libraries angstrom unix)` on the library |
| Unit tests | `test/unit` `(tests …)` picked up by `dune runtest` |
| Nix package | Same Dune project; `buildDunePackage` runs Dune in the sandbox |

## Why these patterns

* **Explicit `modules`:** multiple binaries beside the library in `src/`.
* **`-open Lox_lib` on `main`:** keep CLI code unprefixed without unwrapping the
  library for everyone.
* **`doCheck = true` in the flake:** Nix runs `dune runtest` during the package
  build so unit tests gate `nix build` / `checks.build`.
* **Learning demos** under `examples/learning/*/dune` are separate executables so
  they do not link `lox_lib`—they teach the dependency alone.

## Recommended learning sequence

1. [Dune overview — terminology](https://dune.readthedocs.io/en/stable/overview.html#terminology)
   (root, project, package, stanza, alias).
2. [Quickstart](https://dune.readthedocs.io/en/stable/quick-start.html)—build a
   tiny hello world mentally against this repo’s layout.
3. Read `dune-project` and `src/dune` side by side.
4. Run `dune build`, `dune exec -- lox examples/hello.lox`, `dune runtest`.
5. Read [mental model](https://dune.readthedocs.io/en/stable/explanation/dune-mental-model.html)
   if the `_build` tree still feels opaque.
6. Continue with [nix-flakes.md](nix-flakes.md) to see how Nix wraps these same
   stanzas.

### Check yourself

* What breaks if two stanzas in `src/dune` both claim `Driver`?
* How does `dune exec -- lox` differ from running `./_build/default/src/main.exe`?
* Where would you declare a new dependency like `fmt` so both Dune and Nix see it?
