(lang dune 3.15)

(name lox)

(version 0.1.0)

(generate_opam_files true)

(license MIT)

(authors "shinokun")

(maintainers "shinokun")

(package
 (name lox)
 (synopsis "Tree-walk Lox interpreter in OCaml")
 (description
  "An educational OCaml implementation of the Lox language from Crafting Interpreters.")
 (depends
  (ocaml
   (>= 4.14))
  dune
  angstrom
  (alcotest :with-test)))
