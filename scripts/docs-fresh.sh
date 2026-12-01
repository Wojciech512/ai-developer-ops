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
# --stamp records the digest after a successful render; without it the digest is
# only checked. One script for both, because a checker that nothing feeds is a
# gate that always fails: the first render would report a missing stamp.
#
# The target may be a directory, which carries the conventional
# architecture.puml, or the source file itself. Taking the file matters for the
# design stage: it names its diagrams freely, and a checker that only knows one
# filename reported success for every other name - a gate that always passes.
MODE=check
DIR=""
TARGET=""
for arg in "$@"; do
	case "$arg" in
	--stamp) MODE=stamp ;;
	*) TARGET="$arg" ;;
	esac
done
if [ -n "$TARGET" ] && [ ! -d "$TARGET" ]; then
	# An explicitly named source that does not exist is an error, unlike a
	# directory with no diagram in it: the caller said which file to bind.
	case "$TARGET" in
	*.puml) ;;
	*)
		echo "docs-fresh: $TARGET is neither a directory nor a .puml source" >&2
		exit 1
		;;
	esac
	[ -f "$TARGET" ] || {
		echo "docs-fresh: $TARGET does not exist" >&2
		exit 1
	}
	PUML="$TARGET"
	SVG="${TARGET%.puml}.svg"
	STAMP="$SVG.sha256"
else
	DIR="$TARGET"
fi
if [ -z "${PUML:-}" ] && [ -z "$DIR" ]; then
	# shellcheck source=scripts/aidevops-root.sh
	. "$(dirname "$0")/aidevops-root.sh"
	if [ "$(ado_repo_root 2>/dev/null)" = "$(ado_tool_dir)" ]; then
		DIR="$(ado_tool_dir)/docs"
	else
		DIR="$(ado_artifact_root)/docs" || exit 0
	fi
fi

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

if [ -z "${PUML:-}" ]; then
	PUML="$DIR/architecture.puml"
	SVG="$DIR/architecture.svg"
	STAMP="$DIR/architecture.svg.sha256"
	# A directory with no diagram is not a failure: the project gate runs this
	# where there may be nothing to bind.
	[ -f "$PUML" ] || exit 0
fi


if [ "$MODE" = stamp ]; then
	[ -f "$SVG" ] || {
		echo "docs-fresh: $SVG is missing; nothing to stamp" >&2
		exit 1
	}
	# The digest is captured first: `sha f | cut` would take its status from cut,
	# so a failing hash tool would store an empty digest that the check accepts.
	digest="$(sha "$PUML")" || exit 1
	digest="$(printf '%s' "$digest" | cut -d" " -f1)"
	[ -n "$digest" ] || {
		echo "docs-fresh: empty digest; refusing to stamp" >&2
		exit 1
	}
	printf '%s\n' "$digest" >"$STAMP"
	exit 0
fi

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
