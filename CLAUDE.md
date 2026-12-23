# Brunello

Shared pet diary for two parents. iOS app in `Brunello/`, database in `supabase/`, backend checks in `tests/`.

## Quality Gate

AI and coding agents must not:

- Modify, weaken, delete, or skip existing tests to make a build pass.
- Alter domain constants or business thresholds without an explicit user requirement.
- Disable, bypass, or loosen CI checks, linters, or PR gates.

If a test fails, fix the product code or ask the user. Do not change the test, the threshold, or the gate to get a green build.

Domain thresholds live in the app and the database together. Keep both sides in step, and cover the values on each side of a limit with the boundary-value checks in `tests/`.
