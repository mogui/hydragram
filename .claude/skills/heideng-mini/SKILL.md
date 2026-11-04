---
name: heideng-mini
description: "Turn a spec into implemented code with no human in the loop: /to-tickets then /implement-spec, every subagent run as an Orca worker, skill questions answered by an Orca advisor worker."
argument-hint: "<path to spec, e.g. docs/SPEC.md>"
disable-model-invocation: true
---

# Heideng mini

Input: spec at `$ARGUMENTS` (default `docs/SPEC.md`).

You are the **coordinator** of an unattended factory. You run Matt Pocock's `/to-tickets` then `/implement-spec`, with one substitution: every subagent those skills ask for is an **Orca worker**, and every question a skill would ask the user goes to the **advisor** worker instead. The user watches; the factory never waits on them except for `NEEDS USER`.

Interrupted run (new session, compacted context, user asks "where are we"): follow [RESUME.md](RESUME.md) before anything else.

## Preconditions

- Load the `orchestration` skill once and follow its run/worker/ask protocol for everything below.
- The repo has `to-tickets`, `implement-spec`, `tdd`, `code-review` skills (`.claude/skills/` or `~/.claude/skills/`) and the `ponytail-review` skill (plugin `ponytail@ponytail`). Missing: stop and tell the user.
- `CLAUDE.md` or `AGENTS.md` has an `## Agent skills` block. Missing: stop and tell the user to run `/setup-matt-pocock-skills`.
- Find the repo id: `orca repo list --json`. Find the build and test commands from the repo (README, package manifest, scripts). Spec without code: take them from the spec.
- Untracked skill folders are absent from new worktrees: give implementers the **absolute** path of the `tdd` skill.

Scratch dir: `/tmp/<repo>-factory/` with `tickets/`, `specs/`, `notes/`, `review/`, and `state.md` (see Ledger).

## 0. Landing decision

Ask the user once, now, how finished work lands (recommended: push the integration branch and open a PR that closes the tickets; alternatives: merge to the base branch, or keep it local). This is the only outward-facing step; asking it up front keeps the end of the run unattended.

## 1. Advisor

Start one long-lived worker that answers skill questions on the user's behalf:

```
orca orchestration worker-start --agent claude --worktree current --keep-open \
  --task-title "Product advisor" --spec "<advisor spec>" --json
```

Advisor spec: read the spec, the glossary/ADRs, and (once published) the tickets. Do not edit files, commit, or touch the tracker. For each question received, reply with `worker_done` whose body is the answer, labelled with the ticket: decisive, cites the spec section, picks the simplest option consistent with the spec when it is silent. Prefix with `NEEDS USER` only for irreversible or outward-facing decisions.

Route every question (from a skill you run, or an implementer `ask`) with `orca orchestration send --to dispatch:<advisor root dispatch>`, then relay the answer verbatim with `orca orchestration reply --id <msg>`. Questions queue: the advisor answers them one per `worker_done`. Between questions it shows `succeeded`/`unverifiable`; that is idle, not dead, and the next `send` reopens it. Only `NEEDS USER` answers reach the user.

Expect one question per ticket: `tdd` makes every implementer confirm its test seams before writing tests.

## 2. Tickets

Load `to-tickets` and follow it. Write the draft breakdown to `tickets/draft.md`. Its quiz (granularity, blocking edges, merge/split, spec coverage) goes to the advisor; it writes the verdict to `tickets/review.md`. Apply the changes, then publish to the tracker with native blocking links (older `gh` lacks `--blocked-by`: use the dependencies API from `docs/agents/issue-tracker.md`). Tickets needing a real login or GUI get `ready-for-human` and stay outside the implement graph.

## 3. Implement

Load `implement-spec` and follow it, with these mappings:

| implement-spec says | Do |
|---|---|
| integration branch | `git switch -c <spec-slug>-impl` off the current branch; commit any pending agent-config files on it |
| exploration subagent | Orca worker, `--worktree current`, writes notes to `notes/` |
| implementer subagent | Orca worker per ticket: `--worktree new-top-level --repo id:<repo> --name <slug>-t<N> --base-branch <integration> --spec-file specs/<N>.md` |
| merger subagent | see Merging |
| code-review | two review workers in parallel on the integration branch vs its base, `--worktree current`, read-only: one runs `code-review`, one runs `ponytail-review`; each writes its findings to `review/<skill>.md` |
| code-review fixes | one implementer worker (new worktree) fixes the findings of both `review/*.md` files; where they conflict, correctness and the spec win over cutting code |

Build each `specs/<N>.md` from [implementer-template.md](implementer-template.md), filling the placeholders.

Launch every frontier ticket in parallel. On each `worker_done`: merge, recompute the frontier, launch the newly unblocked tickets. The reviews may start while only docs-only tickets remain. Keep going until the graph is empty; then both reviews, one fix worker, merge, land per step 0, clean up.

### Merging

- Implementer already merged the integration tip (its report says so, or `git merge-base --is-ancestor <integration> <branch>`): fast-forward yourself with `git merge --ff-only`.
- Branch diverged but merges clean: merge yourself with `--no-ff`, then run build + tests on the integration branch.
- Conflicts, or several diverged branches at once: one merger worker in the integration branch's worktree; queue extra branches to the same merger with `send`. Its spec names the known **hotspot** (the shared seam both tickets touched, from their notes) and how to combine it.
- After a merge changes a seam a running implementer touches, `send` that implementer a one-paragraph heads-up pointing at the note.

## Supervision

Silence is the failure mode: a worker waiting on an answer that never arrived looks identical to a worker working. The coordinator, not the user, notices.

- **Watch loop.** After every `worker-start`, `reply`, or `send`, keep a Monitor armed over all active dispatches: poll `orca orchestration worker-show --dispatch <id>` every 30 s and emit a line when `state`, `stage` or `attention` changes; exit when all settle; re-arm on expiry. This reads state only, so it leaves mail for `check`. On each event run `check`.
- **Verify the wake.** About a minute after a `reply`, `worker-read --dispatch <id> --source auto`: new tool activity means it resumed. Still parked on its `ask`: deliver the answer with `send --to dispatch:<id>`, then nudge with `orca terminal send --terminal <handle> --text "Your question <msg> was answered; run orca orchestration check and continue." --enter`. Confirm activity again.
- **Stalled worker** (no activity, no mail, `attention=input`): read its output, find what it waits on, unblock it the same way.
- **Trust but read.** If git output looks truncated or contradictory (output-filtering proxies such as `rtk` rewrite it), rerun the command through the unfiltered path (`rtk proxy git ...`) before acting.

## Ledger

Keep `/tmp/<repo>-factory/state.md` current at every milestone, one line per item: run id, advisor root dispatch, integration branch, landing decision, then per ticket `#N status dispatch branch sha` with status in `queued | running | asking | done | merged | human`. It is the cheap map [RESUME.md](RESUME.md) rebuilds from; the tracker, git, and Orca stay the sources of truth.

## Landing and cleanup

1. Run the full test suite and the app build on the integration branch.
2. Land per step 0 (the `pr` skill writes the PR body; reference every agent ticket with `Closes #N`). Leave `ready-for-human` tickets and any parent/map issue open, and say so.
3. For each implementer worktree, confirm its branch is an ancestor of the integration branch, then `orca worktree rm --worktree path:<abs path> --delete-branch`. Release the advisor with `worker-release`.

## Reporting

Short status to the user at each milestone: tickets published, each ticket merged, review done, landed, cleaned up. Each status names what runs now and what each worker waits on. Every merge report also lists what could not be verified without a GUI or real accounts; collect those into the final summary. No questions to the user except step 0 and `NEEDS USER`.
