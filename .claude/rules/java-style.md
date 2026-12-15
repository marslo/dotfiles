---
paths:
  - "**/*.java"
  - "**/*.kt"
  - "**/*.kts"
---

# Java / Kotlin Style

> [!NOTE]
> Idioms only for now; formatting conventions can be added as further sections.
> Loaded when a matching file is read ( `paths:` ). The `code-review` rule ( § 4 ) and skill `code-review-pitfalls` ( § 7 ) point here; review checks added lines against it under tier C.

## 1. Idioms

Prefer the shorter form in code you write or change, only when it is behavior-equivalent ( check empty, `null` ).

- Java: enhanced `for`; streams for a simple map / filter / collect ( not for side-effect loops ); `List.of` / `Map.of`; `String.join`; `Objects.equals` / `requireNonNull`; `StringBuilder` instead of `+=` in a loop; records / `switch` expressions / text blocks when the project's Java level allows
- Kotlin: `?.` / `?:` / `let` instead of null-check ladders; `when` instead of an `if` / `else if` ladder; `data class`; `use {}`; collection operators ( `map`, `filter`, `firstOrNull` ); string templates; default / named arguments instead of overloads
- both: try-with-resources ( Java ) / `use {}` ( Kotlin ) instead of a manual `finally` close
