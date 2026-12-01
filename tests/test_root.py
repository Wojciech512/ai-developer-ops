"""scripts/aidevops-root.sh: artifact root, its binding, and the gate command.

The resolver answers from its own location, so each test copies it into a
throwaway tool directory. That exercises the real resolution and keeps the
repository's own .tmp/ out of it.
"""
import shutil
import subprocess
import unittest
from pathlib import Path

from tests.util import REPO, SCRIPTS, env_without_git, git_repo, temp_dir

RESOLVER = SCRIPTS / "aidevops-root.sh"


class ResolverCase(unittest.TestCase):
    def setUp(self):
        self.tmp = temp_dir(self)
        self.tool = self.tmp / "tool"
        (self.tool / "scripts").mkdir(parents=True)
        shutil.copy(RESOLVER, self.tool / "scripts" / RESOLVER.name)
        # The ambient session exports harness variables; leaving them in would
        # make every variant test resolve to claude-codex.
        base = {k: v for k, v in env_without_git().items()
                if not k.startswith(("CLAUDE", "CODEX"))}
        self.env = dict(
            base,
            # the OpenSpec store registry is machine-wide; point it at the
            # temp dir so tests never touch the real one
            HOME=str(self.tmp), XDG_DATA_HOME=str(self.tmp / "share"),
            XDG_CONFIG_HOME=str(self.tmp / "config"),
            GIT_CONFIG_NOSYSTEM="1",
            GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t",
            GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t",
        )

    def ado(self, body, cwd, env=None):
        """Source the copied resolver and run body in cwd."""
        script = f'. "{self.tool}/scripts/aidevops-root.sh"\n{body}\n'
        return subprocess.run(
            ["bash", "-c", script], cwd=str(cwd), env=env or self.env,
            capture_output=True, text=True,
        )

    def out(self, body, cwd, env=None):
        r = self.ado(body, cwd, env)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout.strip()

    def status(self, repo):
        """Everything git can see, including ignored files and the config."""
        out = subprocess.run(
            ["git", "status", "--porcelain", "--ignored=matching"],
            cwd=str(repo), env=self.env, capture_output=True, text=True).stdout
        cfg = (Path(repo) / ".git" / "config").read_text()
        exclude = Path(repo) / ".git" / "info" / "exclude"
        return out, cfg, exclude.read_text() if exclude.exists() else ""

    def repo(self, name="repo", remote=None):
        """A git repository at tmp/<name>, so the directory name is <name>."""
        base = self.tmp / name
        base.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "init", "-q"], cwd=base, env=self.env,
                       check=True)
        if remote:
            subprocess.run(["git", "remote", "add", "origin", remote],
                           cwd=base, env=self.env, check=True)
        return base


class ArtifactRoot(ResolverCase):
    def test_tool_dir_is_the_tool_tree_not_the_project(self):
        repo = self.repo()
        self.assertEqual(self.out("ado_tool_dir", repo), str(self.tool))

    def test_project_name_is_the_repository_directory_name(self):
        repo = self.repo(name="mcp-bluemate-platform")
        self.assertEqual(
            self.out("ado_project_name", repo), "mcp-bluemate-platform")

    def test_root_sits_under_the_tool_tmp_directory(self):
        repo = self.repo(name="some-project")
        self.assertEqual(
            self.out("ado_artifact_root", repo),
            f"{self.tool}/.tmp/some-project/data")

    def test_a_name_needing_quoting_survives(self):
        repo = self.repo(name="my project (v2)")
        self.assertEqual(
            self.out("ado_artifact_root", repo),
            f"{self.tool}/.tmp/my project (v2)/data")

    def test_outside_a_repository_there_is_no_root(self):
        outside = self.tmp / "plain"
        outside.mkdir()
        self.assertNotEqual(self.ado("ado_artifact_root", outside).returncode, 0)

    def test_binding_does_not_change_the_project(self):
        repo = self.repo()
        before = self.status(repo)
        self.out("ado_bind", repo)
        self.assertEqual(self.status(repo), before)


class ShellPortability(ResolverCase):
    """The resolver is sourced by hooks (bash) and by agents in the user's own
    shell. Under zsh BASH_SOURCE is unset, which once collapsed the tool
    directory to / and aimed artifacts at the filesystem root."""

    def tool_dir_under(self, shell):
        repo = self.repo()
        r = subprocess.run(
            [shell, "-c",
             f'. "{self.tool}/scripts/aidevops-root.sh"; ado_tool_dir'],
            cwd=str(repo), env=self.env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout.strip()

    def test_bash(self):
        self.assertEqual(self.tool_dir_under("bash"), str(self.tool))

    def test_sh(self):
        self.assertEqual(self.tool_dir_under("sh"), str(self.tool))

    def test_zsh(self):
        if not shutil.which("zsh"):
            self.skipTest("zsh not installed")
        self.assertEqual(self.tool_dir_under("zsh"), str(self.tool))


class Binding(ResolverCase):
    def test_unbound_project_is_not_in_use(self):
        self.assertNotEqual(self.ado("ado_in_use", self.repo()).returncode, 0)

    def test_bound_project_is_in_use(self):
        repo = self.repo()
        self.out("ado_bind", repo)
        self.assertEqual(self.ado("ado_in_use", repo).returncode, 0)

    def test_same_name_different_path_is_not_in_use(self):
        """Two repositories can share a directory name; the second must not
        inherit the first's root, or it would run the first's gate."""
        first = self.repo(name="twins")
        self.out("ado_bind", first)
        shutil.rmtree(first)
        second = self.tmp / "elsewhere" / "twins"
        second.mkdir(parents=True)
        subprocess.run(["git", "init", "-q"], cwd=second, env=self.env,
                       check=True)
        self.assertNotEqual(self.ado("ado_in_use", second).returncode, 0)

    def test_state_without_a_binding_file_is_not_in_use(self):
        repo = self.repo()
        Path(self.out("ado_state_dir", repo)).mkdir(parents=True)
        self.assertNotEqual(self.ado("ado_in_use", repo).returncode, 0)

    def test_state_removed_mid_flight_is_not_in_use(self):
        repo = self.repo()
        self.out("ado_bind", repo)
        shutil.rmtree(Path(self.out("ado_state_dir", repo)))
        self.assertNotEqual(self.ado("ado_in_use", repo).returncode, 0)

    def test_tool_state_sits_above_the_store_root(self):
        """`openspec store setup` refuses a non-empty folder, so the binding and
        the gate must not live in the store root."""
        repo = self.repo()
        self.out("ado_bind", repo)
        root = Path(self.out("ado_artifact_root", repo))
        self.assertFalse(root.exists(), "store root must stay empty until setup")
        for name in (".aidevops-project",):
            self.assertTrue((root.parent / name).exists(), name)


class Workshop(ResolverCase):
    def test_a_feature_gets_its_own_workshop(self):
        repo = self.repo()
        self.assertEqual(
            self.out('ado_workshop invoice-download', repo),
            f"{self.tool}/.tmp/repo/data/invoice-download")

    def test_reserved_names_are_refused(self):
        """The store occupies these two; a workshop there would collide."""
        repo = self.repo()
        for name in ("openspec", ".openspec-store"):
            with self.subTest(name=name):
                self.assertNotEqual(
                    self.ado(f'ado_workshop {name}', repo).returncode, 0)

    def test_a_path_separator_is_refused(self):
        repo = self.repo()
        self.assertNotEqual(self.ado('ado_workshop "a/b"', repo).returncode, 0)

    def test_dot_names_are_refused(self):
        repo = self.repo()
        for name in (".", ".."):
            with self.subTest(name=name):
                self.assertNotEqual(
                    self.ado(f'ado_workshop "{name}"', repo).returncode, 0)

    def test_an_empty_name_is_refused(self):
        repo = self.repo()
        self.assertNotEqual(self.ado('ado_workshop ""', repo).returncode, 0)


class ReservedNamesOnCaseInsensitiveFilesystems(ResolverCase):
    """macOS and Windows fold case, so a literal match let `OpenSpec` resolve to
    the very same directory as the store and a write landed inside it."""

    def test_case_variants_of_reserved_names_are_refused(self):
        repo = self.repo()
        for name in ("OpenSpec", "OPENSPEC", "openSpec",
                     ".OpenSpec-Store", ".OPENSPEC-STORE"):
            with self.subTest(name=name):
                self.assertNotEqual(
                    self.ado(f'ado_workshop "{name}"', repo).returncode, 0)

    def test_an_ordinary_name_still_passes(self):
        repo = self.repo()
        self.assertEqual(
            self.ado('ado_workshop open-specification', repo).returncode, 0)


class CollidingNames(ResolverCase):
    """The root is keyed by directory name, which the human chose for
    readability. The collision must therefore be refused, not silently taken
    over: the second repository would clobber the first one's gate and notes."""

    def second_repo_same_name(self):
        first = self.repo(name="twins")
        self.out("ado_bind", first)
        second = self.tmp / "elsewhere" / "twins"
        second.mkdir(parents=True)
        subprocess.run(["git", "init", "-q"], cwd=second, env=self.env,
                       check=True)
        return first, second

    def test_binding_a_colliding_repository_is_refused(self):
        first, second = self.second_repo_same_name()
        r = self.ado("ado_bind", second)
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("already belongs to", r.stderr)

    def test_the_first_repositorys_binding_survives(self):
        first, second = self.second_repo_same_name()
        self.ado("ado_bind", second)
        # git reports the resolved path, and on macOS /var is a symlink
        self.assertEqual(
            Path(self.out("ado_binding_file", first)).read_text().strip(),
            self.out("ado_repo_root", first))

    def test_the_first_repositorys_gate_survives(self):
        first, second = self.second_repo_same_name()
        (first / "Makefile").write_text("check:\n\t@true\n")
        self.out("ado_gate_record", first)
        before = Path(self.out("ado_gate_file", first)).read_text()
        self.ado("ado_gate_record", second)
        self.assertEqual(
            Path(self.out("ado_gate_file", first)).read_text(), before)


class GateRecording(ResolverCase):
    def test_a_recorded_command_is_not_overwritten_by_detection(self):
        """Re-running discovery is advertised as safe, so it must not replace a
        command the human chose over the detected one."""
        repo = self.repo()
        (repo / "Makefile").write_text("check:\n\t@true\n")
        self.out('ado_gate_record "scripts/ci.sh"', repo)
        self.assertEqual(self.out("ado_gate_command", repo), "scripts/ci.sh")


class GateRestamp(ResolverCase):
    """A stale digest must move the stamp, not re-detect over a human's choice."""

    def recorded_then_changed(self, command):
        repo = self.repo()
        (repo / "Makefile").write_text("check:\n\t@true\n")
        self.out(f'ado_gate_record "{command}"', repo)
        (repo / "Makefile").write_text("check:\n\t@echo changed\n")
        return repo

    def test_a_changed_configuration_makes_the_command_undetermined(self):
        repo = self.recorded_then_changed("scripts/ci.sh")
        self.assertNotEqual(self.ado("ado_gate_command", repo).returncode, 0)

    def test_restamping_keeps_the_command_and_revalidates_it(self):
        repo = self.recorded_then_changed("scripts/ci.sh")
        self.assertEqual(self.ado("ado_gate_restamp", repo).returncode, 0)
        self.assertEqual(self.out("ado_gate_command", repo), "scripts/ci.sh")

    def test_restamping_refuses_when_nothing_was_recorded(self):
        self.assertNotEqual(
            self.ado("ado_gate_restamp", self.repo()).returncode, 0)


class StorePath(ResolverCase):
    def test_a_store_path_creates_the_store_while_the_root_is_empty(self):
        repo = self.repo()
        out = self.out("ado_store_path docs/architecture.puml", repo)
        root = Path(self.out("ado_artifact_root", repo))
        self.assertEqual(out, f"{root}/docs/architecture.puml")
        self.assertTrue((root / "openspec" / "specs").is_dir())

    def test_the_parent_directory_is_created(self):
        repo = self.repo()
        out = Path(self.out("ado_store_path deep/nested/file.md", repo))
        self.assertTrue(out.parent.is_dir())

    def test_it_refuses_to_leave_the_store_root(self):
        """The change id is model-shaped, so it reaches here from task text.
        `openspec/changes/../../..` walked into another project's state
        directory and then into the tool tree, which is a symlink to the live
        repository on this machine."""
        repo = self.repo()
        root = Path(self.out("ado_artifact_root", repo))
        escapes = (
            "openspec/changes/../../../../x/y",
            "../escape",
            "openspec/changes/id/..",
            "openspec/changes/id/./x",
            "/etc/passwd",
            "openspec\\changes\\x",
            "",
        )
        for rel in escapes:
            with self.subTest(rel=rel or "<empty>"):
                r = self.ado(f'ado_store_path "{rel}"', repo)
                self.assertEqual(r.returncode, 1, r.stdout)
                self.assertIn("aidevops:", r.stderr)
                self.assertEqual(r.stdout.strip(), "")
        # nothing was created outside the root on the way
        self.assertFalse((root.parent / "x").exists())
        self.assertFalse((root.parent.parent / "escape").exists())

    def test_a_refusal_survives_the_shell_that_does_not_word_split(self):
        """The first version looped over `$rel` to check segments. zsh does not
        word-split an unquoted expansion, so the loop saw one segment and let
        `..` through: the check has to be pattern-based."""
        repo = self.repo()
        for shell in ("bash", "sh", "zsh"):
            with self.subTest(shell=shell):
                script = (f'. "{self.tool}/scripts/aidevops-root.sh"\n'
                          'ado_store_path "openspec/changes/../../../x"\n')
                r = subprocess.run([shell, "-c", script], cwd=str(repo),
                                   env=self.env, capture_output=True, text=True)
                self.assertEqual(r.returncode, 1, r.stdout)

    def test_creating_the_store_binds_the_root(self):
        """A skill that forgot ado_bind left a populated root with no binding,
        which makes ado_in_use false - the turn-ending gate then treats the
        repository as none of its business."""
        repo = self.repo()
        self.out("ado_store_path openspec/changes/id/x.md", repo)
        root = Path(self.out("ado_state_dir", repo))
        # compare against the resolver's own answer: on macOS /var is a symlink
        # to /private/var, so the recorded path is the resolved one
        self.assertEqual((root / ".aidevops-project").read_text().strip(),
                         self.out("ado_repo_root", repo))
        self.assertEqual(self.ado("ado_in_use", repo).returncode, 0)

    def test_it_refuses_when_the_root_belongs_to_another_repository(self):
        repo = self.repo()
        state = Path(self.out("ado_state_dir", repo))
        state.mkdir(parents=True, exist_ok=True)
        (state / ".aidevops-project").write_text("/somewhere/else\n")
        r = self.ado("ado_store_path openspec/changes/id/x.md", repo)
        self.assertEqual(r.returncode, 1)
        self.assertIn("already belongs to", r.stderr)


class GatePrecedence(ResolverCase):
    def detect(self, files):
        repo = self.repo()
        for name, text in files.items():
            (repo / name).write_text(text)
        return repo, self.ado("ado_gate_detect", repo)

    def test_check_target_wins(self):
        _, r = self.detect({"Makefile": "check:\n\t@true\n"})
        self.assertEqual(r.stdout.strip(), "make -s check")

    def test_build_file_without_a_check_target_does_not_outrank_a_task_runner(self):
        """A stray Makefile must not leave the gate undetermined."""
        _, r = self.detect({
            "Makefile": "build:\n\t@true\n",
            "package.json": '{"scripts": {"test": "jest"}}',
        })
        self.assertEqual(r.stdout.strip(), "npm test")

    def test_python_project(self):
        _, r = self.detect({"pyproject.toml": "[project]\nname='x'\n"})
        self.assertEqual(r.stdout.strip(), "python3 -m pytest")

    def test_rust_project(self):
        _, r = self.detect({"Cargo.toml": "[package]\nname='x'\n"})
        self.assertEqual(r.stdout.strip(), "cargo test")

    def test_no_source_leaves_it_undetermined(self):
        _, r = self.detect({"README.md": "x\n"})
        self.assertNotEqual(r.returncode, 0)


class GateValidity(ResolverCase):
    def recorded(self, files=None, command=None):
        repo = self.repo()
        for name, text in (files or {"Makefile": "check:\n\t@true\n"}).items():
            (repo / name).write_text(text)
        body = "ado_gate_record" + (f' "{command}"' if command else "")
        self.out(body, repo)
        return repo

    def test_a_recorded_command_is_returned(self):
        repo = self.recorded()
        self.assertEqual(self.out("ado_gate_command", repo), "make -s check")

    def test_no_gate_file_is_undetermined(self):
        self.assertNotEqual(
            self.ado("ado_gate_command", self.repo()).returncode, 0)

    def test_a_gate_file_without_a_command_is_undetermined(self):
        repo = self.recorded()
        gate = Path(self.out("ado_gate_file", repo))
        gate.write_text("config_digest=abc\n")
        self.assertNotEqual(self.ado("ado_gate_command", repo).returncode, 0)

    def test_a_gate_file_without_a_digest_is_undetermined(self):
        repo = self.recorded()
        Path(self.out("ado_gate_file", repo)).write_text("command=make -s check\n")
        self.assertNotEqual(self.ado("ado_gate_command", repo).returncode, 0)

    def test_changed_test_configuration_invalidates_the_record(self):
        repo = self.recorded()
        (repo / "Makefile").write_text("check:\n\t@echo changed\n")
        self.assertNotEqual(self.ado("ado_gate_command", repo).returncode, 0)

    def test_a_human_supplied_command_is_recorded(self):
        repo = self.recorded(files={"README.md": "x\n"}, command="just test")
        self.assertEqual(self.out("ado_gate_command", repo), "just test")

    def test_recording_does_not_change_the_project(self):
        """Before/after, not bare emptiness: the fixture's own Makefile is the
        project's file, so an empty status would be the wrong assertion."""
        repo = self.repo()
        (repo / "Makefile").write_text("check:\n\t@true\n")
        before = self.status(repo)
        self.out("ado_gate_record", repo)
        self.assertEqual(self.status(repo), before)


class RuntimeDetection(ResolverCase):
    def variant(self, **extra):
        return self.out("ado_runtime_variant", self.repo(),
                        env=dict(self.env, **extra))

    def test_claude_only(self):
        self.assertEqual(self.variant(CLAUDE_PLUGIN_ROOT="/x"), "claude")

    def test_codex_only(self):
        self.assertEqual(self.variant(CODEX_COMPANION_SESSION_ID="s"), "codex")

    def test_both(self):
        self.assertEqual(
            self.variant(CLAUDE_PLUGIN_ROOT="/x",
                         CODEX_COMPANION_SESSION_ID="s"), "claude-codex")

    def test_neither_stays_unresolved(self):
        self.assertEqual(self.variant(), "unresolved")

    def test_host_github(self):
        repo = self.repo(remote="https://github.com/o/r.git")
        self.assertEqual(self.out("ado_host", repo), "github")

    def test_host_gitlab(self):
        repo = self.repo(remote="git@gitlab.com:g/p.git")
        self.assertEqual(self.out("ado_host", repo), "gitlab")

    def test_no_remote_stays_unresolved(self):
        self.assertEqual(self.out("ado_host", self.repo()), "unresolved")

    def test_unknown_remote_stays_unresolved(self):
        repo = self.repo(remote="https://example.com/o/r.git")
        self.assertEqual(self.out("ado_host", repo), "unresolved")

    def test_two_remotes_on_different_hostings_stay_unresolved(self):
        """A default here would silently prepare the wrong template."""
        repo = self.repo(remote="https://github.com/o/r.git")
        subprocess.run(["git", "remote", "add", "mirror",
                        "https://gitlab.com/g/p.git"],
                       cwd=repo, env=self.env, check=True)
        self.assertEqual(self.out("ado_host", repo), "unresolved")


if __name__ == "__main__":
    unittest.main()
