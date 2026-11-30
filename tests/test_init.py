"""scripts/init.sh reports; it installs nothing.

The tool is available machine-wide, so discovery must leave the target
repository exactly as it found it. Each test copies the script into a throwaway
tool directory, which keeps the repository's own .tmp/ clean and exercises the
real path resolution.
"""
import shutil
import subprocess
import unittest
from pathlib import Path

from tests.util import SCRIPTS, env_without_git, run_script, temp_dir


class InitCase(unittest.TestCase):
    def setUp(self):
        self.tmp = temp_dir(self)
        self.tool = self.tmp / "tool"
        (self.tool / "scripts").mkdir(parents=True)
        for name in ("aidevops-root.sh", "init.sh"):
            shutil.copy(SCRIPTS / name, self.tool / "scripts" / name)
        base = {k: v for k, v in env_without_git().items()
                if not k.startswith(("CLAUDE", "CODEX"))}
        self.env = dict(
            base, GIT_CONFIG_NOSYSTEM="1",
            GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t",
            GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t",
        )

    def repo(self, name="target", remote=None, files=None):
        repo = self.tmp / name
        repo.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "init", "-q"], cwd=repo, env=self.env,
                       check=True)
        if remote:
            subprocess.run(["git", "remote", "add", "origin", remote],
                           cwd=repo, env=self.env, check=True)
        for fname, text in (files or {}).items():
            path = repo / fname
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        return repo

    def state(self, repo):
        """Everything git can see: tracked, untracked, ignored, and config."""
        porcelain = subprocess.run(
            ["git", "status", "--porcelain", "--ignored=matching"],
            cwd=str(repo), env=self.env, capture_output=True, text=True).stdout
        cfg = (Path(repo) / ".git" / "config").read_text()
        exclude = Path(repo) / ".git" / "info" / "exclude"
        log = subprocess.run(["git", "log", "--oneline"], cwd=str(repo),
                             env=self.env, capture_output=True,
                             text=True).stdout
        return porcelain, cfg, exclude.read_text() if exclude.exists() else "", log

    def init(self, repo, env=None):
        return run_script(self.tool / "scripts" / "init.sh", env or self.env,
                          cwd=repo)


class LeavesTheProjectAlone(InitCase):
    def test_refuses_outside_a_git_repository(self):
        plain = self.tmp / "plain"
        plain.mkdir()
        r = self.init(plain)
        self.assertEqual(r.returncode, 1)
        self.assertIn("Run inside a git repository", r.stdout + r.stderr)

    def test_repository_state_is_identical_afterwards(self):
        repo = self.repo(files={"Makefile": "check:\n\t@true\n"})
        subprocess.run(["git", "add", "-A"], cwd=repo, env=self.env,
                       check=True)
        subprocess.run(["git", "commit", "-qm", "base"], cwd=repo,
                       env=self.env, check=True)
        before = self.state(repo)
        r = self.init(repo)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.state(repo), before)

    def test_creates_none_of_the_files_the_old_version_installed(self):
        repo = self.repo(files={"Makefile": "check:\n\t@true\n"})
        self.assertEqual(self.init(repo).returncode, 0)
        for path in (".aidevops", "AGENTS.md", ".githooks", ".claude",
                     ".codex", ".github", ".gitlab", ".gitignore"):
            with self.subTest(path=path):
                self.assertFalse((repo / path).exists(), path)

    def test_does_not_set_the_hooks_path(self):
        repo = self.repo(files={"Makefile": "check:\n\t@true\n"})
        self.init(repo)
        got = subprocess.run(["git", "config", "--get", "core.hooksPath"],
                             cwd=repo, env=self.env, capture_output=True,
                             text=True)
        self.assertNotEqual(got.returncode, 0, got.stdout)

    def test_tool_state_lands_in_the_tool_tree(self):
        """Discovery records state, not the store: `openspec store setup`
        refuses a non-empty root, so the store root stays untouched here."""
        repo = self.repo(name="some-project",
                         files={"Makefile": "check:\n\t@true\n"})
        self.init(repo)
        state = self.tool / ".tmp" / "some-project"
        self.assertTrue((state / ".aidevops-project").is_file())
        self.assertTrue((state / "gate.env").is_file())
        self.assertFalse((state / "data").exists())


class RediscoveryIsSafe(InitCase):
    """The skill advertises re-running discovery as safe, so it must never
    replace a command the human recorded over the detected one."""

    def ado(self, body, cwd):
        return subprocess.run(
            ["bash", "-c",
             f'. "{self.tool}/scripts/aidevops-root.sh"\n{body}\n'],
            cwd=str(cwd), env=self.env, capture_output=True, text=True)

    def test_a_recorded_command_survives_rediscovery(self):
        repo = self.repo(files={"Makefile": "check:\n\t@true\n"})
        self.assertEqual(self.init(repo).returncode, 0)
        self.assertEqual(
            self.ado('ado_gate_record "scripts/ci.sh"', repo).returncode, 0)
        self.assertEqual(self.init(repo).returncode, 0)
        self.assertEqual(
            self.ado("ado_gate_command", repo).stdout.strip(), "scripts/ci.sh")

    def test_a_recorded_command_survives_a_configuration_change(self):
        """The stale digest used to send init down the detection branch, which
        overwrote the human's command with the detected one."""
        repo = self.repo(files={"Makefile": "check:\n\t@true\n"})
        self.init(repo)
        self.ado('ado_gate_record "scripts/ci.sh"', repo)
        (repo / "Makefile").write_text("check:\n\t@echo changed\n")
        out = self.init(repo)
        self.assertEqual(out.returncode, 0, out.stderr)
        self.assertEqual(
            self.ado("ado_gate_command", repo).stdout.strip(), "scripts/ci.sh")
        self.assertIn("gate:      scripts/ci.sh", out.stdout)


class StoreOrdering(InitCase):
    def ado(self, body, cwd):
        return subprocess.run(
            ["bash", "-c",
             f'. "{self.tool}/scripts/aidevops-root.sh"\n{body}\n'],
            cwd=str(cwd), env=self.env, capture_output=True, text=True)

    def test_a_document_path_creates_the_store_first(self):
        """Writing into data/ before the store exists would make
        `openspec store setup` refuse the root for good."""
        repo = self.repo(files={"Makefile": "check:\n\t@true\n"})
        self.init(repo)
        r = self.ado("ado_store_path docs/architecture.puml", repo)
        self.assertEqual(r.returncode, 0, r.stderr)
        root = Path(self.ado("ado_artifact_root", repo).stdout.strip())
        self.assertTrue((root / "openspec" / "changes").is_dir())
        self.assertTrue(r.stdout.strip().startswith(str(root)))


class Reports(InitCase):
    def report(self, **kwargs):
        repo = self.repo(**kwargs)
        r = self.init(repo)
        self.assertEqual(r.returncode, 0, r.stderr)
        return repo, r.stdout

    def test_names_project_artifacts_variant_host_and_gate(self):
        _, out = self.report(files={"Makefile": "check:\n\t@true\n"},
                             remote="https://github.com/o/r.git")
        for key in ("project:", "artifacts:", "variant:", "host:", "gate:"):
            with self.subTest(key=key):
                self.assertIn(key, out)
        self.assertIn("make -s check", out)
        self.assertIn("host:      github", out)

    def test_gitlab_remote_is_reported(self):
        _, out = self.report(remote="git@gitlab.com:g/p.git",
                             files={"Makefile": "check:\n\t@true\n"})
        self.assertIn("gitlab", out)

    def test_unresolved_values_are_named_not_defaulted(self):
        _, out = self.report()
        self.assertIn("host:      unresolved", out)
        self.assertIn("variant:   unresolved", out)

    def test_an_undetermined_gate_says_how_to_record_it(self):
        _, out = self.report(files={"README.md": "x\n"})
        self.assertIn("UNDETERMINED", out)
        self.assertIn("ado_gate_record", out)
        self.assertIn("refuses", out)

    def test_names_what_the_tool_does_not_provide(self):
        _, out = self.report(files={"Makefile": "check:\n\t@true\n"})
        self.assertIn("not provided by this tool", out)
        for item in ("server-side checks", "PR/MR description template",
                     "push-time gate", "project instruction text"):
            with self.subTest(item=item):
                self.assertIn(item, out)

    def test_the_push_gate_is_offered_as_an_opt_in_command(self):
        _, out = self.report(files={"Makefile": "check:\n\t@true\n"})
        self.assertIn("core.hooksPath", out)

    def test_leftovers_of_an_older_version_are_named_but_kept(self):
        repo, out = self.report(files={
            "Makefile": "check:\n\t@true\n",
            "AGENTS.md": "old\n",
            ".aidevops/variant": "claude\n",
        })
        self.assertIn("leftovers", out)
        self.assertIn("AGENTS.md", out)
        self.assertIn(".aidevops", out)
        self.assertTrue((repo / "AGENTS.md").exists())
        self.assertEqual((repo / "AGENTS.md").read_text(), "old\n")

    def test_no_leftovers_line_in_a_clean_project(self):
        _, out = self.report(files={"Makefile": "check:\n\t@true\n"})
        self.assertNotIn("leftovers", out)

    def test_does_not_tell_anyone_to_commit(self):
        _, out = self.report(files={"Makefile": "check:\n\t@true\n"})
        self.assertNotIn("commit", out.lower())


if __name__ == "__main__":
    unittest.main()
