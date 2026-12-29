# Learning Guide: Angstrom

Angstrom is the only combinatorial parsing library in this repository. The
interpreter uses it for **lexical analysis** (`src/scan.ml`), not for the full
Lox grammar ([ADR 0006](../adr/0006-angstrom-lexer-recursive-descent-parser.md)).

## Problem domain

Turning a linear character (or byte) stream into structured values—tokens,
protocol messages, or ASTs—without writing an ad-hoc state machine for every
format. Parser combinators make small parsers first-class values that compose.

Authoritative overview: the package documentation at
[ocaml.org — Angstrom](https://ocaml.org/p/angstrom/latest/doc/angstrom/Angstrom/index.html)
and the project README at
[github.com/inhabitedtype/angstrom](https://github.com/inhabitedtype/angstrom).

## Computational model and design philosophy

* A value of type **`'a t`** is a parser that, given input, either produces a
  value of type `'a` or fails.
* Composition is **monadic** (`>>=`, `return`) and **applicative** (`<*>`,
  `<$>`, `liftN`): you build large parsers from small ones in ordinary OCaml
  code, not in a separate grammar language.
* Parsers are **backtracking by default**. `p <|> q` runs `p`; on failure the
  input position is restored and `q` runs
  ([docs](https://ocaml.org/p/angstrom/latest/doc/angstrom/Angstrom/index.html#alternatives)).
* **Unbounded lookahead** is available via `peek_char` / `peek_string`, which
  inspect input without consuming it.
* Optional **`commit`** disables backtracking past the current point—important
  for streaming/incremental parsers, less central to this project’s whole-file
  lexing.

Angstrom is oriented toward efficient incremental parsing of byte streams
(`bigstring`, buffered/unbuffered runners). This interpreter mostly uses the
simple `parse_string` entry point on complete source text.

## Central abstractions

| Abstraction | Signature (simplified) | Meaning |
|-------------|------------------------|---------|
| Parser | `'a t` | Computation consuming input → `'a` or failure |
| Success | `return : 'a -> 'a t` | Ignore input; yield a value |
| Failure | `fail : string -> _ t` | Always fail |
| Bind | `(>>=) : 'a t -> ('a -> 'b t) -> 'b t` | Sequence; next parser depends on prior result |
| Map | `(>>\|) : 'a t -> ('a -> 'b) -> 'b t` | Transform a successful result |
| Then (keep right) | `( *> ) : _ t -> 'a t -> 'a t` | Run both; keep second result |
| Then (keep left) | `( <* ) : 'a t -> _ t -> 'a t` | Run both; keep first result |
| Choice | `(<\|>) : 'a t -> 'a t -> 'a t` | Prefer left; backtrack into right on failure |
| Optional | `option : 'a -> 'a t -> 'a t` | On failure of `p`, succeed with default (and restore input) |
| Run | `parse_string ~consume -> 'a t -> string -> ('a, string) result` | Execute against a complete string |

Primitive consumers used heavily in lexing: `char`, `satisfy`, `string`,
`take_while` / `take_while1`, `skip_while`, `any_char`, `end_of_input`.

## How operations compose

Typical patterns:

1. **Lexeme = match then map**  
   `char '(' >>| fun _ -> Left_paren`
2. **Sequence with discarded separators**  
   `string "//" *> skip_while (fun c -> c <> '\n')`
3. **Dependent parse**  
   `take_while1 is_digit >>= fun digits -> ...`
4. **Ordered alternatives**  
   `number <|> string_lit <|> identifier <|> punct`
5. **Repetition**  
   `many one_token <* trivia <* end_of_input`

`choice` is an n-ary form of `<|>`. `lift2` / `lift3` combine independent
subparsers more efficiently than nested `>>=` when results do not decide later
structure ([liftn note in the docs](https://ocaml.org/p/angstrom/latest/doc/angstrom/Angstrom/index.html#monadicapplicative-interface)).

## Semantic properties, limitations, pitfalls

1. **Failed alternatives restore input**—unless `commit` has been used. This is
   why `option None (char '.' *> take_while1 is_digit)` is safe: if no digit
   follows, the `'.'` is not permanently consumed. See
   [issue 001](../issues/001-number-dot-backtracking.md) and
   `examples/learning/angstrom/backtracking.ml`.
2. **`take_while` never fails**; `take_while1` fails on zero matches. Mixing them
   up changes whether an alternative can fall through.
3. **No built-in line tracking.** Position is a byte offset unless you maintain
   line state yourself (this project uses a `ref` updated on `'\n'`).
4. **Error messages from `parse_string` are coarse.** Rich diagnostics
   (`Error at 'lexeme'`) are constructed by the surrounding application, not by
   Angstrom.
5. **Character/byte oriented.** There is no first-class token-stream input type;
   feeding tokens through Angstrom requires an encoding layer (rejected in
   ADR 0006’s alternatives).
6. **`consume:`Prefix` vs `All`.** `All` requires the parser to reach end of
   input (after optional trailing work). Lexing here uses `All` with an explicit
   trailing `trivia <* end_of_input`.

## Mapping onto this interpreter

| Interpreter need | Angstrom tool |
|------------------|---------------|
| Recognize numbers, strings, identifiers, punctuators | `take_while1`, `char`, `string`, `satisfy`, `choice` |
| Skip spaces and `//` comments between tokens | `skip_many` of small trivia parsers |
| Prefer `!=` over `!` then `=` | Longer two-char parsers listed before one-char in `choice` |
| Allow `123.` to leave a DOT token | Fractional part only via backtracking `option` (issue 001) |
| Multiline strings with line counts | `peek_char` loop; mutate line `ref` on `'\n'` |
| Produce `Token.t list` for recursive descent | `many` token parsers → `Parse` |

The **grammar** of statements and expressions is *not* expressed in Angstrom; it
is hand-written recursive descent over tokens so panic-mode recovery and
jlox-shaped messages stay straightforward.

## Why these APIs appear in `Scan`

* **`open Angstrom`** keeps combinators readable at call sites.
* **`>>|` / `*>`** for “match punctuation, build token” without nested binds.
* **`lift2`** for identifier head+tail.
* **`option` + failing `take_while1`** instead of consuming `'.'` then peeking,
  so failure restores the dot.
* **`parse_string ~consume:All`** because each Lox file/REPL line is a complete
  buffer for the lexer.
* Side-effecting `ref`s for line numbers and soft errors: Angstrom’s result type
  is success/failure of the parse; scan *diagnostics* are accumulated alongside
  a still-successful token list (matching jlox’s “report and continue” scanner).

## Recommended learning sequence

1. Read the module intro on
   [ocaml.org](https://ocaml.org/p/angstrom/latest/doc/angstrom/Angstrom/index.html).
2. Run `examples/learning/angstrom/backtracking.exe` and read its source—focus on
   `<|>` and `option`.
3. Run `examples/learning/angstrom/numbers.exe`—fractional dots vs trailing dots.
4. Skim monadic vs applicative section; rewrite one demo with `lift2` vs `>>=`.
5. Optional: [OCamlverse note on monadic parsers](http://ocamlverse.net/content/monadic-parsers-angstrom.html)
   for intuition (not normative API docs).
6. Read `src/scan.ml` with [ADR 0006](../adr/0006-angstrom-lexer-recursive-descent-parser.md).
7. Revisit [issue 001](../issues/001-number-dot-backtracking.md) as a checklist that
   you understand backtracking.

### Check yourself

* What does `'a t` mean operationally?
* When does `p <|> q` retry `q`, and what happens to the input?
* Why is `char '.' *> return None` (without failing) dangerous after a digit run?
* Which Angstrom features does this project *not* rely on (streaming,
  `Unbuffered`, `commit`), and why is that acceptable for a tree-walk teaching
  interpreter?
