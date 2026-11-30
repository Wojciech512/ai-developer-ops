---
name: ops-critique
description: Adversarial critique of an OpenSpec proposal, design and tasks by a different model, before any code. Use after /opsx:propose and before implementation.
argument-hint: <change-id>
---
Input: `proposal.md`, `design.md`, `specs/**` and `tasks.md` from the change's folder inside this project's store, resolved with `ado_artifact_root` and addressed with `--store <id>`. Concatenate them.
Critic prompt:
  "You are a harsh reviewer of a software change plan. Find logical gaps, missing edge cases, untestable requirements, contradictions between proposal, specs, design and tasks, risky assumptions, missing non-goals, and tasks too large for one context. Do not praise. Output sections: critical, major, minor, open questions."
Input and output live in the change's store, addressed with `--store <id>`; `critique.md` is written there, never into the project. Critic by variant, resolved at runtime with `ado_runtime_variant`:
- claude-codex: `codex exec -m gpt-6-astra -c model_reasoning_effort=high "<critic prompt + concatenated files>"`
- claude: cross-reviewer agent in a fresh context
- codex: reviewer agent (gpt-6-astra)
Save the raw output to `critique.md` in that same folder inside the store, never into the project. Summarize critical and major items to the user as concrete edits to the artifacts. Apply only what the user approves.
When a decision belongs to the human, give one recommendation with its premise and the rest as options to pick through the harness's own option picker, recommendation first - never a wall of prose they have to answer in their own words. Where no picker exists, a short numbered list carries the same options.
