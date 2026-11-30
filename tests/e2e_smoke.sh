#!/usr/bin/env bash
# E2E smoke: discovery leaves a fresh repository untouched, artifacts land in
# the tool tree, and a requested product change touches exactly its own files.
#
# This runs the real scripts from the real tool tree, so the state it creates is
# real too; it lives under the tool's ignored .tmp/ and is removed on exit. The
# project directory names are fixed (`repo`, `repo-gitlab`), so a leftover from
# an interrupted run would be reused - which is why cleanup removes the whole
# state directory, not just the store root inside it.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
STATES=""
cleanup() {
	rm -rf "$TMP"
	for s in $STATES; do rm -rf "$s"; done
}
trap cleanup EXIT

# Remember each project's state directory as soon as it is known, so an
# interrupted run cannot leave one behind: a leftover binding makes the next
# run refuse, because the root would belong to a temp path that is now gone.
remember_state() { STATES="${STATES:+$STATES }$(dirname "$1")"; }

STUB="$TMP/bin"
mkdir -p "$STUB"
printf '#!/bin/sh\nexit 0\n' >"$STUB/claude"
cp "$STUB/claude" "$STUB/codex"
chmod +x "$STUB/claude" "$STUB/codex"
export PATH="$STUB:/usr/bin:/bin" HOME="$TMP" GIT_CONFIG_NOSYSTEM=1
unset CLAUDE_PLUGIN_ROOT CLAUDECODE CODEX_COMPANION_SESSION_ID 2>/dev/null || true

# the state of everything git can see, including ignored files and the config
state() { (
	cd "$1"
	git status --porcelain --ignored=matching
	cat .git/config
	cat .git/info/exclude 2>/dev/null || true
	git log --oneline 2>/dev/null || true
); }

mkdir "$TMP/repo"
cd "$TMP/repo" || exit 1
git init -q
git remote add origin https://github.com/example/e2e.git
printf 'check:\n\t@true\n' >Makefile
git add -A
git -c user.email=t@t -c user.name=t commit -qm base

BEFORE="$(state "$TMP/repo")"
out="$(bash "$ROOT/scripts/init.sh")"
echo "$out" | grep -q "INIT_DONE variant=unresolved host=github"
echo "$out" | grep -q "gate:      make -s check"
echo "$out" | grep -q "not provided by this tool"
echo "$out" | grep -q "core.hooksPath"
echo "$out" | grep -qv "leftovers"

# the whole point: discovery changed nothing the project can see
AFTER="$(state "$TMP/repo")"
[ "$BEFORE" = "$AFTER" ] || {
	echo "E2E: discovery changed the repository" >&2
	diff <(echo "$BEFORE") <(echo "$AFTER") >&2 || true
	exit 1
}

# none of the files the installing version used to create
for p in .aidevops AGENTS.md .githooks .claude .codex .github .gitignore; do
	[ -e "$p" ] && {
		echo "E2E: init created $p" >&2
		exit 1
	}
done

# artifacts exist, but in the tool tree
ARTIFACTS="$(echo "$out" | sed -n 's/^artifacts: //p')"
case "$ARTIFACTS" in
"$ROOT"/.tmp/*) : ;;
*)
	echo "E2E: artifact root outside the tool tree: $ARTIFACTS" >&2
	exit 1
	;;
esac
# the binding and the gate live one level above the store root, because
# `openspec store setup` refuses a non-empty root
STATE="$(dirname "$ARTIFACTS")"
remember_state "$ARTIFACTS"
[ -f "$STATE/.aidevops-project" ] || {
	echo "E2E: no binding recorded in $STATE" >&2
	exit 1
}
[ -f "$STATE/gate.env" ] || {
	echo "E2E: no gate recorded in $STATE" >&2
	exit 1
}
[ -e "$ARTIFACTS" ] && {
	echo "E2E: store root created too early; setup would refuse it" >&2
	exit 1
}

# a requested product change touches exactly its own files, and is committable
printf 'print("hi")\n' >app.py
CHANGED="$(git status --porcelain)"
[ "$CHANGED" = "?? app.py" ] || {
	echo "E2E: unexpected working tree: $CHANGED" >&2
	exit 1
}

# an older project's leftovers are named, never removed
printf 'old\n' >AGENTS.md
out2="$(bash "$ROOT/scripts/init.sh")"
echo "$out2" | grep -q "leftovers"
[ "$(cat AGENTS.md)" = "old" ] || {
	echo "E2E: init touched the project's AGENTS.md" >&2
	exit 1
}
rm -f AGENTS.md app.py

# the same for a gitlab host, because the report differs per hosting
mkdir "$TMP/repo-gitlab"
cd "$TMP/repo-gitlab" || exit 1
git init -q
git remote add origin https://gitlab.com/example/e2e.git
out3="$(bash "$ROOT/scripts/init.sh")"
echo "$out3" | grep -q "INIT_DONE variant=unresolved host=gitlab"
echo "$out3" | grep -q "gate:      UNDETERMINED"
remember_state "$(echo "$out3" | sed -n 's/^artifacts: //p')"

echo "E2E_SMOKE_OK"
