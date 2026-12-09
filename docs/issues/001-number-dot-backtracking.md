# Issue 001: Number lexer consumed trailing dots without digits

* Status: Resolved
* Discovered: during official suite run (`number/trailing_dot.lox`,
  `number/decimal_point_at_eof.lox`, `field/get_on_num.lox`)

## Problem

Programs such as `123.` and `123.foo` failed to parse as jlox does. Expected:

* `123.` → number `123`, dot, then error “Expect property name after '.'.”
* `123.foo` → get property `foo` on number `123` → runtime error

Observed: `123.` parsed as a bare number (exit 0); `123.foo` failed with a
spurious “Expect ';' after expression” at `foo`.

## Investigation

The Angstrom number parser tentatively accepted `'.'` and then decided whether a
fractional part existed:

```ocaml
char '.' *> peek_char >>= function
| Some c when is_digit c -> ...
| _ -> return None
```

When the next character was not a digit, the parser returned `None` for the
fraction **without backtracking the already-consumed `'.'`**. The DOT token was
lost.

## Resolution

Require a digit after the decimal point inside a single failing alternative so
Angstrom restores the input when the fraction is absent:

```ocaml
option None (char '.' *> take_while1 is_digit >>| Option.some)
```

## Tests

* Official: `number/trailing_dot.lox`, `number/decimal_point_at_eof.lox`,
  `field/get_on_num.lox`, `field/set_on_num.lox`
* Documented as a regression hazard for any future lexer changes

## References

* jlox `Scanner.number()` only continues past `'.'` when `peek()` is a digit:
  https://github.com/munificent/craftinginterpreters/blob/4a840f70f69c6ddd17cfef4f6964f8e1bcd8c3d4/java/com/craftinginterpreters/lox/Scanner.java
