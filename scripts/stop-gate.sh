#!/usr/bin/env bash
# Blocks the end of a turn until the project's own quality gate passes.
# Exit 2 = block. The gate command comes from the artifact root, never from a
# file this tool installs into the project.
#
# Scope matters: this hook is registered at plugin level, so it runs in every
# repository on the machine. It acts only where the process is actually used,
# which is decided by the artifact root's binding - a missing root and a
# binding pointing at another path both mean "not here, pass".
set -u
INPUT="$(cat)"
if echo "$INPUT" | jq -e '.stop_hook_active == true' >/dev/null 2>&1; then exit 0; fi

# shellcheck source=scripts/aidevops-root.sh
. "$(dirname "$0")/aidevops-root.sh"

ado_in_use || exit 0

# Nothing changed means nothing to verify. Artifacts live outside the project,
# so a planning-only turn leaves the tree clean and is not gated.
if [ -z "$(git status --porcelain 2>/dev/null)" ]; then exit 0; fi

if ! CMD="$(ado_gate_command)"; then
	{
		echo "Quality gate undetermined for this project, so the turn cannot end."
		echo "Record the command that runs this project's checks:"
		echo "  ado_gate_record '<command>'   # or let ops-discover record it"
	} >&2
	exit 2
fi

# Run from the repository root: the command was detected for the root, and from
# a subdirectory `make -s check` fails with "No rule to make target" - which
# would read as a red gate instead of a misplaced one.
if OUT="$(cd "$(ado_repo_root)" && eval "$CMD" 2>&1)"; then exit 0; fi
{
	echo "Gate FAILED: $CMD"
	echo "Fix the root cause. Do not disable or skip tests."
	echo "$OUT" | tail -n 80
} >&2
exit 2
