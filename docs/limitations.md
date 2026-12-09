# Known Limitations

Living document. Update when behavior is deferred, divergent, or unverified.

## Platform verification

* Verified: `x86_64-linux`
* Intended but not verified here: `aarch64-linux`, `x86_64-darwin`, `aarch64-darwin`

## Language / suite

* Interpreter implementation is incomplete until milestones M1–M8 land.
* NaN equality follows the jlox suite skip (`test/number/nan_equality.lox`).
* Scanning-only and expression-chapter tests are skipped as in jlox.

## Environment

* Nix must be installed with flakes enabled to use the supported workflow.
