---
name: ops-review
description: Modular review with identical stages for any target - an OpenSpec change id, a PR or MR, a branch, a commit range, or a path. Use before merge and for any review request.
argument-hint: <target> [--no-spec] [--no-security] [--no-cross] [--comment]
---
Resolve the variant and the hosting at runtime with `scripts/aidevops-root.sh` (source it: `ado_runtime_variant`, `ado_host`, `ado_artifact_root`, `ado_gate_command`) — never from a file in the project, because the tool installs none. An unresolved value stays unresolved: say so and skip the steps that depend on it. Normalize the target:
- a change id known to this project's store (`openspec list --store <id>`) → diff = current branch vs default branch; spec = that change's folder inside the store, never a path in the project
- a number, `!123` or a URL → PR/MR; spec = change id named in its description, else none
- `A..B`, a branch name, or a path → that target; spec = none
Run the stages in order. Skip a stage only when its flag is given; whoever runs the review records that skip as `review/<substage>` with its reason in the change's handoff.md; with no change directory (a path, a range or a PR/MR with no change id) there is nowhere to record it, so state the skipped substages and their reasons in the report instead and say the record was not persisted. Every stage uses the report format from AGENTS.md (BLOCKER/WARN/NOTE with file:line, verdict PASS/FAIL).
1. Spec: only if spec exists. Claude: `/opsx:verify <id>`. Codex: `$openspec-verify <id>`.
2. Correctness. Claude: `/code-review <target> high`, add `--comment` when the target is a PR/MR and --comment was given. Codex: `codex review` for branch or uncommitted work; for a GitHub PR comment `@codex review`; for a path or range delegate to the reviewer agent with that target. When a finding concerns a third-party API, verify it with docs-researcher before reporting it.
3. Security. Claude: `/security-review` if available, else the installed security plugin skill (check the `/` list). Codex: Codex Security plugin review of code changes. If none is installed: run the review agent with a security-only prompt and mark the stage "fallback".
4. Cross-model. claude-codex: `/codex:adversarial-review --base <base>`. claude: cross-reviewer agent. codex: reviewer agent (gpt-6-astra). The reviewer model must differ from the author model.
5. Verdict: count BLOCKER and WARN per stage. If spec exists, write sections review A, review B, security and spec in the change's `evidence.md` inside the store, each with its verdict and a line identifying the content you actually reviewed — ops-ship reads a verdict without one as unknown, so a section missing it does not count as run. Local work, which is the usual case inside a change: `tree: <id>` from the normalisation procedure below. Use a tree id rather than a digest of `git diff`: a diff identifies the difference from HEAD, so committing an unrelated file would leave the digest untouched while the content being released changed. A PR/MR, a branch or a range: `rev: <head sha of that target>`, never local HEAD, because local commits the target does not have would otherwise inherit this verdict.

Identity is a normalised git tree id, and both sides of any comparison go through one procedure. Run it from the repo root — `cd "$(git rev-parse --show-toplevel)"` first, because `git add -A -- .` from a subdirectory silently drops changes outside it:

```
set -e
idx=$(mktemp)
GIT_INDEX_FILE="$idx" git read-tree <revision>
GIT_INDEX_FILE="$idx" git rm -rf --cached -q --ignore-unmatch -- ':(top)openspec/changes/<id>'
GIT_INDEX_FILE="$idx" git add -A -- ':/' ':(exclude,top)openspec/changes/<id>'   # working tree only
GIT_INDEX_FILE="$idx" git write-tree
rm -f "$idx"
```

For the content in front of you, `<revision>` is HEAD and the `add` line runs, so the id covers base plus working tree plus untracked files. For a `rev: <sha>` identity, `<revision>` is that sha and the `add` line is skipped. Nothing in the real index or working tree moves either way.

`-f` and `set -e` are both load-bearing. Normalising an older revision stages a bookkeeping entry that differs from both HEAD and the file on disk, and plain `git rm --cached` refuses exactly that case; without `-f` the removal fails, and without `set -e` the chain carries on and `write-tree` returns a tree that still holds the bookkeeping — a silently wrong id, which is worse than an error.

Three more things this buys, each of which a simpler scheme got wrong. `git rm --cached` is what stops a commit of `evidence.md` from changing the id: `read-tree` keeps already-committed bookkeeping, and an exclusion on `add` only skips updating it. Running from the root is what stops a run inside a subdirectory from ignoring code changes elsewhere. And `git rev-parse <sha>^{tree}` on its own is NOT comparable to the result above, because it still carries the bookkeeping directory the other side drops — a `rev:` must be normalised by the same procedure, not shortcut. Final verdict is FAIL when any BLOCKER remains. Report to the user. This skill never edits code: the owner fixes, then reruns.
When a decision belongs to the human, give one recommendation with its premise and the rest as options to pick through the harness's own option picker, recommendation first - never a wall of prose they have to answer in their own words. Where no picker exists, a short numbered list carries the same options.
