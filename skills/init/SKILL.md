---
name: init
description: Report what the ai-developer-ops process found in this repository and what it deliberately does not provide. Installs nothing - the process is available from the machine-wide installation. Run whenever you want the picture; it is not a prerequisite.
disable-model-invocation: true
---
ROOT = $CLAUDE_PLUGIN_ROOT if set, otherwise ~/.ai-developer-ops. This skill writes nothing into the project: the process is already available, because the hooks are registered at plugin level, the skills are read from the tool tree, and the Codex agents live in the harness's own agents directory. Nothing here is a prerequisite for using the process.

1. Run `bash "$ROOT/scripts/init.sh"`. Read its output: project, artifact root, variant, hosting, gate command, and the list of what the tool does not provide. Stop and report if it fails.
2. If the gate came back UNDETERMINED, ask the human for the command that runs this project's checks and record it with `ado_gate_record '<command>'`. Until it is recorded the turn-ending gate refuses, because a gate it cannot evaluate is not a gate. Offer the candidates you can see as options to pick.
3. Recon: run ops-discover --onboarding. It writes the architecture model, diagram source, rendered image and the descriptive document into the project's artifact root - never into the project tree - and reports the stack and the detected build/test/lint/run commands.
4. Report, and name every boundary rather than papering over it:
   - what the tool does not provide: server-side checks and the PR/MR description template, because the hosting reads both from the repository; the push-time gate, because enabling it changes the repository's own config.
   - the push-time gate as an opt-in command the human may run: `git config core.hooksPath "$ROOT/githooks"`.
   - leftovers from an older, installing version of this tool, named as removable, never removed by you.
   - that the process rules bind mechanically through the global hooks and inside these skills, but **not** outside them. A human who wants them binding in ordinary conversation adds the text to their own instruction file; offer the text, do not write it. The same holds for redirecting a third-party instruction's output: inside these skills the path is handed over explicitly, and for an instruction the human invokes directly only a line in their global instruction file covers it.
5. Say explicitly that nothing was created, nothing was committed, and `git status` is unchanged. Do not tell anyone to commit: there is nothing of the tool's to commit.

When a decision belongs to the human, give one recommendation with its premise and the rest as options to pick through the harness's own option picker, recommendation first - never a wall of prose they have to answer in their own words. Where no picker exists, a short numbered list carries the same options.
