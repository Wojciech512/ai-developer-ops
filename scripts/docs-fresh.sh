#!/usr/bin/env bash
# Binds the rendered diagram to its source by content, in whichever directory
# the documents actually live. One mechanism for both cases, so the producer and
# the check can never disagree about the path:
#
#   - a target project: the documents are in its artifact root, outside the
#     project tree, and this runs as a process step rather than as part of the
#     project's own command, which knows nothing about them;
#   - this tool: the documents are its product, so they stay in docs/.
#
# mtime is deliberately not used: git does not restore mtimes, so a stale
# committed image would pass an mtime check in a fresh clone.
set -u
DIR="${1:-}"
if [ -z "$DIR" ]; then
	# shellcheck source=scripts/aidevops-root.sh
	. "$(dirname "$0")/aidevops-root.sh"
	if [ "$(ado_repo_root 2>/dev/null)" = "$(ado_tool_dir)" ]; then
		DIR="$(ado_tool_dir)/docs"
	else
		DIR="$(ado_artifact_root)/docs" || exit 0
	fi
fi

PUML="$DIR/architecture.puml"
SVG="$DIR/architecture.svg"
STAMP="$DIR/architecture.svg.sha256"

[ -f "$PUML" ] || exit 0

sha() {
	if command -v shasum >/dev/null 2>&1; then
		shasum -a 256 "$1"
	elif command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$1"
	else
		echo "docs-fresh: no sha256 tool" >&2
		return 1
	fi
}

for required in "$SVG" "$STAMP"; do
	[ -f "$required" ] || {
		echo "docs-fresh: $required is missing; render the diagram" >&2
		exit 1
	}
done

have="$(sha "$PUML")" || exit 1
have="$(printf '%s' "$have" | cut -d' ' -f1)"
want="$(cat "$STAMP")"
if [ -z "$have" ] || [ -z "$want" ]; then
	echo "docs-fresh: empty digest; render the diagram" >&2
	exit 1
fi
if [ "$have" != "$want" ]; then
	echo "docs-fresh: $SVG is stale for $PUML; render the diagram" >&2
	exit 1
fi
