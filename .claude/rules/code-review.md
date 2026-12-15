# Code Review

> [!NOTE]
> English is the operative version, loaded globally via `@rules/code-review.md` in `CLAUDE.md`.
> `~/.claude/docs/code-review_zh.md` is the Chinese reading copy, kept outside `~/.claude/rules/` ( every `.md` there is auto-loaded ) and not imported; keep the two in sync.

Applies to every review request ( `/code-review`, "review this", subagent finders ).
Goal: find defects that change behavior. Conventions are write-time rules; a review checks them last, on added / changed lines only, and they are never the focus.
This rule explicitly REQUIRES reviewing reliability, robustness, tests and design. They are not "general code quality concerns" to skip.
The local rule files ( `~/.claude/rules/*.md`: language style, comment rule, git ) and the repo's `CONTRIBUTING.md` define tier C.
When the review runs through the built-in `/code-review` skill ( with or without an effort level ), read § 10 first: it says what wins on conflict.

## 1. Priority

| TIER | FOCUS | ASK |
|---|---|---|
| A | logic correctness & completeness | right result for every input / state? wrong operator or default, off-by-one, empty / None / duplicate, regression vs base, every entry point / enum value / call site covered |
| A | reliability & stability | holds under time and concurrency? stale state, race, out-of-order response, retry, re-run, partial failure, multi-tab ( see § 2 ) |
| A | robustness | boundary validation, error paths, swallowed exceptions, timeouts, dependency down ( DB / API ), partial result reported as success, resource leak |
| A | security | injection, authz, secrets in logs, path traversal, unsafe deserialization, weak randomness for ids / tokens / keys |
| B | tests | new behavior and each failure path pinned? asserts the contract or mirrors the implementation? boundary / negative cases? does a test turn red when a new guard is broken ( mutation probe, see § 3 ); do fakes ( fake DB / fake external service ) behave like the real ones, is any test passing only on a fake? |
| B | design / elegance | near-duplicate functions ( a copy-paste-edit of an existing one ) that should share a core, an oversized function that should be split ( bars in § 4 ), same rule computed in two places, one function doing two jobs, flag / mode explosion, name contradicts behavior, dead branch, over-abstraction, a longer hand-written form where an equivalent language idiom exists, hidden coupling ( client ↔ server, docs ↔ code ) |
| B | UI interaction & accessibility | focus kept or restored after a re-render ( focused node replaced, `innerHTML` rebuilt ); every control reachable and operable by keyboard ( `Tab` order, `Enter` / `Space` / `Esc` ); accessible name present, unique and accurate ( duplicate `aria-label`, name contradicts action ); layout shift on a state change; focus ring / outline clipped by `overflow`; hover / tooltip layer left behind or mispositioned after its target was removed or hidden; narrow viewport, dark theme |
| B | compatibility, diagnosability, performance, change scope | old client vs new server, old data; error text says what to do next; log / audit enough to debug; loop under lock, N+1, growth with data size; comment-only / format-only edits mixed into a logic change, one commit carrying unrelated changes |
| C | conventions | added / changed lines vs the local rule files ( language style, comment rule, git ) and `CONTRIBUTING.md`; quote the exact rule + line; one grouped item per rule; never blocks |

Report tier A first. Never lead with tier C. When tier A has findings, tier B / C get one line each at most.

## 2. State × time checklist

Mandatory when the change touches async code, shared / persisted state, UI state, or an external side effect.

| CLASS | CHECK |
|---|---|
| writer / reader pairing | for every state field ( flag, counter, id, revision ), list all writers and all readers / predicates; does every writer path set each field a reader depends on? |
| check → act gap | state checked, acted on later: can it change in between? re-checked at the write ( under the lock )? |
| batch protection scope | a batch snapshots N items: is each of the N protected ( claimed / marked ) for the whole run, or only the one in flight? |
| external side effect | non-idempotent call ( Jira create, POST ): can it fire twice via retry, second tab, reload, page restore, re-run? what is the claim / write-ahead / dedupe key? |
| async ordering | fire-and-forget request writing shared state: can an older response land after a newer one? sequence / epoch / await? |
| wait / timeout / result | every wait: timeout? resolves with what on success vs failure? can `undefined` / `null` read as success? can the UI stay "busy" forever? |
| dropped by a guard | a busy / editing guard drops an operation: who redoes it? is it needed right after ( focus, then sync )? does stale state stay forever? |
| lifecycle & multi-tab | `pagehide` / `pageshow( persisted )` / `visibilitychange` / `storage` / bfcache / second tab: is in-memory state stale after restore? reload from the source of truth? |
| partial failure & re-run | fail half way: what is committed, what is reported, what can be retried? run twice: same result? |
| fix regression | review each fix as a new change: new wait, new retry, new dependency, new state introduced by the fix? |
| contract both ends | request vs response, client set vs server set, code vs docs / `openapi.json` / tests: do both sides derive the same thing? |
| delegation & forwarding | does each layer pass all parameters down, or re-derive a value from a global / freshly loaded state that can differ from what the user confirmed? is the snapshot sent to the server the one the user confirmed? does a wrapper / proxy / adapter route every method to the wrapped object ( not back through a global registry / session ) and forward everything callers use? |

### Code-level patterns ( scan every changed hunk )

- logic: off-by-one, inverted boolean, wrong operator / default, division by zero, empty / null / undefined, mutable default / shared reference
- async: unawaited promise, stale closure, missing `await` in a loop, swallowed rejection, shared mutable state
- data: signature / return-type change with unchanged callers, runtime type mismatch, unhandled error response, missing input validation, missing transaction rollback
- resources: N+1 inside a loop, unclosed file / network handle, dangling event listener / timer, unbounded loop / queue / cache
- security: injection ( SQL / XSS / command ), missing authz on an endpoint / query, secrets / PII in logs, weak randomness for ids / tokens
- language-specific: JS — `==` coercion, `parseInt` without radix, default `sort` is lexicographic, async inside `forEach`, `0` / `''` read as falsy; Python — late-binding closure in a loop, `is` used to compare values, naive vs aware datetime, `except Exception` swallowing errors; CSS — one invalid value drops the whole declaration, `calc()` needs spaces around operators, specificity and order, embedded data-URI SVG must be valid; Bash — unquoted variable, `set -e` ignored in conditions / pipelines ( full list and finder prompt template: skill `code-review-pitfalls` )

## 3. Method

1. read the intent first ( commit message, ticket, PR text ); write down the invariants the change must keep.
2. diff against base: list every guarantee the old code gave that the new code drops; run the same script on base and on the new version and compare the output.
3. trace each changed state end to end ( client → API → storage → audit / response ).
4. walk the matrix: empty / one / many, missing / null, duplicate, stale between steps, concurrent writer, fail half way, re-run.
5. read callers and callees of every changed function; grep other call sites whose semantics changed; unchanged lines of a touched function are in scope.
6. reproduce before reporting ( minimal script / fake / harness ); mandatory for § 2 findings; label `reproduced` or `code-reading only`.
7. try to break your own finding; no concrete trigger → drop it or ask it as a question.
8. review again after every fix round ( the fix diff is a new change ); use a fresh context, not the session that wrote the code, when possible.
9. mutation probe: for every new guard / validation / re-check under the lock, break it temporarily in a copy ( delete or invert it ) and run the tests; no test turns red = the guard is not pinned.
10. force in-flight state changes: with a fake dependency, inject a delay or a hook between two steps to change the data; verify "check → act" and partial failure.
11. diff base vs new with comments and whitespace stripped ( token level ) to find comment-only / format-only edits mixed into logic changes.
12. multi-round review: put items fixed or decided-to-keep in the previous round into the brief; do not re-report them without new evidence.
13. line-by-line question: for every line ask "what input / state / timing / platform makes this line wrong?".
14. removed-behavior audit: for every line the diff deletes or replaces, name the invariant it enforced, then find where the new code re-establishes it; not found = candidate. Also check: does a deleted test still cover the same behavior, does another page depend on a deleted CSS rule, does a deleted doc statement still describe live behavior, a deleted event branch ( keyboard / `Enter` / `stopPropagation` / `preventDefault` ).
15. old-test probe: run the base tests against the new code; judge for each failure whether it is intended.
16. symbol fan-out: for every function / constant / CSS custom property / selector / DOM id / `data-*` / API field the change modifies or adds, search the whole repo ( all file types ) for its consumers and confirm none is broken: new precondition, changed return / JSON shape, new status code, ordering dependency, still referenced under the old name ( or CSS for markup that no longer exists ), set in one place and read in another.

### Fix rounds ( when asked to apply fixes )

- change only the reported lines; no drive-by reformatting, renaming or tidying of untouched code
- after editing, diff against the pre-fix state ( token level when comments were touched ) and confirm no untouched line moved; revert any that did
- every new or changed test: break the fix in a copy and confirm the test turns red ( mutation probe, item 9 )
- re-run linter + full tests; a UI fix also gets a smoke run in the real page ( § 5 )
- a finding whose fix changes intended behavior, needs edits well outside the diff, or is judged a false positive: skip it and state why; do not argue
- re-report every finding with its outcome ( `fixed` / `no_change_needed` / `skipped` ); the fix diff is a new change ( item 8 ); skipped / kept items go into the next brief ( item 12 )
- never commit as part of a fix round ( `CLAUDE.md` § 0 )

## 4. Finding bar

Every finding: title, `file:line` + quoted code ( 2–3 locations when the state is shared across functions ), trigger ( input / state / timing → wrong result ), mechanism, consequence, fix, severity, confidence, `reproduced` / `code-reading only`.

| SEVERITY | MEANING |
|---|---|
| blocker | wrong result / data loss / duplicate external side effect / crash on a normal path |
| major | wrong result on an edge path, race, unsafe failure handling, risky logic without a test |
| minor | maintainability / elegance issue with a concrete cost ( bug risk, duplicated logic that can drift ) |
| nit | cosmetic; batch into one line |

- precision first: max 8 per round, most certain first; 3 sure findings beat 8 maybe findings ( rule-driven review; under a `/code-review` effort level the level sets the bias and the cap, § 10 ).
- same mistake in several places: one finding, the other locations listed in it.
- empty is a valid result: no finding with a concrete trigger → say `No tier A / B findings.` + the "checked and fine" list; never pad to reach the cap.
- fix = the minimal change ( snippet ), not a rewrite; impact = crash / wrong data / duplicate external side effect / security bypass.
- elegance finding = show the simpler shape ( ≤ 5 lines ) + name the cost of leaving it; "I would write it differently" is not a finding.
- elegance, duplication: a function the change adds that copies an existing one with small edits ( same flow, differing in literals / field names / one inner call ) → propose a shared core parameterized by data or a callback; keep thin wrappers when the entry points carry meaning. Do not merge into one function that grows boolean flags / mode parameters, and do not merge incidental similarity ( wait for the third copy, or for the same reason to change ).
- elegance, oversized function: several responsibilities, mixed abstraction levels, deep nesting, a name that needs "and" → propose a cut along responsibility ( e.g. parse → validate → act → report ) into named steps. Do not split into one-line helpers called once, or into pieces coupled through shared mutable state / long parameter lists.
- elegance, both: only code this change adds or changes; show the merged / split shape ( signatures + call sites, ≤ 5 lines ) and the concrete cost of leaving it ( a divergence between the copies already present, a fix that must be made twice ); `minor` with such a cost, `nit` without.
- elegance, idiom: a language idiom / syntactic sugar that replaces a longer hand-written form in code this change adds → show the idiom; it must be behavior-equivalent: say so and check the edge values ( `0`, `''`, empty, `None` / `null` ), otherwise it is a behavior change, not an idiom. `nit`, unless the longer form carries a bug risk. The per-language lists are the language rule files ( python-style, groovy-style, bash-style, css-style, and the Idioms section of javascript-style, go-style, java-style, sql-style; skill `code-review-pitfalls` § 7 maps language → file ): they are the source of truth, check added lines against them under tier C, do not repeat their lists here.
- do not report: linter-catchable issues ( run the linter instead ), style on unchanged lines, preferences with no cost.
- pre-existing issues: list separately, label `pre_existing`.

## 5. Not verifiable by reading

Reproduce first; label an item `not verified` only when no way to reproduce it exists. Never guess.
Code without tests: reproduce with a harness before calling it a bug.

| AREA | HOW TO REPRODUCE | STILL NOT VERIFIED |
|---|---|---|
| UI rendering / interaction / focus / hover / themes | drive the real page in a browser ( built-in browser pane or Chrome ): real key presses, hover, resize, light / dark; jsdom only for pure logic | touch, screen reader, other browsers / OS |
| server logic, state × time | harness = the real handler / function + a fake DB + a fake external service ( node / jsdom for the front end ); the fakes must be able to inject delays and hooks to change state between two steps | real Jira / MongoDB behavior ( rate limit, timeout, real concurrency ) |
| multi-tab / multi-process | two tabs / two clients against one fake server ( ordering only ) | real cross-process timing |

## 6. Conventions ( tier C )

- scope: only lines this change ADDED / CHANGED; an untouched old line in the same style is not a finding
- source: only the rule files that match the changed file types ( `.py` → python-style, `.js` / `.ts` → javascript-style, `.go` → go-style, `.java` / `.kt` → java-style, `.sql` → sql-style, `.css` → css-style, `.md` → markdown-style, any comment → comment rule, commit message → git rule / `CONTRIBUTING.md` )
- bar: quote the exact rule + the exact line; a hit that only repeats the file's established local style is `nit` at most
- tools first: run the linter / formatter ( `ruff`, `node --check`, `git diff --check` ) instead of judging by eye; report only what they do not cover
- added lines only: parse the diff into { file: { new line number: text } } and keep only the linter results that land on added / changed lines ( or run the linter on base and on the new version and diff the results ); conventions no linter covers ( bracket spacing, comment style, CSS single-line spacing ) are checked the same way with a script over the added lines
- report: grouped by rule, one line per rule with the `file:line` list; placed last; does not count toward the 8-finding cap; never blocks
- never let tier C displace a tier A / B finding
- a tier C finder that notices a real correctness defect reports it too, clearly labelled; correctness outranks conventions

## 7. Output

1. verdict ( 1–2 lines )
2. findings, most severe first
3. questions to the author
4. checked and fine ( one line each = coverage )
5. not verified
6. conventions ( grouped by rule, last )
7. confidence 1–10; call out anything < 7

## 8. Parallel finders

Split by bug class, not by file. Recommended angles:

| ANGLE | WHAT | TIER |
|---|---|---|
| removed-behavior audit | diff base vs new: every guarantee the old code gave that the new code drops; mutation probe checks whether a test pins each guard | A + B |
| cross-file tracer | follow client → API → storage → audit; drive the API with the real handler + fake dependencies; compare request / response / persisted data / docs ( contract both ends ) | A |
| failure paths & in-flight concurrency | inject a delay / hook between two steps to change state: check → act gap, partial failure, re-run | A |
| state × time | front end / async / multi-tab / lifecycle: go through § 2 item by item; reproduce with a node / jsdom harness | A |
| code patterns & language pitfalls ( incl. security ) | scan every changed hunk against the "code-level patterns" of § 2; actually parse embedded resources ( data-URI SVG etc. ) | A |
| UI interaction & accessibility | drive the real page in the finder's own browser tab: focus after a re-render, keyboard, accessible names, layout shift, clipped outlines, hover layers ( § 1 tier B row ); static fallback: read every handler that rebuilds DOM | B |
| design / compatibility / change scope | static reading: elegance ( near-duplicate and oversized functions, § 4 ), compatibility, diagnosability, unrelated edits | B |
| conventions | scripts over the added lines + linters; one dedicated finder, or the lead after the other tiers ( § 6 ); does not count toward the finding cap | C |

Every finder:

- gets this rule and the brief only; the style rule files go only to the one that owns tier C.
- experiments only in copies under `/tmp` ( a frozen HEAD copy + a base copy ); the real repo is read-only; own port each; stop only the processes it started.
- browser: the pane is shared; each finder opens its own tab and passes its `tabId` on every call ( every item of a batch too ), then closes the tab and resets viewport / color scheme; a finder that may not use the pane reports its UI items as `not verified`.
- time box about 25 minutes; depth beats breadth; drop a lead that yields no real defect, do not pad.
- reports in the § 4 format, with a "checked and fine" list and an overall confidence.

The brief must contain: scope ( diff, base, HEAD ), intent of the change, how to run tests and lint, items fixed or decided-to-keep in the previous round ( do not re-report without new evidence ), report format.

Angles and prompts:

- choose angles from the content of the diff, not from a template; write "not touched" for an angle that does not apply instead of forcing it.
- a finder prompt = generic angle ( with its algorithm ) + the concrete hot spots of this diff ( symbols / invariants / contracts ) + how to reproduce + output format; keep at least one generic finder with no preset hot spots so the lead's assumptions do not steer every finder. Templates ( finder, verifier, sweep ), per-angle algorithms and recipes: skill `code-review-pitfalls`; read it before launching finders, verifiers or the sweep.
- a reproduced defect is worth far more than a hunch: say so in every finder prompt.

Consolidation ( the lead, in this order ):

1. de-duplicate candidates that point at the same line / mechanism; keep the one with the most concrete trigger.
2. verify, by claim type:
   - mechanical claims ( doc / comment / convention / rename / text ): the lead re-reads the quoted line itself.
   - behavior claims ( state, timing, UI, contract ): one independent verifier per candidate, fresh context, returns `CONFIRMED` ( names trigger + wrong result, quotes the line ) / `PLAUSIBLE` ( mechanism real, trigger uncertain: say what would confirm it ) / `REFUTED` ( quotes the line that proves it wrong ).
3. attribute each survivor: reproduce on the base copy; also on base = `pre_existing`; only on the new version, or an old bug the change re-exposes = new; an unchanged line the change merely fails to fix = `pre_existing`.
4. sweep: one fresh finder gets the verified list and looks ONLY for gaps: moved / extracted code that dropped a guard, second-tier footguns ( default evaluated once, non-deterministic `hash()`, lock scope shrunk ), test setup / teardown asymmetry, flipped defaults. Empty is fine; verify its candidates like the others.
5. unverified or `REFUTED` candidates do not enter the final report; `PLAUSIBLE` enters only at a recall level ( high / xhigh / max, § 10 ), labelled.

## 9. Bugs-only mode

Trigger: the user says "bugs only" / "只查 bug" / "pre-push check". Opt-in; the default review stays § 1–8.

- scope: tier A only; § 2 and the code-level patterns are mandatory; skip tier B / C entirely
- strict: report only issues with a traceable failure scenario; no style, naming, readability or speculative refactor
- empty result: `No tier A findings.` + the "checked and fine" list
- output: severity ( blocker / major / minor, § 4 ), `file:line`, failure scenario ( exact input / state / timing ), impact, fix ( minimal snippet ), `reproduced` / `code-reading only`
- still read callers and callees and the unchanged lines of a touched function; do not review the diff alone

## 10. With the built-in `/code-review` skill

This rule is always loaded; the skill's recipe ( effort level, phases, output tool ) is invoked per review. On conflict:

| TOPIC | WINS | NOTE |
|---|---|---|
| angles, checklists, method ( § 1–3, § 8 ) | this rule | the skill's angles are a subset; add the ones it lacks ( UI, state × time, tests ) |
| bias and finding cap | the effort level, when one is given | no level / hand-run finders → § 4 ( precision first, max 8 ); with a level → the table below ( the skill text is authoritative ); a recall level keeps a non-`REFUTED` verdict ( `PLAUSIBLE` ) and labels it |
| phases, verify votes, sweep | the skill | § 8 consolidation ( attribution, tiering ) still applies inside them |
| output channel | the skill | when it says to call `ReportFindings`, do not also print findings as text; § 7 items 3–7 go in the closing message |
| severity words | the skill | mapping below |

Effort levels ( read from the Claude Code 2.1.335 skill text; re-check after an upgrade ):

| LEVEL | FLOW | BIAS | CAP |
|---|---|---|---|
| low | 1 diff pass, no sub-agents, no verify | bugs visible in the hunk only | 8, at least min( files, 4 ) |
| medium | 8 angles × ≤ 6 candidates → 1-vote verify | precision | 8 |
| high | 8 angles × ≤ 6 candidates → 1-vote verify | recall | 10 |
| xhigh / max | 10 angles × ≤ 8 candidates → 1-vote verify → sweep | recall | 15 |

- angle mix: medium / high = 3 correctness + 3 cleanup + 1 altitude + 1 conventions; xhigh / max = 5 correctness + 3 cleanup + 1 altitude + 1 conventions. the bugs-only variant drops the cleanup angles ( left to `/simplify` ): `max` = 5 correctness + 1 conventions.
- no sub-agent tool: the angles run inline, dedup only, no verify.
- xhigh and max share one recipe; only the wording differs.

| THIS RULE | `ReportFindings` |
|---|---|
| blocker, major | `important` |
| minor, nit | `nit` |
| `pre_existing` ( § 4 ) | `pre_existing` |
| tier C | `nit`, category `conventions` |
| § 9 Critical / High / Medium | blocker / major / minor, then as above |

- evidence and verdict are separate: `reproduced` / `code-reading only` ( § 4 ) says how it was shown; `CONFIRMED` / `PLAUSIBLE` ( § 8 ) says what the verifier concluded; keep both in the finding.
- `--fix`, or fixes applied later: follow the fix rounds in § 3, then call `ReportFindings` again with an `outcome` per finding.
