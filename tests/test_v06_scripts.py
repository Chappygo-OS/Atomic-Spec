"""Behavior tests for the v0.6 gate scripts (bash).

Each test builds a tiny fixture repo in tmp_path and runs the real script.
The PowerShell twins are covered by the maintainer's cross-shell harness;
these tests pin the bash contract so regressions show up in plain pytest.
Skipped when bash or git is unavailable.
"""

from __future__ import annotations

import os
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
BASH_DIR = ROOT / "scripts" / "bash"

BASH = shutil.which("bash")
GIT = shutil.which("git")
pytestmark = pytest.mark.skipif(not (BASH and GIT), reason="bash and git required")

FEATURE = "specs/001-demo"

TRACEABILITY = """# Traceability Matrix: demo

## Requirement Coverage

| User Story | Priority | Requirement ID | Covered By Tasks | Status |
| ---------- | -------- | -------------- | ---------------- | ------ |
| US1 | P1 | FR-001 | T-001 | Done |

## Lifecycle Ledger (v0.3+)

| Task  | State | Authored end | Implementation end | Verify | Last touch |
|-------|-------|--------------|--------------------|--------|------------|
| T-001 | done  | x            | y                  | light  | z          |

## Reviews

| Date | Kind | Report path | Result | Open CRITICAL |
|------|------|-------------|--------|---------------|

## Review Flags

## Accepted Deviations
"""

INDEX = """# Feature Dashboard: demo

**Phase**: {phase}

## Appended Tasks (v0.6+)

| ID | Kind | Requirement | Description | Status |
|----|------|-------------|-------------|--------|
"""


def _run(cwd: Path, script: str, *args: str) -> subprocess.CompletedProcess[str]:
    env = {**os.environ, "ATOMIC_SPEC_NO_INJECT": "1", "ATOMICSPEC_PROVIDER": "claude"}
    return subprocess.run(
        [BASH, str(BASH_DIR / f"{script}.sh"), *args],  # type: ignore[list-item]
        cwd=cwd,
        env=env,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=120,
    )


@pytest.fixture()
def repo(tmp_path: Path) -> Path:
    subprocess.run([GIT, "init", "-q", "-b", "main", "."], cwd=tmp_path, check=True)  # type: ignore[list-item]
    feature = tmp_path / FEATURE
    (feature / "tasks").mkdir(parents=True)
    (feature / "reviews").mkdir()
    (tmp_path / "specs" / "_defaults").mkdir(parents=True)
    (tmp_path / "specs" / "_defaults" / "registry.yaml").write_text(
        "review:\n  per_task: light\n  feature_review: required\n", encoding="utf-8"
    )
    (feature / "traceability.md").write_text(TRACEABILITY, encoding="utf-8")
    (feature / "index.md").write_text(INDEX.format(phase="Complete"), encoding="utf-8")
    return tmp_path


def _report(repo: Path, kind: str, ts: str, *rows: tuple[str, str]) -> None:
    lines = [
        "# Review report",
        "",
        f"**Kind**: {kind}",
        "",
        "| # | Severity | Check | Evidence | Finding | Status |",
        "|---|----------|-------|----------|---------|--------|",
    ]
    lines += [f"| {i} | {sev} | Coherence | `src/a.ts:1` | finding | {status} |" for i, (sev, status) in enumerate(rows, 1)]
    (repo / FEATURE / "reviews" / f"{kind}-{ts}.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


# --- check-review -------------------------------------------------------------

def test_check_review_passes_when_criticals_resolved(repo: Path) -> None:
    _report(repo, "conformance", "2026-12-02T10-00-00Z", ("CRITICAL", "DISMISSED"), ("WARNING", "OPEN"))
    assert _run(repo, "check-review", "--feature-dir", FEATURE).returncode == 0


def test_check_review_blocks_open_critical(repo: Path) -> None:
    _report(repo, "conformance", "2026-12-02T10-00-00Z", ("CRITICAL", "OPEN"))
    assert _run(repo, "check-review", "--feature-dir", FEATURE).returncode == 1


def test_check_review_fix_task_still_unresolved(repo: Path) -> None:
    _report(repo, "conformance", "2026-12-02T10-00-00Z", ("CRITICAL", "FIX-TASK T-101"))
    assert _run(repo, "check-review", "--feature-dir", FEATURE).returncode == 1


def test_check_review_latest_report_wins(repo: Path) -> None:
    _report(repo, "conformance", "2026-12-01T10-00-00Z", ("CRITICAL", "OPEN"))
    _report(repo, "conformance", "2026-12-02T10-00-00Z", ("CRITICAL", "REGISTRY-UPDATED"))
    assert _run(repo, "check-review", "--feature-dir", FEATURE).returncode == 0


def test_check_review_requires_a_report(repo: Path) -> None:
    assert _run(repo, "check-review", "--feature-dir", FEATURE).returncode == 3


def test_check_review_skips_legacy_features(repo: Path) -> None:
    trace = repo / FEATURE / "traceability.md"
    trace.write_text(TRACEABILITY.replace("## Reviews\n", ""), encoding="utf-8")
    _report(repo, "conformance", "2026-12-02T10-00-00Z", ("CRITICAL", "OPEN"))
    assert _run(repo, "check-review", "--feature-dir", FEATURE).returncode == 0


def test_check_review_hook_only_blocks_complete_features(repo: Path) -> None:
    _report(repo, "conformance", "2026-12-02T10-00-00Z", ("CRITICAL", "OPEN"))
    assert _run(repo, "check-review", "--feature-dir", FEATURE, "--hook").returncode == 2
    (repo / FEATURE / "index.md").write_text(INDEX.format(phase="Implementing"), encoding="utf-8")
    assert _run(repo, "check-review", "--feature-dir", FEATURE, "--hook").returncode == 0


def test_check_review_advisory_never_blocks(repo: Path) -> None:
    (repo / "specs/_defaults/registry.yaml").write_text("review:\n  feature_review: advisory\n", encoding="utf-8")
    _report(repo, "conformance", "2026-12-02T10-00-00Z", ("CRITICAL", "OPEN"))
    assert _run(repo, "check-review", "--feature-dir", FEATURE).returncode == 0


# --- tdd-red-check --------------------------------------------------------------

def _task(repo: Path, command: str) -> Path:
    path = repo / FEATURE / "tasks" / "T-010-red-login.md"
    path.write_text(
        "# Task: T-010 - red login\n\n## Embedded Context\n\nctx\n\n## Verification\n\n"
        f"**TDD Phase**: red\n**Command**: `{command}`\n\n## 📝 Completion Log\n\n- [ ] Tests written\n",
        encoding="utf-8",
    )
    return path


def test_tdd_red_check_proves_red_and_writes_evidence(repo: Path) -> None:
    task = _task(repo, "echo 'FAIL test_login (AssertionError)' && exit 1")
    result = _run(repo, "tdd-red-check", str(task))
    assert result.returncode == 0, result.stderr
    assert "### RED evidence" in task.read_text(encoding="utf-8")


def test_tdd_red_check_rejects_passing_test(repo: Path) -> None:
    task = _task(repo, "echo ok")
    assert _run(repo, "tdd-red-check", str(task)).returncode == 1
    assert "### RED evidence" not in task.read_text(encoding="utf-8")


def test_tdd_red_check_missing_command_is_not_red(repo: Path) -> None:
    task = _task(repo, "definitely-not-a-real-command-xyz")
    assert _run(repo, "tdd-red-check", str(task)).returncode == 2
    assert "### RED evidence" not in task.read_text(encoding="utf-8")


def test_tdd_red_check_failure_without_named_test_is_inconclusive(repo: Path) -> None:
    task = _task(repo, "exit 1")
    assert _run(repo, "tdd-red-check", str(task)).returncode == 2


def test_tdd_red_check_named_failure_with_file_not_found_is_red(repo: Path) -> None:
    # A runtime error inside a named failing test is a genuine red; the
    # "No such file" text must not be mistaken for a missing command.
    task = _task(
        repo,
        "echo 'FAILED tests/test_x.py::test_load - FileNotFoundError: No such file or directory' && exit 1",
    )
    result = _run(repo, "tdd-red-check", str(task))
    assert result.returncode == 0, result.stderr
    assert "### RED evidence" in task.read_text(encoding="utf-8")


def test_tdd_red_check_import_error_without_named_failure_suggests_stub(repo: Path) -> None:
    task = _task(repo, "echo \"E   ModuleNotFoundError: No module named 'app.login'\" && exit 1")
    result = _run(repo, "tdd-red-check", str(task))
    assert result.returncode == 2
    assert "stub" in result.stderr
    assert "### RED evidence" not in task.read_text(encoding="utf-8")


def test_tdd_red_check_preserves_crlf_line_endings(repo: Path) -> None:
    task = _task(repo, "echo 'FAIL test_login (AssertionError)' && exit 1")
    text = task.read_text(encoding="utf-8") + "\n## Notes\n\nlater\n"
    task.write_bytes(text.replace("\n", "\r\n").encode("utf-8"))
    result = _run(repo, "tdd-red-check", str(task))
    assert result.returncode == 0, result.stderr
    data = task.read_bytes()
    assert b"### RED evidence" in data
    assert data.count(b"\n") == data.count(b"\r\n"), "bare LF introduced into a CRLF file"
    # The evidence block is separated from the next heading by a blank line.
    assert b"```\r\n\r\n## Notes" in data


# --- register-task ----------------------------------------------------------------

def test_register_task_reserves_review_range(repo: Path) -> None:
    result = _run(repo, "register-task", "--reserve", "--feature-dir", FEATURE, "--range", "review", "--slug", "fix-dto")
    assert result.returncode == 0, result.stderr
    assert "T-100-converge-fix-dto.md" in result.stdout


def test_register_task_sequential_reserves_get_distinct_ids(repo: Path) -> None:
    args = ("--reserve", "--feature-dir", FEATURE, "--range", "change", "--slug", "fix")
    first = _run(repo, "register-task", *args)
    second = _run(repo, "register-task", *args)
    assert first.returncode == 0, first.stderr
    assert second.returncode == 0, second.stderr
    p1, p2 = first.stdout.strip(), second.stdout.strip()
    assert p1 != p2
    assert p1.endswith("T-200-change-fix.md") and p2.endswith("T-201-change-fix.md")
    # The reservation is claimed by an empty placeholder; the lock is released.
    assert (repo / p1).is_file() and (repo / p1).stat().st_size == 0
    assert not (repo / FEATURE / "tasks" / ".register-task.lock").exists()


def test_register_task_commit_rejects_empty_placeholder(repo: Path) -> None:
    reserved = _run(repo, "register-task", "--reserve", "--feature-dir", FEATURE, "--range", "review", "--slug", "x")
    path = reserved.stdout.strip()
    result = _run(repo, "register-task", "--commit", path, "--title", "X", "--requirement", "FR-001")
    assert result.returncode == 4
    assert "placeholder" in result.stderr


# --- check-traceability ---------------------------------------------------------

def _spaced_files(repo: Path, listed: bool) -> None:
    (repo / "src" / "my dir").mkdir(parents=True)
    (repo / "src" / "my dir" / "a b.ts").write_text("a\n", encoding="utf-8")
    trace = repo / FEATURE / "traceability.md"
    row = "| src/my dir/a b.ts | T-001 | FR-001 |\n" if listed else ""
    trace.write_text(
        trace.read_text(encoding="utf-8") + "\n## Files\n\n| File | Task | FR |\n| ---- | ---- | -- |\n" + row,
        encoding="utf-8",
    )


def test_check_traceability_spaced_path_listed_is_mapped(repo: Path) -> None:
    _spaced_files(repo, listed=True)
    result = _run(repo, "check-traceability", "--json", "--feature-dir", FEATURE)
    assert result.returncode == 0, result.stdout + result.stderr
    assert '"orphans":[]' in result.stdout


def test_check_traceability_spaced_path_unlisted_is_orphan(repo: Path) -> None:
    _spaced_files(repo, listed=False)
    result = _run(repo, "check-traceability", "--json", "--feature-dir", FEATURE)
    assert result.returncode == 1, result.stdout + result.stderr
    assert '"orphans":["src/my dir/a b.ts"]' in result.stdout


def test_register_task_commit_requires_embedded_context(repo: Path) -> None:
    path = repo / FEATURE / "tasks" / "T-100-converge-fix-dto.md"
    path.write_text("# Task: T-100\n\nno context here\n", encoding="utf-8")
    result = _run(repo, "register-task", "--commit", str(path), "--title", "Fix DTO", "--requirement", "FR-001")
    assert result.returncode == 4
