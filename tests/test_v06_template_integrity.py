"""v0.6 template-integrity checks.

These guard the cross-file contracts that the v0.6 review found drifting:
registry keys referenced by other files, command lists duplicated across the
CLI / init scripts / release workflow, the orientation block mirrored into
several agent files, and the constitution mirrored into the docs site.
"""

from __future__ import annotations

import re
from pathlib import Path

import pytest
import yaml

ROOT = Path(__file__).resolve().parents[1]
REGISTRY = ROOT / "templates" / "registry-template.yaml"
LURKERS = ROOT / ".specify" / "knowledge" / "architectural-lurkers.yaml"


def _read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def _registry() -> dict:
    return yaml.safe_load(REGISTRY.read_text(encoding="utf-8"))


def _has_path(data: dict, dotted: str) -> bool:
    node = data
    for part in dotted.split("."):
        if not isinstance(node, dict) or part not in node:
            return False
        node = node[part]
    return True


# --- Registry ---------------------------------------------------------------

V06_KEYS = [
    "review.per_task",
    "review.feature_review",
    "ui_specs.flow_fidelity",
    "ui_specs.visual_direction.brief_path",
    "ui_specs.visual_direction.tokens_path",
    "ui_specs.visual_direction.source",
    "ui_specs.visual_direction.impression",
    "ui_specs.visual_direction.anti_impression",
    "ui_specs.visual_review.enabled",
    "ui_specs.visual_review.base_url",
    "ui_specs.visual_review.start_command",
    "ui_specs.visual_review.viewports",
    "ui_specs.visual_review.max_iterations",
    "ui_specs.visual_review.token_lint",
    "ui_specs.visual_review.a11y_gate",
    "ui_specs.landscape_support",
    "code_patterns.dto_strategy",
    "code_patterns.mapping_approach",
    "code_patterns.shared_types_location",
    "code_patterns.validation_boundary",
    "frontend.state_architecture",
    "testing.approach",
]


def test_registry_template_is_valid_yaml() -> None:
    data = _registry()
    assert isinstance(data, dict)
    assert data["version"] >= 7


@pytest.mark.parametrize("key", V06_KEYS)
def test_registry_has_v06_key(key: str) -> None:
    assert _has_path(_registry(), key), f"registry-template.yaml is missing {key}"


def test_review_defaults_are_conservative() -> None:
    review = _registry()["review"]
    assert review["per_task"] == "light"
    assert review["feature_review"] == "required"


def test_every_lurker_field_exists_in_registry() -> None:
    """A lurker that writes a key the registry doesn't define is a silent bug."""
    lurkers = yaml.safe_load(LURKERS.read_text(encoding="utf-8"))
    registry = _registry()
    missing = []
    for pack_name, pack in lurkers["packs"].items():
        for bucket in ("must_decide", "can_defer"):
            for q in pack.get(bucket) or []:
                if not _has_path(registry, q["field"]):
                    missing.append(f"{pack_name}.{bucket}: {q['field']}")
    assert not missing, "lurker fields missing from registry-template.yaml:\n" + "\n".join(missing)


def test_lurker_defaults_are_among_options() -> None:
    lurkers = yaml.safe_load(LURKERS.read_text(encoding="utf-8"))
    bad = []
    for pack_name, pack in lurkers["packs"].items():
        for bucket in ("must_decide", "can_defer"):
            for q in pack.get(bucket) or []:
                if "options" in q and "default" in q and q["default"] not in q["options"]:
                    bad.append(f"{pack_name}: {q['field']}")
    assert not bad, f"defaults not in options: {bad}"


# --- Plan Phase 0.8 must write registry enums, not labels --------------------

def test_phase_08_uses_landscape_support_key() -> None:
    plan = _read("templates/commands/plan.md")
    assert "landscape_support" in plan
    assert not re.search(r"tablet_support, landscape\)", plan), "old `landscape` key still referenced"


# --- Command lists stay in sync ----------------------------------------------

def _cli_commands() -> list[str]:
    from specify_cli._config import ATOMIC_SPEC_COMMANDS  # type: ignore

    return list(ATOMIC_SPEC_COMMANDS)


def test_every_cli_command_has_a_template() -> None:
    for cmd in _cli_commands():
        assert (ROOT / "templates" / "commands" / f"{cmd}.md").is_file(), f"missing template for {cmd}"


@pytest.mark.parametrize("cmd", ["review", "inventory", "change"])
def test_v06_commands_registered(cmd: str) -> None:
    assert cmd in _cli_commands()
    assert re.search(rf"\b{cmd}\b", _read("init-project.sh"))
    assert f'"{cmd}"' in _read("init-project.ps1")


def test_init_scripts_match_cli_command_list() -> None:
    sh = _read("init-project.sh")
    m = re.search(r"for cmd in ([a-z\- ]+); do", sh)
    assert m, "command loop not found in init-project.sh"
    assert set(m.group(1).split()) == set(_cli_commands())
    ps = _read("init-project.ps1")
    m = re.search(r"\$commandFiles = @\(([^)]*)\)", ps)
    assert m, "command list not found in init-project.ps1"
    assert set(re.findall(r'"([a-z\-]+)"', m.group(1))) == set(_cli_commands())


# --- Orientation block is identical everywhere --------------------------------

def _orientation_block(text: str) -> tuple[str, str]:
    m = re.search(
        r"<!-- ATOMIC-SPEC-ORIENTATION:(v\d+):START -->(.*?)<!-- ATOMIC-SPEC-ORIENTATION:\1:END -->",
        text,
        re.S,
    )
    assert m, "orientation block not found"
    return m.group(1), m.group(2).strip()


def test_orientation_block_is_v3_and_mirrored() -> None:
    version, canonical = _orientation_block(_read("templates/agent-file-template.md"))
    assert version == "v3"
    for mirror in ("CLAUDE.md", "AGENTS.md"):
        v, block = _orientation_block(_read(mirror))
        assert v == version, f"{mirror} has orientation {v}, template has {version}"
        assert block == canonical, f"{mirror} orientation block differs from the template"


def test_orientation_has_no_stale_v041_target() -> None:
    _, block = _orientation_block(_read("templates/agent-file-template.md"))
    assert "targets v0.4.1" not in block


# --- Constitution mirror -------------------------------------------------------

@pytest.mark.parametrize(
    "marker",
    [
        "Exit-phase carve-outs (v0.6+)",
        "**Design Slice** (v0.6+)",
        "**Reuse Context** (v0.6+)",
        "**TDD Phase** (v0.6+)",
        "Data contracts and state architecture",
        "read-only reference",
    ],
)
def test_constitution_and_site_mirror_agree(marker: str) -> None:
    assert marker in _read("memory/constitution.md"), f"constitution missing: {marker}"
    assert marker in _read("site/src/content/docs/prime-directives.mdx"), f"site mirror missing: {marker}"


# --- Scripts have both shells ---------------------------------------------------

def test_every_bash_script_has_a_powershell_twin() -> None:
    bash = {p.stem for p in (ROOT / "scripts" / "bash").glob("*.sh")} - {"common"}
    ps = {p.stem for p in (ROOT / "scripts" / "powershell").glob("*.ps1")} - {"common"}
    assert not (bash - ps), f"bash scripts without a PowerShell twin: {sorted(bash - ps)}"


@pytest.mark.parametrize("name", ["check-review", "tdd-red-check", "register-task"])
def test_v06_scripts_exist(name: str) -> None:
    assert (ROOT / "scripts" / "bash" / f"{name}.sh").is_file()
    assert (ROOT / "scripts" / "powershell" / f"{name}.ps1").is_file()


def test_shell_scripts_use_lf_line_endings() -> None:
    crlf = [p.name for p in (ROOT / "scripts" / "bash").glob("*.sh") if b"\r\n" in p.read_bytes()]
    assert not crlf, f"CRLF line endings break bash: {crlf}"


# --- New templates and subagents -----------------------------------------------

@pytest.mark.parametrize(
    "rel",
    [
        "templates/design-brief-template.md",
        "templates/inventory-template.yaml",
        "templates/change-template.md",
        "templates/review-report-template.md",
        ".specify/subagents/design/visual-direction.md",
        ".specify/subagents/design/visual-reviewer.md",
    ],
)
def test_v06_files_exist(rel: str) -> None:
    assert (ROOT / rel).is_file(), rel


@pytest.mark.parametrize(
    "rel", [".specify/subagents/design/visual-direction.md", ".specify/subagents/design/visual-reviewer.md"]
)
def test_design_subagent_front_matter(rel: str) -> None:
    text = _read(rel)
    m = re.match(r"---\n(.*?)\n---\n", text, re.S)
    assert m, f"{rel} has no YAML front matter"
    meta = yaml.safe_load(m.group(1))
    for key in ("name", "description", "model"):
        assert meta.get(key), f"{rel} front matter missing {key}"


def test_inventory_template_is_valid_yaml() -> None:
    data = yaml.safe_load(_read("templates/inventory-template.yaml"))
    assert "entries" in data and "coverage" in data


def test_review_report_template_has_frozen_columns() -> None:
    assert "| # | Severity | Check | Evidence | Finding | Status |" in _read("templates/review-report-template.md")


def test_traceability_template_marks_v06_features() -> None:
    t = _read("templates/traceability-template.md")
    for section in ("## Reviews", "## Review Flags", "## Accepted Deviations"):
        assert section in t, section


def test_no_false_test_first_claim() -> None:
    text = _read("atomic-traceability-model.md")
    assert "The implementation template enforces test-first development" not in text


# --- UI Surface: whether a feature has a UI is per feature, not per project ---


def test_spec_template_has_ui_surface_header():
    assert "**UI Surface**: [yes | no]" in _read("templates/spec-template.md")


def test_specify_infers_ui_surface_from_description():
    text = _read("templates/commands/specify.md")
    assert "UI Surface (v0.6+" in text
    assert "Never default to `yes` just" in text
    assert "The UI Surface field is present in the header" in text


def test_plan_ui_feature_never_derived_from_project_platform_alone():
    text = _read("templates/commands/plan.md")
    assert "spec.md header `**UI Surface**: yes|no`" in text
    assert "The project's platform alone NEVER makes a feature a UI feature" in text
    assert "UI Feature = no (Step 1" in text
