---
paths:
  - "**/*.go"
---

# Go Style

> [!NOTE]
> Idioms only for now; formatting conventions can be added as further sections.
> Loaded when a matching file is read ( `paths:` ). The `code-review` rule ( § 4 ) and skill `code-review-pitfalls` ( § 7 ) point here; review checks added lines against it under tier C.

## 1. Idioms

Prefer the shorter form in code you write or change, only when it is behavior-equivalent ( check zero values, empty, `nil` ).

- control flow: early return instead of a nested `else`; a tagless `switch` instead of an `if` / `else if` ladder
- errors: wrap with `fmt.Errorf( "…: %w", err )` and test with `errors.Is` / `errors.As` instead of comparing error strings or `==` on a wrapped error
- stdlib: `slices.Contains` / `slices.Sort` and the builtin `min` / `max` ( Go 1.21+ ) instead of hand-written loops; `strings.Builder` instead of `+=` in a loop; `any` instead of `interface{}`
- tests: table-driven tests instead of copy-pasted cases
