# Git

Rules for any git operation in any repository.

## 1. Never switch the branch

Stay on the branch the session started on. Do **not** run any command that moves `HEAD` to another branch or commit:

| ❌ FORBIDDEN WITHOUT ASKING | NOTE |
|---|---|
| `git checkout <branch>` / `git checkout -b <new>` | `git checkout -- <path>` is a file restore, not a switch — still ask before discarding edits |
| `git switch <branch>` / `git switch -c <new>` | |
| `git checkout <sha>` / `git switch --detach` | detached `HEAD` |
| `gh pr checkout <n>` | |
| `git worktree add` then working in it | changes where edits land |
| `git stash` + checkout, `git rebase` / `git reset` onto another branch | same effect |

- If a switch seems necessary: ask first via `AskUserQuestion`, naming the current branch, the target branch, and why; wait for an explicit yes.
- Approval covers that one switch only.
- Reading another branch is fine without switching: `git --no-pager log <branch>`, `git --no-pager show <branch>:<path>`, `git --no-pager diff <a>..<b>`.

## 2. Check the branch before writing

Before editing files or proposing a commit, run `git branch --show-current`. If it differs from the branch the session started on ( e.g. switched by an IDE / script ), stop and tell the user before making changes.

## 3. Commit / push

- `git commit` only when explicitly asked ( see CLAUDE.md § 0 CRITICAL RULE ).
- Never push on your own.
