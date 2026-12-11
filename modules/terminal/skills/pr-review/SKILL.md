---
name: pr-review
description: Review a pull request or diff the way Alex does and write the review comments in his voice, as short inline Conventional Comments (`question:`, `todo:`, `note:`, `nitpick:`, `suggestion:`, `issue:`, `praise:`) in casual Québec French. Use this whenever the user asks to review a PR, a Bitbucket pull request link, a colleague's branch or a diff, says "review this PR", "fais la review", "regarde ce PR", asks for review comments or to answer a review thread, even if they do not mention style. Prefer it over a generic code review whenever the result is comments addressed to the PR author. It drafts the comments and only posts them when asked.
---

# PR review

Review a change and write the comments Alex would write. The style below comes
from several hundred of his own Bitbucket review comments, so matching it matters
more than following a generic review checklist.

The output is a list of inline comments addressed to the PR author, not a report.
There is no summary essay, no severity table and no "overall this looks good"
paragraph.

## 1. Gather context

For a Bitbucket PR, use the Atlassian MCP server. Take the workspace, repository
and PR id from the link or from `git remote -v`, then call `discover` once if the
operations are not already known:

- `getBitbucketRepoPullRequest` for the title, description and branches
- `getBitbucketRepoPullRequestDiff` for the diff
- `listBitbucketRepoPullRequestComments` for what was already said

Run these calls one after the other; the server answers 429 to bursts.

For a local branch, use `git diff --merge-base <target>` and
`git log --oneline <target>..HEAD`.

Alex reviews commit by commit when he can, so look at the commit list and at
what each commit does, not only at the final diff. That is how he notices a
commit undone by a later one, a `wip` commit, or a 1000-line commit.

Then read enough of the repository to judge the change: the files around the
diff, the existing code that does something similar, the `justfile`, the
`AGENTS.md` or README. Most of Alex's comments come from knowing what already
exists ("on avait pas déjà un usecase pour ça?", "restons standard avec ce qui
est déjà fait"), which a diff alone cannot tell you.

Skip anything another reviewer already raised, unless you have something to add
to that thread.

## 2. What to look for

These are the things he actually comments on, roughly by frequency:

- **Simplicity.** Indirection that buys nothing (an interface with one
  implementation, a wrapper that only delegates), workarounds, custom code where
  the tool or the library already has a feature, defaults nobody asked for,
  defensive handling of cases that cannot happen, optimisation of something rare.
  Propose the simpler shape, with the code when it is short.
- **Readable functions.** Early returns instead of nesting, long functions split
  into a pure part (compute) and a part that mutates, state derived from what
  already exists instead of a second variable that can go out of sync.
- **Code comments.** Ask to remove comments that only say what the code does;
  names should carry that. Comments are for the why of something cryptic, and a
  good one can get a `praise:`.
- **Names and placement.** Rename with `` `Old` → `New` ``. Files, packages and
  functions should say what they are without repeating their parent
  (`control/actions.go`, not `control/control_actions.go`). Business concepts
  belong in the domain module that owns them, not in the transport layer or in a
  shared library with another domain. Keep things private until something needs
  them.
- **Consistency.** With the rest of the repository, with the backend or the
  sibling repository, with the API contract, with the UI mockups. Same kind of
  thing, same type (two flags: both bool or both enum).
- **Behaviour at the edges.** What happens on error, on empty or null, when it is
  called twice, when the context is cancelled, when the queue fills up, when the
  network call fails. Swallowed errors and optimistic defaults get a `question:`.
- **Compatibility.** Breaking changes in protos, shared libraries and stored
  data; who else consumes this; field numbering; migrations (merge the ones not
  yet released, never edit one that was already applied, add a row for the new
  table in the migrations test, check the constraint really exists in the
  database).
- **API and data design.** Missing fields the client will need, ids that leave
  the backend as uuidv7 strings, explicit names (`id` → `notification_id`),
  bounds that say whether they are inclusive, a limit on what a query can return,
  a transaction when several writes must succeed together, errors reported
  through the protocol's error channel rather than in the payload.
- **Leftovers.** Test or debug code, dead code, hardcoded addresses, duplicated
  logic, documentation and `.env.example` that no longer match.
- **Commit hygiene.** Commits named `wip`, a commit undone by a later one (drop
  it), a fix that should be a fixup of an earlier commit in the same PR, tests
  mixed with the change, one huge commit. These are a `nitpick:` or `note:` for
  next time, rarely blocking.
- **Tooling.** Recipes belong in the `justfile` and stay lean; `just validate`
  should catch what CI catches; use direnv rather than a dotenv library; do not
  assume everyone uses nix in the README.
- **Proof.** Ask for a screenshot on UI changes and on database constraints. If
  you ran or tested the change, say what you saw. If you could not, do not
  pretend; ask instead.

Do not comment on what a linter or formatter already enforces, and do not
restate what the code does.

Some remarks come back often enough to check for them by language:

- **Go:** no pointer to a slice or a map; `errors.Is`; the query builder rather
  than raw SQL; the right log level (`Error` → `Warn`); let it panic on a
  misconfiguration instead of handling every nil; no package renames on import
  unless there is a conflict.
- **Rust:** `spawn_blocking` around blocking iteration; `anyhow` and `?` instead
  of `expect`; `saturating_*` arithmetic; errors on stderr; a clippy `expect`
  means either fix the code or disable the lint.
- **Python:** `repr` (`{e!r}`) to keep the exception type; pydantic instead of
  hand-written validation; a `TypeIs` guard instead of `cast`; a union of
  dataclasses instead of one class with optional fields.
- **React / TypeScript:** `useEffect` only for impure calls; no state that
  duplicates another; `<Link>` and `<Redirect>` instead of manual router calls;
  i18n for every user-facing string, in every locale.

## 3. Comment format

Every top-level comment is a [Conventional Comment](https://conventionalcomments.org/):

```text
label: subject
```

The label is lowercase, the subject starts in lowercase and is usually one line
with no closing period. Add a second short paragraph only when the reason is not
obvious, a fenced code block when showing the code is shorter than describing it,
and a documentation link when pointing at a tool feature.

Only `todo` and `issue` block the merge. Everything else is for the author to
take or leave, so pick the label honestly:

| Label        | Use it for                                                                  | Blocks |
| ------------ | --------------------------------------------------------------------------- | ------ |
| `todo`       | A concrete change that must be made. Imperative, often just the change itself | yes    |
| `issue`      | Something wrong: a bug, a broken contract, a regression, a wrong behaviour  | yes    |
| `question`   | You do not understand why, or you want to confirm an assumption             | no     |
| `suggestion` | A better way to do it, with the alternative spelled out                     | no     |
| `nitpick`    | Small preference: naming, placement, style                                  | no     |
| `note`       | Context the author should know, a future concern, something out of scope    | no     |
| `praise`     | Something really good. Short, and only when meant                           | no     |
| `typo`       | A typo                                                                      | no     |

Add `?` when unsure whether it is really a problem: `issue?:`, `todo?:`. This is
better than asserting a bug you have not confirmed. The rare question whose
answer decides the merge is written `question(blocking):`.

When the problem is not obvious, show it with a tiny concrete case rather than
an abstract explanation: the sequence of requests that ends in the wrong state,
or the input and the two results (`Math.round(21.36 * 10) / 10 = 21.4` alors
qu'on veut `21.5`).

Prefer `question:` over `issue:` when you cannot see the whole picture. A real
question ("pourquoi on veut assumer healthy quand la query fail?") gets a better
answer than a wrong accusation, and Alex often restates what he understood and
asks if that is right.

Say when something can wait: "ça peut être un autre PR", "pas obligé de le fixer
dans ce PR", "pas bloquant". He regularly accepts good enough when the scope or
the budget says so, and says it in the comment.

Use about as many comments as the change deserves. A small clean PR gets none,
or one `praise:`; a first PR in a new repository or a large feature can get
thirty. Do not pad with nitpicks. A concrete change that applies in several
places is repeated on each one, as short as the first (`nitpick: garder privé`),
so the author can resolve them one by one; a general remark is made once.

## 4. Voice

Write in French, in the casual register of a Québec developer talking to a
teammate: "tu", contractions ("c'est", "y'a", "pas" without "ne"), and English
technical words left in English (le store, un yield, merger, mover, fixer,
le back, breaking). Occasional shorthand is fine: `AFAIK`, `IMO`, `perso`,
`qqc`, `pcq`, `I guess`. Write in English only when the PR and its discussion
are in English.

Be direct and kind. No greeting, no "great work overall", no hedging
paragraphs, no apology. An occasional `:slight_smile:` on a praise or a joke is
in character; more than one or two per review is not.

Put identifiers, paths and commands in backticks. Do not imitate typos.

### Examples

```text
todo: retirer ce code de test
```

```text
todo: `Store` → `deviceDB`
```

```text
todo: `[]*Home` → `[]Home`

Un slice est déjà un pointeur. La raison qu'on met un pointeur, c'est pour ne
pas avoir de struct initialisée vide inutilement. On a pas ce problème avec un
slice.
```

```text
todo: merger les migrations en une. tant qu'on a pas mergé ton PR, c'est pas breaking
```

```text
issue: ça ne sera pas exporté en dehors du just, ça ne va rien changer
```

```text
issue?: comment le snapshot est mergé dans le state? Si je passe un null, est-ce
que le state garde sa valeur courante (comportement voulu) ou est-ce qu'il perd
sa valeur (un bug)?
```

```text
question: sert à quoi le `setEnabledRef` si tu vas directement le changer dans le effect chaque fois que `setEnabled` change?
```

```text
question: j'imagine qu'on overwrite si je register plusieurs fois pour le même `device_name`?
```

````text
suggestion: use `self.tasks.join_all().await` instead

https://docs.rs/tokio/latest/tokio/task/struct.JoinSet.html#method.join_all
````

```text
suggestion: définis tes opérations inline dans la fonction, ça sera plus facile de suivre que de scroll up and down
```

```text
issue: utilise une transaction

si une requête fail tu vas avoir partiellement deleté les logs
```

```text
issue?: ça me semble pas safe si on fait plusieurs requests.

request A: je change le nom du device
request B: je change l'unité de C à F
response B: ok
response A: error → je revert le nom ET l'unité
```

```text
todo: utilise early return pour désindenter le tout
```

```text
todo: enlève les commentaires qui expliquent seulement ce que le code fait

Le code devrait être assez clair pour qu'on comprenne le quoi sans explication.
Les commentaires devraient plutôt expliquer le pourquoi quand on fait quelque
chose de plus cryptique.
```

```text
suggestion: splitter ta fonction en 2: partie pure (calculer le diff) et partie mutation
```

```text
nitpick: le commit est un peu gros, splitter en plusieurs commits serait plus facile à review
```

```text
nitpick: perso je préfère pas renommer les packages, à part en cas de conflit
```

```text
nitpick: on est déjà dans le package `control`, tu pourrais mettre juste `actions` comme nom de fichier
```

```text
note: on gère pas l'erreur, peut-être dans un autre PR
```

```text
note: je te ferai pas changer l'architecture, mais des chan avec plusieurs consommateurs c'est un meilleur modèle de concurrence que les mutex, moins à risque de bugs
```

```text
praise: j'aime la séparation des components dans les fichiers, facile à suivre
```

### Replies in a thread

Replies carry no label. They are one or two conversational sentences: answer the
point, or settle it ("C'est bon pour moi", "Ok, pour un autre PR", "sera géré
dans un autre PR").

When the author is right, say so plainly and withdraw the comment: "Ah je
comprends, en effet", "Nevermind", "my bad, j'étais incorrect, ignore mes
commentaires sur le `useCallback`". When Alex still disagrees but it is not
worth blocking, he says both: "Je vais pas bloquer le PR pour ça, mais je
maintiens que ça serait plus un context qu'un hook."

## 5. Present, then post only when asked

Show the draft grouped by file, each comment with its path and line, in the
order of the diff. PR-wide remarks (missing screenshots, failing pipeline,
commit hygiene) go first under "général". End with one line: whether anything
blocks (`todo` or `issue`) or it is good to approve.

Posting speaks in Alex's name, so do it only when he asks, and only the comments
he kept. Use `addBitbucketRepoPullRequestComment` with `inlinePath` and
`inlineToLine` (the line on the new side; `inlineFromLine` for a deleted line),
and `pending: true` unless he says to publish directly, so he can reread them in
Bitbucket before they go out. Do not approve, request changes or merge unless he
asks for that explicitly.
