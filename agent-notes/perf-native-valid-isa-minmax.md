# perf/native-valid-isa-minmax

## Goal
Give valid(), isa(), min() and max() the behaviour Mongoose's `$bf_layer` (#1584) wrappers add, so the wrappers can be switched off, as #25 did for respond_to().

## State
Built and tested on private test databases only. Not run on a copy of the Mongoose world. Not deployed.

## Decisions and why
- valid(waif) is 1 with or without an expected incarnation, and valid() of a value that is no object is 0: that is what `:bf_valid` answers every caller today. The old native errors for `valid(42)` were never seen in the MOO, so the test was changed.
- isa() takes a waif as the parent and uses its class (`:bf_isa`).
- min() and max() order strings, objects and errors as `<` and `>` do (`:bf_min`, `:bf_max`). Mixed types, lists and maps stay E_TYPE.

## Surprises
- With `protect_respond_to` off, one respond_to() call went from 0.92 to 0.35 microseconds live.

## Next step
After a restart onto a release with this: set `$server_options.protect_valid`, `protect_isa`, `protect_min` and `protect_max` to 0, call load_server_options(), and compare answers before and after.
