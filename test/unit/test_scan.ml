let tokens source =
  let toks, errs = Scan.scan source in
  (toks, errs)

let test_trailing_dot () =
  let toks, errs = tokens "123." in
  Alcotest.(check int) "no scan errors" 0 (List.length errs);
  match toks with
  | [
   { typ = Number; _ };
   { typ = Dot; _ };
   { typ = Eof; _ };
  ] ->
      ()
  | _ ->
      Alcotest.fail "expected NUMBER DOT EOF for \"123.\""

let test_property_on_number () =
  let toks, _ = tokens "123.foo" in
  match toks with
  | [
   { typ = Number; _ };
   { typ = Dot; _ };
   { typ = Identifier; lexeme = "foo"; _ };
   { typ = Eof; _ };
  ] ->
      ()
  | _ -> Alcotest.fail "expected NUMBER DOT IDENTIFIER EOF"

let () =
  Alcotest.run "scan"
    [
      ( "numbers",
        [
          Alcotest.test_case "trailing dot" `Quick test_trailing_dot;
          Alcotest.test_case "dot identifier" `Quick test_property_on_number;
        ] );
    ]
