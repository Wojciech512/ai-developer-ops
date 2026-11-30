#!/usr/bin/env bash
# Project discovery, deterministic part. Run inside the target repository.
#
# This does NOT install anything. The process is available from the machine-wide
# installation: hooks are registered at plugin level, skills are read from the
# tool tree, and the Codex agents live in the harness's own agents directory.
# What used to be copied into the project is now either detected at runtime or
# read from the tool tree, so this script only reports what it found and what it
# deliberately does not provide.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
	echo "Run inside a git repository."
	exit 1
}
# shellcheck source=scripts/aidevops-root.sh
. "$ROOT/scripts/aidevops-root.sh"

VARIANT="$(ado_runtime_variant)"
HOST="$(ado_host)"
ARTIFACTS="$(ado_artifact_root)"

ado_bind
if GATE="$(ado_gate_record 2>/dev/null && ado_gate_command)"; then :; else GATE=""; fi

echo "project:   $(ado_project_name)"
echo "artifacts: $ARTIFACTS"
echo "variant:   $VARIANT"
echo "host:      $HOST"
if [ -n "$GATE" ]; then
	echo "gate:      $GATE"
else
	echo "gate:      UNDETERMINED - record it with: ado_gate_record '<command>'"
	echo "           until then the turn-ending gate refuses, because it cannot evaluate."
fi

echo "not provided by this tool:"
echo "  - server-side checks: CI reads them from the repository, so adding them is yours"
echo "  - PR/MR description template: the hosting reads it from the repository too"
echo "  - push-time gate: enabling it changes your repository config, so it is opt-in:"
echo "      git config core.hooksPath \"$ROOT/githooks\""
echo "  - project instruction text: offered, never written - ask the init skill for it"

LEFTOVERS=""
for p in .aidevops AGENTS.md .githooks/pre-push .claude/settings.json .codex/agents; do
	[ -e "$p" ] && LEFTOVERS="${LEFTOVERS:+$LEFTOVERS }$p"
done
if [ -n "$LEFTOVERS" ]; then
	echo "leftovers from an older, installing version of this tool (yours to remove): $LEFTOVERS"
fi

echo "INIT_DONE variant=$VARIANT host=$HOST"
