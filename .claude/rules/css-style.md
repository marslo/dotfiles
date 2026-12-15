# CSS Style

> Mirror of `~/.cursor/rules/css-style.mdc` (Cursor scope `globs: **/*.css`), plus the Claude-only `## Idioms` section at the end.
> Claude Code loads this globally, not glob-scoped — apply it when writing or editing CSS ( `*.css`, `<style>` blocks ).

## Single-line rule spacing

A rule written on **one line** gets:

1. one space inside **every** `{ }` — after `{`, before `}` — at all nesting levels
2. one space after every declaration `;`

```css
/* ✅ */
.menu-top>li>.menu-label{ padding:10px 10px 9px; font-size:10.5pt; font-weight:500; border-bottom:2px solid transparent; }

/* ❌ */
.menu-top>li>.menu-label{padding:10px 10px 9px;font-size:10.5pt;font-weight:500;border-bottom:2px solid transparent;}
```

### Nested blocks ( `@media`, `@supports`, `@keyframes` … )

Inner `{ }` are padded the same as the outer pair; sibling inner blocks are separated by one space.

```css
/* ✅ */
@media print{ .topbar,.legend{ display:none!important; } html,body{ height:auto; overflow:visible; } }
@keyframes menuDown{ from{ opacity:0; transform:translateY(-4px); } to{ opacity:1; transform:none; } }

/* ❌ inner braces glued */
@media print{ .topbar{display:none!important;} html,body{height:auto;} }
```

## Scope

| CASE | RULE |
|---|---|
| single-line rule | apply both spacings |
| multi-line rule ( one declaration per line ) | unchanged — normal indentation |
| `;` inside strings / `url( … )` ( e.g. data URIs ) | untouched |
| selector list commas, `:` in declarations | unchanged — keep `a,b` and `prop:value` tight |
| several rules on one line ( `.a{ … } .b{ … }` ) | each rule padded on its own |

> [!NOTE]
> When editing an existing file, format only the lines you touch unless asked to reformat the whole file.

## Idioms

Prefer the shorter form in code you write or change, only when it is behavior-equivalent ( check specificity, cascade order, what a shorthand resets ). The `code-review` rule ( § 4 ) and skill `code-review-pitfalls` ( § 7 ) point here; review checks added lines against it under tier C.

- custom properties instead of a repeated value
- `inset` / `gap` / `aspect-ratio` / `clamp()` instead of hand-computed equivalents
- `:is()` / `:where()` to collapse a selector list ( specificity differs: `:is()` takes the highest argument, `:where()` is zero )
- a shorthand instead of several longhands ( it resets every longhand it covers: check nothing set earlier is lost )
