#!/usr/bin/env python3
"""
Emberbell Chronicles — Automated Steam Readiness & Input Audit Script

Verifies:
  1. project.godot pixel-crisp filtering (`default_texture_filter=0`), 1920x1080 base viewport,
     and dual Keyboard + Joypad bindings for all core gameplay actions.
  2. Persistent docs/ 4-pack + STEAM_RELEASE_CHECKLIST.md + export_presets.cfg.template
     (with macOS Universal, Windows Desktop, Linux / Steam Deck presets and zero leaked secrets).
  3. Non-empty .glb models in godot_project/assets/models/ and sprites in godot_project/assets/sprites/.
  4. Optional LUDUS-HARNESS v6.2 HD2D Godot Gate (`hd2d_godot_gate.py`) if discoverable.

Prints a clean JSON scorecard to stdout and exits 0 if all required checks pass.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional


REQUIRED_ACTIONS = [
    "move_up",
    "move_down",
    "move_left",
    "move_right",
    "interact",
    "boost_up",
    "boost_down",
]

REQUIRED_DOCS = [
    "docs/PROJECT_SPEC.md",
    "docs/ASSET_MANIFEST.md",
    "docs/MILESTONES.md",
    "docs/PROGRESS_LOG.md",
    "docs/STEAM_RELEASE_CHECKLIST.md",
    "godot_project/export_presets.cfg.template",
]

REQUIRED_EXPORT_PRESETS = [
    "macOS Universal",
    "Windows Desktop",
    "Linux / Steam Deck",
]

SPRITE_EXTENSIONS = {".png", ".webp", ".jpg", ".jpeg", ".svg"}


def parse_input_blocks(proj_txt: str) -> Dict[str, str]:
    """Extract raw [input] action definitions from project.godot."""
    m = re.search(r"^\[input\]\s*$([\s\S]*?)(?=^\[[^\]]+\]\s*$|\Z)", proj_txt, re.MULTILINE)
    if not m:
        return {}
    section = m.group(1)
    blocks: Dict[str, str] = {}
    current_name: Optional[str] = None
    buf: List[str] = []
    for line in section.splitlines():
        header = re.match(r"^([A-Za-z0-9_]+)\s*=\s*\{", line)
        if header:
            if current_name is not None:
                blocks[current_name] = "\n".join(buf)
            current_name = header.group(1)
            buf = [line]
        elif current_name is not None:
            buf.append(line)
    if current_name is not None:
        blocks[current_name] = "\n".join(buf)
    return blocks


def discover_hd2d_gate(repo_root: Path, explicit_path: Optional[str]) -> Optional[Path]:
    candidates: List[Path] = []
    if explicit_path:
        candidates.append(Path(explicit_path))
    env_gate = os.environ.get("LUDUS_HD2D_GATE")
    if env_gate:
        candidates.append(Path(env_gate))
    # Sibling workspace convention (e.g. ../ludus-harness/design_v2/verifiers/hd2d_godot_gate.py)
    candidates.append(repo_root.parent / "ludus-harness" / "design_v2" / "verifiers" / "hd2d_godot_gate.py")
    for cand in candidates:
        if cand.is_file():
            return cand.resolve()
    return None


def run_audit(repo_root: Path, gate_script: Optional[str] = None, strict_gate: bool = False) -> Dict[str, Any]:
    godot_dir = repo_root / "godot_project"
    proj_file = godot_dir / "project.godot"

    issues: List[str] = []
    warnings: List[str] = []

    # 1. project.godot checks
    proj_checks: Dict[str, Any] = {
        "project_godot_exists": proj_file.is_file(),
        "default_texture_filter_nearest": False,
        "viewport_width_1920": False,
        "viewport_height_1080": False,
        "input_bindings": {},
    }

    if not proj_file.is_file():
        issues.append("MISSING_PROJECT_GODOT: godot_project/project.godot not found.")
    else:
        proj_txt = proj_file.read_text(encoding="utf-8", errors="ignore")
        proj_checks["default_texture_filter_nearest"] = bool(
            re.search(r"textures/canvas_textures/default_texture_filter\s*=\s*0\b", proj_txt)
        )
        proj_checks["viewport_width_1920"] = bool(
            re.search(r"window/size/viewport_width\s*=\s*1920\b", proj_txt)
        )
        proj_checks["viewport_height_1080"] = bool(
            re.search(r"window/size/viewport_height\s*=\s*1080\b", proj_txt)
        )

        if not proj_checks["default_texture_filter_nearest"]:
            issues.append("TEXTURE_FILTER_NOT_NEAREST: expected default_texture_filter=0 in project.godot.")
        if not proj_checks["viewport_width_1920"]:
            issues.append("VIEWPORT_WIDTH_MISMATCH: expected window/size/viewport_width=1920.")
        if not proj_checks["viewport_height_1080"]:
            issues.append("VIEWPORT_HEIGHT_MISMATCH: expected window/size/viewport_height=1080.")

        input_blocks = parse_input_blocks(proj_txt)
        for action in REQUIRED_ACTIONS:
            raw = input_blocks.get(action, "")
            has_kb = "InputEventKey" in raw
            has_joy = ("InputEventJoypadMotion" in raw) or ("InputEventJoypadButton" in raw)
            ok = has_kb and has_joy
            proj_checks["input_bindings"][action] = {
                "keyboard": has_kb,
                "joypad": has_joy,
                "ok": ok,
            }
            if not ok:
                issues.append(
                    f"INPUT_BINDING_INCOMPLETE:{action} (keyboard={has_kb}, joypad={has_joy})"
                )

    # 2. Required docs, export presets template, and pause menu check
    missing_files: List[str] = []
    for rel in REQUIRED_DOCS:
        p = repo_root / rel
        if not p.is_file() or p.stat().st_size == 0:
            missing_files.append(rel)
            issues.append(f"MISSING_OR_EMPTY_DOC: {rel}")

    presets_found: List[str] = []
    preset_file = repo_root / "godot_project" / "export_presets.cfg.template"
    if preset_file.is_file():
        preset_txt = preset_file.read_text(encoding="utf-8", errors="ignore")
        for preset_name in REQUIRED_EXPORT_PRESETS:
            if f'name="{preset_name}"' in preset_txt:
                presets_found.append(preset_name)
            else:
                issues.append(f"MISSING_EXPORT_PRESET: {preset_name}")
        if "/Users/" in preset_txt or "C:\\Users\\" in preset_txt:
            issues.append("EXPORT_TEMPLATE_LEAKS_LOCAL_PATH: remove personal filesystem paths.")

    pause_menu_file = godot_dir / "scripts" / "ui" / "steam_pause_menu.gd"
    has_pause_menu = pause_menu_file.is_file() and pause_menu_file.stat().st_size > 0
    if not has_pause_menu:
        warnings.append("MISSING_STEAM_PAUSE_MENU: godot_project/scripts/ui/steam_pause_menu.gd not found.")

    # 3. Model (.glb) & sprite non-empty asset checks
    models_dir = godot_dir / "assets" / "models"
    sprites_dir = godot_dir / "assets" / "sprites"

    glb_files = sorted(models_dir.rglob("*.glb")) if models_dir.is_dir() else []
    empty_glbs = [str(p.relative_to(repo_root)) for p in glb_files if p.stat().st_size == 0]
    if not glb_files:
        issues.append("NO_GLB_MODELS_FOUND: expected non-empty .glb models in godot_project/assets/models/.")
    for rel in empty_glbs:
        issues.append(f"EMPTY_GLB_MODEL: {rel}")

    sprite_files = (
        sorted(p for p in sprites_dir.rglob("*") if p.is_file() and p.suffix.lower() in SPRITE_EXTENSIONS)
        if sprites_dir.is_dir()
        else []
    )
    empty_sprites = [str(p.relative_to(repo_root)) for p in sprite_files if p.stat().st_size == 0]
    if not sprite_files:
        issues.append("NO_SPRITES_FOUND: expected non-empty sprites in godot_project/assets/sprites/.")
    for rel in empty_sprites:
        issues.append(f"EMPTY_SPRITE: {rel}")

    # 4. Run external LUDUS-HARNESS hd2d_godot_gate.py if present
    gate_result: Dict[str, Any] = {"executed": False}
    gate_path = discover_hd2d_gate(repo_root, gate_script)
    if gate_path is not None:
        cmd = [sys.executable, str(gate_path), "--project-root", str(repo_root)]
        if strict_gate:
            cmd.append("--strict")
        proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
        gate_result["executed"] = True
        gate_result["returncode"] = proc.returncode
        try:
            parsed = json.loads(proc.stdout)
            gate_result["hd2d_godot_ok"] = bool(parsed.get("hd2d_godot_ok", False))
            gate_result["issues"] = parsed.get("issues", [])
            gate_result["warnings"] = parsed.get("warnings", [])
            gate_result["glb_assets_count"] = parsed.get("glb_assets_count", 0)
            gate_result["gd_scripts_count"] = parsed.get("gd_scripts_count", 0)
            gate_result["shaders_count"] = parsed.get("shaders_count", 0)
            if not gate_result["hd2d_godot_ok"]:
                issues.append(f"HD2D_GODOT_GATE_FAILED: {gate_result['issues']}")
        except json.JSONDecodeError:
            gate_result["hd2d_godot_ok"] = proc.returncode == 0
            gate_result["raw_stdout"] = proc.stdout.strip()
            gate_result["raw_stderr"] = proc.stderr.strip()
            if proc.returncode != 0:
                issues.append("HD2D_GODOT_GATE_NONZERO_EXIT")

    return {
        "steam_ready": len(issues) == 0,
        "project_checks": proj_checks,
        "docs_and_release": {
            "required_count": len(REQUIRED_DOCS),
            "missing_files": missing_files,
            "export_presets_found": presets_found,
            "steam_pause_menu_present": has_pause_menu,
        },
        "assets": {
            "glb_models_count": len(glb_files),
            "glb_models": [p.name for p in glb_files],
            "empty_glbs": empty_glbs,
            "sprites_count": len(sprite_files),
            "sprites": [str(p.relative_to(sprites_dir)) for p in sprite_files],
            "empty_sprites": empty_sprites,
        },
        "hd2d_godot_gate": gate_result,
        "issues": issues,
        "warnings": warnings,
    }


def main() -> int:
    default_root = Path(__file__).resolve().parent.parent
    ap = argparse.ArgumentParser(description="Emberbell Chronicles — Steam Readiness & Input Audit")
    ap.add_argument("--project-root", default=str(default_root), help="Repository root directory")
    ap.add_argument("--gate-script", default=None, help="Optional path to hd2d_godot_gate.py")
    ap.add_argument("--strict", action="store_true", help="Pass --strict to hd2d_godot_gate.py")
    args = ap.parse_args()

    scorecard = run_audit(Path(args.project_root).resolve(), args.gate_script, args.strict)
    print(json.dumps(scorecard, indent=2, ensure_ascii=False))
    return 0 if scorecard["steam_ready"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
