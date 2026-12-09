(** Standalone Alcotest demo — no Lox interpreter linkage.

    Run: dune exec -- examples/learning/alcotest/demo.exe *)

let reverse s =
  String.to_seq s |> List.of_seq |> List.rev |> List.to_seq |> String.of_seq

let test_reverse () =
  Alcotest.(check string) "reverse" "cba" (reverse "abc")

let test_fail_message_shape () =
  (* Shows expected-before-actual: swap these to see Alcotest's output. *)
  Alcotest.(check int) "length" 3 (String.length "lox")

let () =
  Alcotest.run "learning-alcotest"
    [
      ( "string",
        [
          Alcotest.test_case "reverse" `Quick test_reverse;
          Alcotest.test_case "length" `Quick test_fail_message_shape;
        ] );
    ]
