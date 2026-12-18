# Steam Release & Steam Deck Shipping Checklist (`STEAM_RELEASE_CHECKLIST.md`)

> **Title**: *Emberbell Chronicles* (《烬钟旅人》)  
> **Engine**: Godot 4.8 (`Forward Plus` Desktop / Steam Deck)  
> **Target Platforms**: macOS Universal (`arm64` + `x86_64`), Windows Desktop (`x86_64`), Linux / Steam Deck (`x86_64`)

---

## 1. Steamworks Depot & Branch Layout

Configure the Steamworks App Admin with one AppID (`APP_ID`, placeholder `480` during Spacewar SDK smoke tests) and three platform-scoped depots:

| Depot ID | Platform | Arch | Local Build Root | Executable Launch Path |
|---|---|---|---|---|
| `<APP_ID + 1>` | Windows | `x86_64` | `dist/windows/` | `EmberbellChronicles.exe` |
| `<APP_ID + 2>` | macOS | Universal (`arm64` + `x86_64`) | `dist/macos/` | `EmberbellChronicles.app/Contents/MacOS/EmberbellChronicles` |
| `<APP_ID + 3>` | Linux / SteamOS (Steam Deck) | `x86_64` | `dist/linux/` | `EmberbellChronicles.x86_64` |

### Release Branches
- `default`: Public Steam store build (locked until QA sign-off).
- `steamdeck-qa`: Password-protected internal branch for Steam Deck OLED / LCD verification.
- `demo`: Public Steam Next Fest / Chapter 1 vertical slice branch.

### `steamcmd` Build Upload Pipeline
1. Place depot VDF scripts (`app_build.vdf`, `depot_win.vdf`, `depot_mac.vdf`, `depot_linux.vdf`) in a private release workspace (never commit Steamworks credentials or guard tokens).
2. Set `ContentRoot` to `dist/` and `FileExclusion` to `*.pdb`, `*.import~`, `*.DS_Store`, `audit/*`.
3. Upload via `steamcmd +login <STEAM_BUILDER_ACCOUNT> +run_app_build app_build.vdf +quit`.

---

## 2. Steam Deck (`1280×800`) Readability & Gamepad Audit

All UI panels and camera framing must pass Steam Deck **Verified** criteria at native `1280×800` (`16:10`, scaled from `1920×1080` reference via `canvas_items` + `expand`):

- [ ] **Typography Legibility**: Minimum font size `>= 17px` in `1920×1080` reference (`>= 12px` physical on 7-inch `1280×800` OLED/LCD screen) with high-contrast dark outlines on all HUD labels and `SteamPauseMenu` rows.
- [ ] **Safe Area & Aspect Handling**: Zero HUD clipping or overlap at both `1920×1080` (`16:9`) and `1280×800` (`16:10`). Every HUD widget uses explicit `Control.PRESET_*` anchors.
- [ ] **100% Controller-Only Flow**: Start screen → Mistbell Town exploration → NPC/Shrine interaction → Boss Sanctum Break & Boost battle → `SteamPauseMenu` (Save, Volume, Mute, Reduced Motion, ZH/EN, Return to Town, Quit) playable without touching keyboard or mouse.
- [ ] **Gamepad Input Map**:
  - Left Stick / D-Pad: `move_up`, `move_down`, `move_left`, `move_right` & menu navigation
  - `A` (`JOY_BUTTON_A` / index `0`): `interact` & confirm
  - `B` (`JOY_BUTTON_B` / index `1`): Cancel / close pause menu
  - `RB` (`JOY_BUTTON_RIGHT_SHOULDER` / index `10`): `boost_up`
  - `LB` (`JOY_BUTTON_LEFT_SHOULDER` / index `9`): `boost_down`
  - `Start` / `Menu` (`JOY_BUTTON_START`): Toggle `SteamPauseMenu`
- [ ] **Accessibility & Comfort**:
  - `Reduced Motion` toggle in `SteamPauseMenu` dampens camera shake / rapid flash intensity.
  - Instant `简体中文 / English` toggle updates live UI without restart.
  - Master Volume slider (`0%–100%`) + Mute toggle immediately update Godot `Master` audio bus.
- [ ] **Performance & Thermal Budget**: Sustained `60 FPS` (or locked `40 Hz` / `40 FPS` quiet profile) at `1280×800` on Steam Deck APU (`Forward Plus`, MSAA 2x, tilt-shift Bokeh DoF).

---

## 3. Steam Cloud Save (`user://emberbell_save_0.json`)

The runtime persists player state in JSON at `user://emberbell_save_0.json` (handled by `GameState.save_game()` / `GameState.load_game()`).

### Per-OS Save Paths (Auto-Cloud Root Overrides)
| Platform | Steam Cloud Root | Subdirectory | Pattern |
|---|---|---|---|
| Windows | `WinAppDataRoaming` | `Godot/app_userdata/Emberbell Chronicles` | `emberbell_save_*.json` |
| macOS | `MacAppSupport` | `Godot/app_userdata/Emberbell Chronicles` | `emberbell_save_*.json` |
| Linux / Steam Deck | `LinuxXdgDataHome` | `godot/app_userdata/Emberbell Chronicles` | `emberbell_save_*.json` |

### Cloud Save QA Checks
- [ ] Quota set to `10 MB` per user, `10` files max (supports multi-slot expansion `emberbell_save_0..9.json`).
- [ ] Atomic write & JSON schema version guard prevent corruption if Steam Deck sleeps mid-save.
- [ ] Verify cross-OS sync (macOS -> Steam Deck -> Windows) preserves `locale`, `boss_defeated`, `player_pos`, and party `hp`/`sp`.

---

## 4. Steam Achievements Blueprint (`GodotSteam` Integration)

| API Name | Display Name (EN / 中文) | Trigger Condition |
|---|---|---|
| `ACH_MISTBELL_ARRIVAL` | *Lanterns of Mistbell* / 雾钟初灯 | Enter Mistbell Town Plaza and begin the journey |
| `ACH_INN_SHELTER` | *Beneath the Teahouse Eaves* / 茶屋栖霞 | Step inside the Mistbell Teahouse Inn (triggers roof dissolve) |
| `ACH_FIRST_WEAKNESS` | *Resonant Insight* / 识破钟隙 | Reveal a hidden `?` weakness on an enemy |
| `ACH_MAX_BOOST` | *Threefold Ember* / 三重余烬 | Unleash a Level-3 BP Boost attack |
| `ACH_SHIELD_SHATTER` | *Shattered Resonance* / 破盾鸣钟 | Break an enemy's Shield gauge to trigger 2x Stun |
| `ACH_SANCTUM_VICTOR` | *Quieting the Mountain* / 镇岳重鸣 | Defeat the Shattered Bell Mountain Spirit |
| `ACH_FLAWLESS_SANCTUM` | *Unbroken Bell* / 完钟无缺 | Defeat the Shattered Bell Mountain Spirit with all 4 heroes standing |
| `ACH_ALL_WEAKNESSES` | *Master of Four Chimes* / 四律通明 | Reveal all 4 Boss weaknesses (`sword`, `spear`, `frost`, `light`) in one battle |
| `ACH_CHRONICLE_KEEPER` | *Keeper of the Ledger* / 旅途铭记 | Save progress via the System Menu or Shrine |
| `ACH_POLYGLOT_TRAVELER` | *Two Tongues of the Bell* / 双语行者 | Switch display language between 中文 and English |

---

## 5. Build & Pre-Flight Verification Commands

### Step 1: Run Automated Steam Readiness & HD-2D Gate
```bash
python3 scripts/verify_steam_readiness.py
```
Confirm exit code `0` and `"steam_ready": true` in the JSON scorecard.

### Step 2: Prepare Local Export Presets (Git-Ignored)
```bash
cp godot_project/export_presets.cfg.template godot_project/export_presets.cfg
```
*(Optional for macOS release builds: configure Apple Developer ID notarization locally in `export_presets.cfg` or via CI secrets — never commit `export_presets.cfg`.)*

### Step 3: Headless Release Builds (Godot 4.8)
```bash
mkdir -p dist/macos dist/windows dist/linux

# macOS Universal (arm64 + x86_64)
godot --headless --path godot_project --export-release "macOS Universal" ../dist/macos/EmberbellChronicles.app

# Windows Desktop (x86_64)
godot --headless --path godot_project --export-release "Windows Desktop" ../dist/windows/EmberbellChronicles.exe

# Linux / Steam Deck (x86_64)
godot --headless --path godot_project --export-release "Linux / Steam Deck" ../dist/linux/EmberbellChronicles.x86_64
```

### Step 4: Live Visual Capture Smoke Test
```bash
godot --path godot_project -- --capture-demo --tag=rc1
```
Verify freshly rendered screenshots in `audit/` pass visual inspection before uploading to Steamworks.
