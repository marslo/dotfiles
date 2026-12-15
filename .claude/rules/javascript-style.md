---
paths:
  - "**/*.js"
  - "**/*.jsx"
  - "**/*.mjs"
  - "**/*.cjs"
  - "**/*.ts"
  - "**/*.tsx"
---

# JavaScript / TypeScript Style

> [!NOTE]
> Idioms only for now; formatting conventions can be added as further sections.
> Loaded when a matching file is read ( `paths:` ). The `code-review` rule ( § 4 ) and skill `code-review-pitfalls` ( § 7 ) point here; review checks added lines against it under tier C.

## 1. Idioms

Prefer the shorter form in code you write or change, only when it is behavior-equivalent ( check `0`, `''`, empty, `null` / `undefined` ).

- null handling: `??` for "default only when `null` / `undefined`" ( `x || d` also replaces `0` / `''` / `false`: not equivalent ); `?.` instead of `a && a.b && a.b.c`
- collections: `some` / `every` / `find` / `includes` instead of a loop with a flag; `flatMap` instead of `map` + `flat`; `Object.entries` / `Object.fromEntries` / `Map` instead of a manual key loop; `for…of` instead of an index loop when the index is unused
- copies: `{ ...a, ...b }` / `[ ...a, ...b ]` instead of `Object.assign( {}, a, b )` / `concat` ( both shallow )
- syntax: destructuring with defaults; template literals instead of `+` concatenation; `async` / `await` instead of a nested `.then` chain ( keep `Promise.all` for independent work )
