# Progress Log (`PROGRESS_LOG.md`)

## 2026-12-18 — Milestone 0 & Milestone 1 Kickoff
- Locked Engine: **Godot 4.8 (`Forward Plus`) + Blender 5.1.2**.
- Locked Original IP: **《烬钟旅人 / Emberbell Chronicles》**.
- Built `LUDUS-HARNESS v6.2` Track D (`hd2d_3d_pixel_diorama`), `jrpg_hd2d` cartridge, `blender_hd2d_asset_foundry.py`, and `hd2d_godot_gate.py` (`HD2D-GODOT-V62-01`).
- Generated modular true-3D matte pixel-textured `.glb` assets via headless Blender 5.1 (`hd2d_teahouse_inn.glb`, `hd2d_stone_bridge.glb`, `hd2d_bell_tower.glb`, `hd2d_tree_pine.glb`, `hd2d_tree_maple.glb`, `hd2d_boss_sanctum.glb`).

## 2026-12-18 — Milestone 1 Round 1 → Round 2 Closed-Loop Triangulation (`5/7` → `7/7` PASS)
### Round 1 Live Godot 4.8 Capture & Books/Harness Findings
- Live renders: `audit/godot_r1_mistbell_town.png`, `audit/godot_r1_boss_break.png`.
- Strict 7-pillar audit (`audit/V62_TRIANGULATION_REPORT_R1.md`): `5/7` PASS (`HD2D-GODOT-V62-01` passed on first run!).
- Identified 5 real defects via automated audit + visual inspection:
  1. `NORTH_STAR_EXPOSURE_DRIFT` (`live=110.24` vs `ref=79.96`): town directional sunlight too bright relative to warm dusk lantern North-Star.
  2. Enclosed `#FF00FF` pink pockets inside Boss *Shattered Bell Spirit* and *Xuan Tie* armpits (exterior flood-fill missed enclosed holes).
  3. Chunky `64×64` sanctum stone floor texture in Boss arena.
  4. Unanchored HUD labels drifting toward center at `1920×1080` Steam desktop resolution, plus oversized (`4m`) town heroes bunching up on spawn.
  5. False JS living-character kit warning in `ludus_v6_triangulation_audit.py` when auditing a Godot 4 project.

### Round 2 Universal Harness Upgrades & Game Polish
- Upgraded `cel_spritesheet_slicer.py` with universal interior pure-magenta hole punching (`0` pink pixels across all 5 sprites).
- Upgraded `blender_hd2d_asset_foundry.py` `px_sanctum_floor` to crisp `256×256` concentric rune stone masonry.
- Upgraded `ludus_v6_triangulation_audit.py` with Godot `Sprite3D`/`Skeleton2D` living-motion recognition and dynamic pillar counting.
- Tuned Mistbell Town dusk golden-hour lighting (`sun=0.74`, `ambient=0.40`, `exposure=0.88`), calibrated miniature diorama hero scale (`pixel_size=0.0096`) and `1.55m` party follow-train stagger, and anchor-locked all 4-corner Octopath RPG HUD panels (`Control.PRESET_*`).
- **Round 2 Verification**:
  - Live captures: `audit/godot_r2_mistbell_town.png`, `audit/godot_r2_boss_break.png`.
  - Strict 7-pillar audit (`audit/V62_TRIANGULATION_REPORT_R2.md`): **`7/7` PILLARS PASS · `0` ISSUES · `0` WARNINGS**.

## 2026-12-18 — Milestone 2 Parallel Tracks + Round 3 → Round 4 Deep Self-Reflection (`7/7` Strict PASS)
### Parallel Track Integration (Round 3)
- **Track 1 (Living Animation Foundry)**: Built `LUDUS-HARNESS v6.3` `hd2d_spriteframes_foundry.py` & `HD2DAnimatedActor`; upgraded all 4 heroes + Boss to 6-animation (`idle/walk/attack/cast/hurt/victory`) native Godot 4 `.tres` `SpriteFrames` (`0.50px` foot stability, `0` clips).
- **Track 2 (Firefly Trail, Narrative & Economy)**: Built playable overworld `FireflyTrailScene` (lantern-lit forest path, stone bridge, 30 bobbing 3D fireflies, 2 roaming enemies with Millington perception + `0.55s` `!` telegraph, Treasure Chest & Lore Stele), `RPGDialogueShopUI` (Teahouse Inn Rest & 4-item Machinations shop + Chapter 1 Quest Banner), and `RPGData`.
- **Track 3 (Steam Shipping & Controller UX)**: Built `SteamPauseMenu` (ESC / Gamepad Start, volume/mute/reduced-motion/ZH-EN/save), `export_presets.cfg.template` (macOS Universal, Windows x64, Linux/Steam Deck, Web HTML5), `docs/STEAM_RELEASE_CHECKLIST.md`, `scripts/verify_steam_readiness.py`, and independent GitHub repo `CodeEagle/emberbell-chronicles`.

### Round 3 Self-Reflection → Round 4 Fixes
1. **Texel-Density Clash Caught & Codified (`HD2D-TEXEL-01`)**: Visual review exposed `32×32`/`64×64` procedural NPCs & field enemies clashing with `256px` heroes. Codified `HD2D-TEXEL-01` in `hd2d_godot_gate.py`, generated matching 32-bit pixel cast art (`Innkeeper Mei`, `Elder Shen`, `Moss Lantern Wisp`, `Ancient Stone Sentinel`), animated all 4 via `hd2d_spriteframes_foundry.py`, and removed procedural stand-ins.
2. **Framing & Porch Staging**: Moved foreground bokeh trees outward (`-8.9` / `+8.5`) and positioned Innkeeper Mei onto the open lantern-lit porch (`(3.8, 0.0, 0.78)`) for zero silhouette occlusion.
3. **Gurney Highlight Restraint**: Toned down Firefly Trail Lore Stele emission (`2.4 → 0.85`), shifted Stele clear of Xuan Tie's spear, and sculpted dark-iron bands + arched lid onto the Treasure Chest.
4. **Runtime Hygiene**: Fixed `Sprite3D` → `SpriteBase3D` cast in `firefly_trail.gd` for `0` runtime errors across all 3 zones.
- **Round 4 Verification**:
  - Live captures: `audit/godot_r4_mistbell_town.png`, `audit/godot_r4_firefly_trail.png`, `audit/godot_r4_boss_break.png`.
  - Strict 7-pillar audit (`audit/V63_TRIANGULATION_REPORT_R4.md`): **`7/7` PASS · `0` issues · `0` warnings**.
  - Steam readiness audit (`scripts/verify_steam_readiness.py --strict`): **`steam_ready: true` · `0` issues · `0` warnings**.

## 2026-12-18 — Milestone 3 + Round 5/6 Real-Browser WebAssembly Fixes (`7/7` + `--commercial` PASS)
- **Milestone 3 Commercial Features**:
  - `AdaptiveBGM` (12-voice procedural D-minor pentatonic Eastern JRPG synth, 5 moods + impact ducking + `PLAYBACK_TYPE_STREAM` WebAudio compatibility).
  - `TitleScreenScene` (live 3D Mistbell Clocktower diorama + bokeh DoF + clickable/keyboard/gamepad New/Continue/Language/Quit menu).
  - `BattleVFXLayer` (world-space `Label3D` floating damage/heal pops + 5-element 3D VFX) + clickable Web/Desktop Boss command buttons + EXP Level-Up growth.
  - `PartyStatusDrawer` (`[Tab]` / clickable HUD button showing levels, EXP, ATK, equipment badges, and field consumables).
- **Real-Browser WebAssembly Root Fixes (Codified into `LUDUS-HARNESS v6.5`)**:
  1. Fixed white floor & missing `.glb` buildings in WebAssembly by replacing `globalize_path` disk loads with native `ResourceLoader.load(res://...)` (`HD2D-EXPORT-IO-01`).
  2. Fixed CJK tofu boxes in WebAssembly by bundling OFL `LXGWZhenKaiGB-Regular.ttf` (`assets/fonts/ui_cjk.ttf`) via `[gui] theme/custom_font` and replacing unsupported triangles with `◆` (`HD2D-WEB-FONT-01`).
  3. Replaced rubbery single-image pixel warp with crisp Pixel-Logic rigid-part integer animation (`<= 0.5px` foot drift, zero face/weapon distortion) + ingested Lin Jin's hand-drawn 4-frame pixel walk strip.
- **Playwright Real Chromium WebGL Verification**: Confirmed `web_r6_title.png` & `web_r6_town.png` render full 3D matte `.glb` architecture, crisp Chinese calligraphy, and zero console errors.

## 2026-12-18 — Milestone 4 (Round 7): Complete 6-Beat Chapter 1 Story Arc, 8 Cast Portraits, Unique Ferry Merchant & Living Atmosphere
- **Complete Story Campaign (`StoryDirector` + `CinematicCutsceneUI`)**:
  - 6 bilingual story beats (`opening_prologue`, `campfire_banter`, `sentinel_victory` + `jade_bell_shard`, `boss_confrontation`, `boss_phase2_bark`, `ending_epilogue` + scrollable Chapter 1 End Credits with Free Roam / Return to Title).
  - Post-victory dynamic celebration dialogue for Innkeeper Mei, Elder Shen, and Old Lu.
- **Fine Character Polish (`HD2D-CHAR-01`)**:
  - Painted & sliced 8 cohesive JRPG dialogue bust portraits (`portrait_{lin_jin,su_li,xuan_tie,a_yin,innkeeper_mei,elder_shen,ferry_merchant,boss_bell_spirit}.png`) wired into BOTH 2.35:1 cinema cutscenes and town NPC dialogue boxes.
  - Replaced duplicated NPC sprite with a 100% unique **Ferry Merchant Old Lu** (`ferry_merchant_frames.tres`, bamboo `斗笠` straw hat + reed cloak + lantern oar, `silhouette_ok: true`, `0.5px` foot drift).
- **Living World Atmosphere (`HD2DAtmosphereLayer`)**:
  - 26 drifting matte 3D autumn maple leaves + 14 dusk pollen specks per biome, 36-puff pooled 4-surface boot dust, cozy Teahouse Inn interior props (visible on `0.45s` roof dissolve), and interactive Firefly Trail Campfire sanctuary.
