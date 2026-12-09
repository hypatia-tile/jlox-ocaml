let test_stringify_int () =
  Alcotest.(check string) "int" "123" (Value.stringify (Number 123.))

let test_stringify_nil () =
  Alcotest.(check string) "nil" "nil" (Value.stringify Nil)

let test_truthy () =
  Alcotest.(check bool) "nil falsey" false (Value.is_truthy Nil);
  Alcotest.(check bool) "false falsey" false (Value.is_truthy (Bool false));
  Alcotest.(check bool) "0 truthy" true (Value.is_truthy (Number 0.))

let () =
  Alcotest.run "value"
    [
      ( "stringify",
        [
          Alcotest.test_case "integer" `Quick test_stringify_int;
          Alcotest.test_case "nil" `Quick test_stringify_nil;
        ] );
      ("truthiness", [ Alcotest.test_case "rules" `Quick test_truthy ]);
    ]
