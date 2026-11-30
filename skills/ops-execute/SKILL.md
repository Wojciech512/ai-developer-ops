---
name: ops-execute
description: Pick how implementation work gets done - fresh subagent per task, inline in this session, manually under human control, or the Codex worker. Recommends one, the human chooses. Usable inside ops-feature and on its own, e.g. after a bug diagnosis.
disable-model-invocation: true
argument-hint: [change-id]
---
This skill is the only place that asks for the mode. A caller hands over control here; it never asks itself, and a mode already chosen is carried over instead of asked again.

1. Read the inputs. With a change id: take the task list from the change's store (`--store <id>`), never from a path inside the project. Without a change directory: take the work from what the human just asked for and say that the recommendation rests on their description, not on a plan file. Resolve which modes exist here with `ado_runtime_variant` from `scripts/aidevops-root.sh`, not from a file in the project.
2. Recommend exactly one mode and give the premise from what you just read. Independent tasks -> fresh context per task. Tasks that build on each other, or a single short task -> inline. The human wants to drive, or the work is exploratory -> manual. Variant `codex` or `claude-codex` with the work on the Codex side -> worker.
3. Offer the modes as options to pick through the harness's own option picker, recommendation first, each saying what it costs (no picker: the same list, numbered, in text):
   - `superpowers:subagent-driven-development` - fresh subagent per task from tasks.md. Needs a harness with subagents. Keeps each task's context clean; findings travel only through the files and the report.
   - `superpowers:executing-plans` - inline, task by task, in this session. Full continuity; fills the context window faster.
   - manual - the agent does only what the human asks for right now; tasks.md is a checklist, not a queue. Moving to the next task and to the next stage both need the human to say so.
   - Codex worker - the OpenSpec apply skill available in that harness driving the `worker` agent, one task per thread. Needs a change: the `worker` agent takes a change id plus a task id and reads that change's folder from the project's store, so this mode is unavailable for work that has no change. This repo does not define the skill's invocation name; confirm it in the harness before using it rather than guessing.
   Wait for the choice. A mode whose mechanism is missing here is named as unavailable - never silently swapped for another.
4. When you hand control to an instruction that produces a helper file — `superpowers:writing-plans` above all — give it the path inside this feature's workshop under the artifact root, so nothing lands in the project tree. An instruction that cannot take an alternative path is named as such, and its output is moved to the workshop afterwards. Offer isolation in a worktree as a recommendation, not a condition: `superpowers:using-git-worktrees` keeps a half-finished change off the current tree and is worth it with more than one change in flight; with a single change it is overhead. Starting without it is a valid answer.
5. State the rule the mode does not change: a failing test comes before the implementation, in every mode, because `AGENTS.md` carries it. Do not offer it as a choice.
6. Run the chosen mode. After each task `make check` must be green. For any third-party API the implementer asks docs-researcher first (Codex: docs_researcher).
