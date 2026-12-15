---
paths:
  - "**/*.sql"
---

# SQL Style

> [!NOTE]
> Idioms only for now; formatting conventions can be added as further sections.
> Loaded when a matching file is read ( `paths:` ). The `code-review` rule ( § 4 ) and skill `code-review-pitfalls` ( § 7 ) point here; review checks added lines against it under tier C.

## 1. Idioms

Prefer the shorter form in code you write or change, only when it is behavior-equivalent ( check `NULL`, empty groups, duplicates ).

- `COALESCE` instead of `CASE WHEN x IS NULL THEN … ELSE x END`; `EXISTS` instead of `COUNT( * ) > 0`
- window functions ( `ROW_NUMBER`, `SUM() OVER` ) instead of a self-join or correlated subquery for "latest per group" / running totals; conditional aggregation ( `SUM( CASE WHEN … )` ) instead of several queries
- a CTE ( `WITH` ) instead of the same subquery pasted twice; an upsert ( `ON CONFLICT` / `MERGE` ) instead of select-then-insert ( also removes a race )
