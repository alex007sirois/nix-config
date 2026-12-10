---
name: commit
description: Split uncommitted changes into small atomic commits in Alex's Conventional Commits style, `type(scope): summary`, then stage and commit them straight away. Use this whenever the user asks to commit, says "/commit", "commit this", "commit my changes", "make a commit", asks to split work into commits, or asks for a commit message, even if they do not mention conventional commits. Only adds commits; do not use it to push, open pull requests, rebase or rewrite history.
---

# Commit

Split the working tree into small commits whose messages look like the rest of
the user's history, and create them without stopping for approval. The style below comes from
several thousand of their own commits, so matching it matters more than
following a generic guide.

If the repository ships its own commit skill or commit rules (for example
`.agents/skills/atomic-commits`, a commitlint config, or a section in
`AGENTS.md`), follow those instead; they know the project's layout and
exceptions. Use this skill for everything they do not cover.

## Ground rules

These keep the operation safe to run without supervision:

- Only add commits. No `git push`, `--amend`, `rebase`, `reset` or `--force`.
  `git commit --fixup` is fine because it adds a commit.
- Do not skip hooks with `--no-verify`. If a hook fails, fix the cause or report it.
- Stage with `git add -- <paths>`, not `git add -A` or `git add .`, so nothing
  unintended slips in.
- No empty commits. If there is nothing to commit, say so.

## 1. Gather context

Run these and read the output:

```bash
git status --short
git diff
git diff --cached
git log --oneline -15
```

The log shows which types and scopes this repository already uses. Reuse the
existing spelling of a scope rather than introducing a variant (`migrations`
when the log says `migrations`, not `migration`).

To find commits that can take a fixup (step 3), list the ones that exist only on
the current branch:

```bash
b=$(git branch --show-current)
u=$(git rev-parse --abbrev-ref '@{upstream}' 2>/dev/null)
git log --oneline HEAD --not --exclude="$b" --branches --exclude="${u:-$b}" --remotes
```

If `git status` reports a merge, rebase, cherry-pick or revert in progress, or
unmerged files, stop and tell the user. Staging or splitting in that state can
lose the other side's changes.

## 2. Check for things that should not be committed

Stop and warn the user, without committing, if the changes contain secrets,
credentials, tokens, private keys, `.env` or `.envrc` files, or build artifacts
and binaries.

Leave generated files and vendored or subrepo directories out unless the user
asks for them, and mention that you left them out.

## 3. Split into commits

- One concern per commit, kept small. Reviewability matters more than every
  commit compiling on its own.
- If the user has already staged files, treat that as their selection for the
  first commit and plan the rest around it.
- Tests for a change usually get their own `test(scope): ...` commit right after
  it, unless the repository's rules say otherwise.
- Dependency and lock file updates are their own `build(...)` commit when they
  are independent, and belong with the change when that change caused them (for
  example a new flake input and its `flake.lock` entry).
- When one file mixes unrelated concerns, split it by hunks: write a partial
  patch and stage it with `git apply --cached <patch>`. `git add -p` and
  `git add -i` wait for interactive input and cannot be used. Ask when the split
  is ambiguous.

**Fixups.** When a change corrects or completes a commit that exists only on the
current branch and has the same concern and scope, attach it to that commit
instead of creating a new one:

- `git commit --fixup=<sha>` when the target's message is still accurate.
- `git commit --fixup=amend:<sha> -m "<new message>"` when the change makes the
  target's message wrong.

Pick a target only when no later commit touches the same lines, and never a
merge commit or another `fixup!`. When in doubt, make a normal commit. Leave
`fixup!` subjects exactly as git generates them, otherwise autosquash will not
match.

**Order.** Commit dependencies before the things that depend on them: project
plumbing first (config, task runner, CI, dependencies, docs), then data and
schema changes, then domain code, then the transport or interface layer, then
entrypoints.

## 4. Commit message

```text
type(scope): summary
```

- **Scope is expected.** Nearly every commit has one. Use the name of the
  package, module, component, directory or host the change belongs to: `gps`,
  `insight`, `nix`, `pipeline`, `work-laptop`. Nested scopes are written with either a slash or a dot
  (`grpc/fundamentum`, `grpc.notification`); it depends on the repository, so
  copy the separator the log already uses for that scope. Leave the scope out only when the change really spans the
  whole repository.
- **Summary** is lowercase, imperative ("add", not "added" or "adds"), with no
  period at the end. Aim for about 50 characters; the whole line must not exceed
  72. Say what changed in concrete terms.
- **One line.** Add a body only when the reason cannot be guessed from the
  summary, and then one or two lines saying why:

  ```text
  fix(insight): run database sessions in UTC

  Job STARTS moments and the NOW() conversions in the job statements assume UTC,
  while Doris sessions default to Asia/Shanghai.
  ```

- **Breaking changes** get `!` before the colon:
  `feat(grpc/fundamentum)!: cache asset types by device type`.
- No ticket references unless the user gives one or the recent history uses them.
- No `Co-authored-by` or other attribution trailers.

### Types

| Type       | Use it for                                                                 |
| ---------- | -------------------------------------------------------------------------- |
| `feat`     | Any change in behaviour or configuration: adding, enabling, updating or removing something |
| `fix`      | Correcting something that was broken                                       |
| `refactor` | Restructuring with no change in behaviour                                  |
| `build`    | Build system, packaging, dependencies, lock files, version bumps           |
| `ci`       | CI pipelines, container builds, linters and task-runner recipes such as `just` |
| `test`     | Adding or changing tests only                                              |
| `docs`     | Documentation only                                                         |
| `style`    | Formatting only                                                            |
| `perf`     | Performance improvement                                                    |
| `revert`   | Reverting an earlier commit                                                |

`feat` is deliberately broad: removing a feature or changing a setting is still
`feat`, for example `feat(insight): remove late topics`. Avoid `chore` unless
the repository's own rules list it; one of the types above almost always fits
better. Write `docs`, not `doc`.

Some messages recur and should be reused word for word when they apply:

- `build(nix): update lock file`
- `build(go): update deps`
- `build(protos): update protos`
- `test(<scope>): update tests`

### Examples

```text
feat(migrations): create device type mapping table
feat(device): persist device types and resolve asset type mappings
fix(function): use device_id from headers
refactor(permission): remove empty interceptor methods
test(grpc): update grpc tests for explicit user creation
ci(pipeline): login to docker registry before pipe
build(nix): update lock file
feat(work): support aarch64 binfmt
```

## 5. Commit

Commit straight away; do not ask for approval first. Ask only when something is
really ambiguous, such as a hunk that could belong to two commits or a file that
may not be meant for committing.

For each planned commit, in order:

```bash
git add -- <paths>
git commit -m "<message>"
```

or `git commit --fixup=<sha>` / `git commit --fixup=amend:<sha> -m "<message>"`
for fixups. Check `git diff --cached --name-only` before each commit when the
staging was not trivial.

## 6. Report

Run `git status --short` and `git log --oneline -<N>` and show the result,
followed by anything deliberately left uncommitted and why. If
fixup commits were created, tell the user they can squash them with
`git rebase -i --autosquash <base>`; do not run it.
