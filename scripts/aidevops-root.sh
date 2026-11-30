#!/usr/bin/env bash
# Shared resolver for the artifact root, its binding and the project's gate.
# Sourced, never run: prints nothing by itself. Every consumer — stop-gate,
# pre-push, init, the renderer — asks here, so two of them can never disagree.
set -u

# The tool directory is this file's parent's parent. The file lives in the tool
# tree whoever reads it, so the answer is the same for every harness and needs
# no environment variable.
ado_tool_dir() { (cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd); }

ado_repo_root() {
	local r
	r="$(git rev-parse --show-toplevel 2>/dev/null)" || return 1
	[ -n "$r" ] || return 1
	printf '%s\n' "$r"
}

ado_project_name() {
	local r
	r="$(ado_repo_root)" || return 1
	basename "$r"
}

# <tool>/.tmp/<repo directory name>/data
ado_artifact_root() {
	local n
	n="$(ado_project_name)" || return 1
	printf '%s/.tmp/%s/data\n' "$(ado_tool_dir)" "$n"
}

ado_binding_file() {
	local root
	root="$(ado_artifact_root)" || return 1
	printf '%s/.aidevops-project\n' "$root"
}

# Create the root and record which repository it belongs to.
ado_bind() {
	local root bf repo
	root="$(ado_artifact_root)" || return 1
	repo="$(ado_repo_root)" || return 1
	bf="$(ado_binding_file)" || return 1
	mkdir -p "$root" || return 1
	printf '%s\n' "$repo" >"$bf"
}

# 0 when the root exists and belongs to the current repository. A missing root
# and a binding pointing elsewhere mean the same thing: the process is not used
# here, so a global mechanism must not act. Two repositories can share a
# directory name, and without this check the second would run the first's gate.
ado_in_use() {
	local root bf repo
	root="$(ado_artifact_root)" || return 1
	[ -d "$root" ] || return 1
	bf="$(ado_binding_file)" || return 1
	[ -f "$bf" ] || return 1
	repo="$(ado_repo_root)" || return 1
	[ "$(cat "$bf" 2>/dev/null)" = "$repo" ]
}

# A feature's workshop: plans, diagrams and notes for one piece of work.
# `openspec` and `.openspec-store` are reserved, because the store occupies
# them, and a path separator in the name is refused rather than silently
# creating a nested directory.
ado_workshop() { # <feature>
  local name root
  name="${1:-}"
  [ -n "$name" ] || return 1
  case "$name" in
  openspec | .openspec-store) return 1 ;;
  */* | *\\*) return 1 ;;
  . | ..) return 1 ;;
  esac
  root="$(ado_artifact_root)" || return 1
  printf '%s/%s\n' "$root" "$name"
}

ado_sha256() {
	if command -v shasum >/dev/null 2>&1; then
		shasum -a 256
	elif command -v sha256sum >/dev/null 2>&1; then
		sha256sum
	else
		echo "no sha256 tool" >&2
		return 1
	fi
}

# Digest of the files that decide which command the gate is. A verdict recorded
# against another configuration is not valid for this one.
ado_config_digest() {
	local repo f
	repo="$(ado_repo_root)" || return 1
	{
		for f in Makefile package.json pyproject.toml pytest.ini setup.cfg tox.ini Cargo.toml go.mod; do
			if [ -f "$repo/$f" ]; then
				printf '%s\n' "$f"
				cat "$repo/$f"
			fi
		done
	} 2>/dev/null | ado_sha256 | cut -c1-12
}

ado_gate_file() {
	local root
	root="$(ado_artifact_root)" || return 1
	printf '%s/gate.env\n' "$root"
}

ado_gate_value() { # <key>
	local gf
	gf="$(ado_gate_file)" || return 1
	[ -f "$gf" ] || return 1
	sed -n "s/^$1=//p" "$gf" | head -1
}

# Precedence of sources. A build file without a check target must not outrank a
# working task runner, so the check target is tried first and then fallen past.
ado_gate_detect() {
	local repo
	repo="$(ado_repo_root)" || return 1
	if [ -f "$repo/Makefile" ] && grep -q '^check:' "$repo/Makefile"; then
		printf 'make -s check\n'
		return 0
	fi
	if [ -f "$repo/package.json" ] && grep -q '"test"[[:space:]]*:' "$repo/package.json"; then
		printf 'npm test\n'
		return 0
	fi
	if [ -f "$repo/pyproject.toml" ] || [ -f "$repo/pytest.ini" ] ||
		[ -f "$repo/setup.cfg" ] || [ -f "$repo/tox.ini" ]; then
		printf 'python3 -m pytest\n'
		return 0
	fi
	if [ -f "$repo/Cargo.toml" ]; then
		printf 'cargo test\n'
		return 0
	fi
	if [ -f "$repo/go.mod" ]; then
		printf 'go test ./...\n'
		return 0
	fi
	return 1
}

ado_gate_record() { # [command]
	local cmd gf
	cmd="${1:-}"
	if [ -z "$cmd" ]; then cmd="$(ado_gate_detect)" || return 1; fi
	ado_bind || return 1
	gf="$(ado_gate_file)" || return 1
	{
		printf 'command=%s\n' "$cmd"
		printf 'config_digest=%s\n' "$(ado_config_digest)"
	} >"$gf"
}

# Prints the command, or returns non-zero when it is undetermined. Undetermined
# covers: no file, no command field, no digest, and a digest that no longer
# matches the project's configuration.
ado_gate_command() {
	local cmd dig
	cmd="$(ado_gate_value command)" || return 1
	[ -n "$cmd" ] || return 1
	dig="$(ado_gate_value config_digest)" || return 1
	[ -n "$dig" ] || return 1
	[ "$dig" = "$(ado_config_digest)" ] || return 1
	printf '%s\n' "$cmd"
}

# Which harness is executing, from its own environment rather than from a file
# in the project. Unresolved stays unresolved: no default is substituted.
ado_runtime_variant() {
	local c=0 x=0
	[ -n "${CLAUDE_PLUGIN_ROOT:-}" ] || [ -n "${CLAUDECODE:-}" ] && c=1
	[ -n "${CODEX_COMPANION_SESSION_ID:-}" ] || [ -n "${CODEX_SANDBOX:-}" ] && x=1
	if [ "$c" = 1 ] && [ "$x" = 1 ]; then
		printf 'claude-codex\n'
	elif [ "$c" = 1 ]; then
		printf 'claude\n'
	elif [ "$x" = 1 ]; then
		printf 'codex\n'
	else printf 'unresolved\n'; fi
}

# Hosting from the remote, never from a file. Several remotes pointing at
# different hostings, or none at all, resolve to unresolved rather than to a
# default, because a wrong default silently prepares the wrong template.
ado_host() {
	local urls seen=""
	urls="$(git remote 2>/dev/null | while read -r r; do git remote get-url "$r" 2>/dev/null; done)"
	[ -n "$urls" ] || {
		printf 'unresolved\n'
		return 0
	}
	case "$urls" in *github*) seen="github" ;; esac
	case "$urls" in *gitlab*) seen="${seen:+$seen }gitlab" ;; esac
	case "$seen" in
	github) printf 'github\n' ;;
	gitlab) printf 'gitlab\n' ;;
	*) printf 'unresolved\n' ;;
	esac
}
