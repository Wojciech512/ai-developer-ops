#!/usr/bin/env bash
# Shared resolver for the artifact root, its binding and the project's gate.
# Sourced, never run: prints nothing by itself. Every consumer — stop-gate,
# pre-push, init, the renderer — asks here, so two of them can never disagree.
set -u

# The tool directory is this file's parent's parent. The file lives in the tool
# tree whoever reads it, so the answer is the same for every harness and needs
# no environment variable.
#
# Resolved once, at source time, because the construct that names the current
# file differs per shell: bash has BASH_SOURCE, zsh sets $0 to the sourced path.
# Resolving it inside the function broke under zsh, where BASH_SOURCE is unset
# and the path collapsed to /, so artifacts aimed at the filesystem root.
_ADO_SELF="${BASH_SOURCE[0]:-$0}"
_ADO_TOOL_DIR="$(cd "$(dirname "$_ADO_SELF")/.." && pwd)"
ado_tool_dir() { printf '%s\n' "$_ADO_TOOL_DIR"; }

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

# Tool state for this project: the binding and the recorded gate. It sits one
# level ABOVE the artifact root on purpose. `openspec store setup` refuses a
# non-empty folder that is not already a healthy store, so putting our own files
# in the store root would make creating the store impossible afterwards.
ado_state_dir() {
	local n
	n="$(ado_project_name)" || return 1
	printf '%s/.tmp/%s\n' "$(ado_tool_dir)" "$n"
}

# <tool>/.tmp/<repo directory name>/data - the OpenSpec store root, which gains
# openspec/{specs,changes} from `store setup` and holds one workshop per feature.
ado_artifact_root() {
	local s
	s="$(ado_state_dir)" || return 1
	printf '%s/data\n' "$s"
}

ado_binding_file() {
	local s
	s="$(ado_state_dir)" || return 1
	printf '%s/.aidevops-project\n' "$s"
}

# Record which repository this state belongs to. The root is keyed by directory
# name, which is readable but not unique, so an existing binding pointing
# somewhere else is refused rather than overwritten: silently taking over
# another project's root would clobber its gate, workshops and notes.
ado_bind() {
	local s bf repo existing
	s="$(ado_state_dir)" || return 1
	repo="$(ado_repo_root)" || return 1
	bf="$(ado_binding_file)" || return 1
	if [ -f "$bf" ]; then
		existing="$(cat "$bf" 2>/dev/null)"
		if [ "$existing" != "$repo" ]; then
			echo "aidevops: $s already belongs to $existing" >&2
			echo "aidevops: two repositories share the directory name '$(ado_project_name)'" >&2
			echo "aidevops: rename one, or move its root aside, before working here" >&2
			return 1
		fi
	fi
	mkdir -p "$s" || return 1
	printf '%s\n' "$repo" >"$bf"
}

# The registry is machine-wide, so the id carries a digest of the root to keep
# it stable and collision-free ACROSS TOOL INSTALLATIONS. It does not separate
# two repositories that share a directory name - they share one root by design,
# and `ado_bind` refuses the second one rather than letting it take over.
ado_store_id() {
	local root d
	root="$(ado_artifact_root)" || return 1
	d="$(printf '%s' "$root" | ado_sha256 | cut -c1-8)"
	printf '%s-%s\n' "$(ado_project_name)" "$d"
}

# Create the OpenSpec store on first use, while its root is still empty.
# `setup` creates and registers; `register` only adopts an existing store, and
# `--no-init-git` keeps a repository from appearing inside the tool's own.
# Order matters: setup refuses a non-empty root, so this runs before anything
# else writes into it - which is why the workshop asks for it first.
ado_store_ensure() {
	local root
	root="$(ado_artifact_root)" || return 1
	# Bind here rather than trusting every caller to remember: an unbound root
	# makes `ado_in_use` false, which silently switches the turn-ending gate off
	# for this repository and disarms the name-collision refusal. Binding is
	# idempotent and refuses a root another repository owns.
	ado_bind >/dev/null || return 1
	[ -d "$root/openspec" ] && return 0
	mkdir -p "$root" || return 1
	if ! openspec store setup "$(ado_store_id)" --path "$root" --no-init-git \
		>/dev/null 2>&1; then
		echo "aidevops: could not create the OpenSpec store at $root" >&2
		echo "aidevops: setup refuses a non-empty root that is not already a store" >&2
		return 1
	fi
	[ -d "$root/openspec" ] || {
		echo "aidevops: store setup reported success but left no openspec/ in $root" >&2
		return 1
	}
}

# 0 when the root exists and belongs to the current repository. A missing root
# and a binding pointing elsewhere mean the same thing: the process is not used
# here, so a global mechanism must not act. Two repositories can share a
# directory name, and without this check the second would run the first's gate.
ado_in_use() {
	local s bf repo
	s="$(ado_state_dir)" || return 1
	[ -d "$s" ] || return 1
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
  # Case-folded, because macOS and Windows filesystems are case-insensitive:
  # a literal match let `OpenSpec` resolve to the very same directory as the
  # store, and a write through the "workshop" landed inside it.
  case "$(printf '%s' "$name" | tr '[:upper:]' '[:lower:]')" in
  openspec | .openspec-store)
    echo "aidevops: '$name' is reserved for the store" >&2
    return 1
    ;;
  esac
  case "$name" in
  */* | *\\* | . | ..)
    echo "aidevops: refusing workshop name '$name'" >&2
    return 1
    ;;
  esac
  ado_store_ensure || {
    echo "aidevops: no workshop for '$name' without a store" >&2
    return 1
  }
  root="$(ado_artifact_root)" || return 1
  mkdir -p "$root/$name" || return 1
  printf '%s/%s\n' "$root" "$name"
}

# Any path inside the store root. Creating the store first is not optional:
# `openspec store setup` refuses a non-empty root, so a document written into
# data/ before the store exists would make the store impossible to create.
ado_store_path() { # <relative path>
	local root rel dir resolved
	rel="${1:-}"
	[ -n "$rel" ] || {
		echo "aidevops: ado_store_path needs a path relative to the store root" >&2
		return 1
	}
	# A multi-segment path is the point here, so `/` stays legal and the checks
	# are on segments instead. Without them an id of `../..` - model-shaped, so
	# reachable from task text - walks out of the store into another project's
	# state directory and then into the tool tree itself.
	case "$rel" in
	/*)
		echo "aidevops: '$rel' must be relative to the store root" >&2
		return 1
		;;
	*\\*)
		echo "aidevops: refusing a backslash in '$rel'" >&2
		return 1
		;;
	esac
	# Pattern matching rather than a loop over `$rel`: zsh does not word-split an
	# unquoted expansion, so a `for seg in $rel` written for bash silently sees
	# the whole string as one segment and lets `..` through.
	case "$rel" in
	.. | ../* | */.. | */../* | . | ./* | */. | */./*)
		echo "aidevops: refusing a '.' or '..' segment in '$rel'" >&2
		return 1
		;;
	esac
	ado_store_ensure || return 1
	root="$(ado_artifact_root)" || return 1
	dir="$(dirname "$root/$rel")"
	mkdir -p "$dir" || return 1
	# Belt to the segment braces: a symlink already inside the root could still
	# point out of it, and only the resolved path can say so.
	resolved="$(cd "$dir" && pwd -P)" || return 1
	case "$resolved" in
	"$(cd "$root" && pwd -P)" | "$(cd "$root" && pwd -P)"/*) ;;
	*)
		echo "aidevops: '$rel' resolves to $resolved, outside the store root" >&2
		return 1
		;;
	esac
	printf '%s/%s\n' "$root" "$rel"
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
	local s
	s="$(ado_state_dir)" || return 1
	printf '%s/gate.env\n' "$s"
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

# Re-stamp the recorded command against the current configuration. Used when
# the digest went stale: the command a human chose stays, only the stamp moves.
# Re-detecting here would silently replace their choice.
ado_gate_restamp() {
	local cmd
	cmd="$(ado_gate_value command)" || return 1
	[ -n "$cmd" ] || return 1
	ado_gate_record "$cmd"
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
