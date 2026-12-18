# Emberbell Chronicles · 《烬钟旅人》

> An original **HD-2D Oriental Glimmer-Fantasy Turn-Based JRPG** built with **Godot 4.8**, **Blender 5.1**, and **LUDUS-HARNESS v6.2**, targeting **Steam (macOS Universal, Windows, Linux / Steam Deck)**.

---

## Story & Party

When the millennial golden bell of **Mistbell Town** (*Emberbell*) shatters, the mountain spirit loses control and awakens as the **Shattered Bell Mountain Spirit**. Four travelers set out across lantern-lit flagstone plazas, misty arched bridges, and ancient firefly trails to gather the embers and reforge the heart of the bell:

| Hero | Role | Weapon / Elements | Specialty |
|---|---|---|---|
| **Lin Jin (林烬)** | Bellblade / 守钟剑士 | Sword · Fire | High-speed shield breaking & multi-hit slashes |
| **Su Li (苏璃)** | Lantern Mage / 提灯术师 | Staff · Frost / Lightning | Elemental burst & area magic |
| **Xuan Tie (玄铁)** | Bridge Lancer / 断桥枪卫 | Spear · Wind | Frontline guard & twin-hit shield pierce |
| **A-Yin (阿音)** | Bell Maiden / 聆钟巫女 | Bell · Light | Party healing, Sanctuary buffs & BP support |

---

## Key Features

- **True-3D Matte Pixel Diorama (HD-2D)**
  - Modular `.glb` architecture (`Teahouse Inn`, `Arched Stone Bridge`, `Mistbell Clocktower`, `Boss Sanctum`) exported from Blender 5.1 with crisp nearest-neighbor pixel textures (`default_texture_filter=0`) and matte roughness (`>= 0.95`) to eliminate plastic sheen.
  - 3D tree trunks with **128 curved bowl-shaped alpha-scissor pixel leaf cards** (`Pine` & `Autumn Maple`) — zero clay-sphere canopies.
  - Fixed `-29°` telephoto diorama camera (`FOV = 24.5°`) with **Tilt-Shift Bokeh Depth of Field**, smooth `0.45s` Teahouse roof dissolve, and warm golden behind-wall character silhouette rim (`occluded_silhouette.gdshader`).
- **Break & Boost Tactical Combat**
  - Dual-rail turn order timeline, hidden `?` weakness discovery, 3-tier **BP Boost** (`E` / `Q` or `RB` / `LB`), Shield Break hitstop with **36 physical 3D glowing crystal shards**, `2x` stun damage multiplier, dynamic battle focus rack / camera orbit, and Phase-2 Boss awakening.
- **Procedural Foley & Adaptive Audio Synth**
  - Surface-differentiated footsteps (`stone`, `wood`, `grass`, `water`) with anti-repetition pitch jitter, ascending 3-tier BP bell chimes, break shatter SFX, and automatic BGM ducking.
- **Steam & Steam Deck Ready UX**
  - Anchor-locked Octopath-style **Steam Pause & Settings Overlay** (`steam_pause_menu.gd`) with `ESC` / `Start` toggle, `user://emberbell_save_0.json` Save/Load, Master Volume (`0%–100%`), Mute, Reduced Motion accessibility toggle, and live `简体中文 / English` switching.

---

## Architecture

```text
emberbell-chronicles/
├── ART_BIBLE.json                         # HD-2D 60-30-10 palette & lighting rig lock
├── SPACE_TIME_LOCK.json                   # Scene scale & diorama spatial lock
├── docs/
│   ├── PROJECT_SPEC.md                    # Core game design & HD-2D visual laws
│   ├── ASSET_MANIFEST.md                  # 3D GLB & 2D pixel sprite inventory
│   ├── MILESTONES.md                      # M0–M3 commercial roadmap
│   ├── PROGRESS_LOG.md                    # Engineering & visual audit changelog
│   └── STEAM_RELEASE_CHECKLIST.md         # Steamworks depots, Deck QA, Cloud Save & Achievements
├── scripts/
│   └── verify_steam_readiness.py          # Automated Steam input, asset & HD-2D gate audit
└── godot_project/
    ├── project.godot                      # Godot 4.8 (Forward Plus, 1920x1080, nearest filter)
    ├── export_presets.cfg.template        # macOS Universal, Windows x64, Linux/Steam Deck presets
    ├── scenes/Main.tscn                   # Entry scene & capture driver
    ├── shaders/                           # HD-2D water, boost aura, behind-wall silhouette rim
    ├── assets/
    │   ├── models/                        # Blender 5.1 matte pixel-textured .glb assets
    │   ├── sprites/                       # 4-hero party & Boss pixel sprites
    │   └── textures/                      # Nearest-neighbor pixel surface tiles
    └── scripts/
        ├── core/                          # GameState, AudioSynth, HD2DCameraRig, SceneHelpers, Main
        ├── world/                         # MistbellTownScene (diorama exploration)
        ├── battle/                        # BossSanctumBattleScene (Break & Boost combat)
        └── ui/                            # SteamPauseMenu (Gamepad + Keyboard settings overlay)
```

---

## Controls (Keyboard & Steam Deck / Gamepad)

| Action | Keyboard | Gamepad / Steam Deck |
|---|---|---|
| Move / Navigate Menu | `W A S D` or Arrow Keys | Left Stick / D-Pad |
| Interact / Confirm | `E` or `Enter` | `A` (`South`) |
| Cancel / Back | `ESC` | `B` (`East`) |
| BP Boost Up / Down | `E` / `Q` | `RB` / `LB` |
| Pause & Settings Overlay | `ESC` | `Start` (`Menu`) |
| Quick Save (`user://`) | `F5` | System Menu → Save Progress |
| Toggle Language (ZH/EN) | `L` | System Menu → Language |
| Mute Toggle | `M` | System Menu → Mute Audio |
| Jump to Boss Sanctum (Dev) | `F2` | Walk north to Jade Shrine Portal |

---

## Quickstart (Godot 4.8)

### Launch the Game
```bash
godot --path godot_project
```

### Run Automated Visual Capture Showcase
```bash
godot --path godot_project -- --capture-demo --tag=dev
```

### Run Automated Steam Readiness & Input Audit
```bash
python3 scripts/verify_steam_readiness.py
```

---

## Steam Deck & Commercial Roadmap

- [x] **M0 · Harness v6.2 & Tooling Foundation** — Godot 4.8 + Blender 5.1 asset foundry + HD-2D verification gate.
- [x] **M1 · Vertical Slice MVP** — Mistbell Town diorama, 4-member party, Shattered Bell Mountain Spirit Boss Battle (Break & Boost), 7/7 triangulation audit pass.
- [ ] **M2 · Steam Demo & Controller Polish (In Progress)** — Steam Deck Pause/Settings overlay, multi-platform export presets, Chapter 1 expansion, `1280×800` readability & gamepad audit.
- [ ] **M3 · Full Commercial Steam Release** — 4 Chapters, 8+ Bosses, `GodotSteam` Cloud Saves & Achievements, Steam Deck Verified certification.

See [`docs/STEAM_RELEASE_CHECKLIST.md`](docs/STEAM_RELEASE_CHECKLIST.md) for Steamworks Depot setup, Cloud Save paths, and release build commands.
