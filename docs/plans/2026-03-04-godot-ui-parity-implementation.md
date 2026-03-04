# Godot UI Parity (Web Baseline) Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Fix Godot UI parity regressions against the latest Web UI by stabilizing first-frame hand alignment, rebuilding the left hand-level panel readability, and adding svg-first icon slots with graceful fallbacks.

**Architecture:** Keep Model/Store untouched and confine all changes to View + UI helpers. Add small, pure helper modules for deterministic layout and icon resolution so behavior can be tested without scene side effects. Apply TDD for each behavior change and keep each task small with explicit verification.

**Tech Stack:** Godot 4.6.1, GDScript, `.tscn` scenes, headless test runner (`tests/test_runner.gd`).

---

### Task 1: Add Hand Layout Decision Helper (Pure Function)

**Files:**
- Create: `src/ui/layout/hand_layout_sync.gd`
- Modify: `tests/test_runner.gd`
- Test: `tests/test_runner.gd`

**Step 1: Write the failing test**

Add this test in `tests/test_runner.gd` and call it from `run_all_tests()`:

```gdscript
func test_hand_layout_sync_decision() -> void:
	var sync_script = load("res://src/ui/layout/hand_layout_sync.gd")
	assert_true(sync_script != null, "hand_layout_sync.gd should exist")
	if sync_script == null:
		return
	assert_eq(sync_script.resolve_alignment(820.0, 900.0), "center", "fit content should center")
	assert_eq(sync_script.resolve_alignment(1200.0, 900.0), "left", "overflow content should left align")
```

**Step 2: Run test to verify it fails**

Run:
`"D:/Program Files/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe" --headless -s res://tests/test_runner.gd --path "D:/Program Files/Game/Godot/rouge-dou-di-zhu"`

Expected: FAIL with `hand_layout_sync.gd should exist`.

**Step 3: Write minimal implementation**

Create `src/ui/layout/hand_layout_sync.gd`:

```gdscript
class_name HandLayoutSync
extends RefCounted

static func resolve_alignment(content_width: float, viewport_width: float) -> String:
	if content_width <= maxf(1.0, viewport_width):
		return "center"
	return "left"
```

**Step 4: Run test to verify it passes**

Run same command as Step 2.

Expected: PASS for `test_hand_layout_sync_decision`.

**Step 5: Commit**

```bash
git add tests/test_runner.gd src/ui/layout/hand_layout_sync.gd
git commit -m "test+feat: add hand layout sync decision helper"
```

### Task 2: Integrate First-Frame Hand Centering in GameApp

**Files:**
- Modify: `src/ui/game_app.gd`
- Modify: `src/ui/GameApp.tscn`
- Test: `tests/test_runner.gd`

**Step 1: Write the failing test**

Add this test:

```gdscript
func test_game_app_has_hand_sync_hook() -> void:
	var scene: PackedScene = load("res://src/ui/GameApp.tscn")
	assert_true(scene != null, "GameApp.tscn should load")
	if scene == null:
		return
	var app = scene.instantiate()
	var method_exists := app.has_method("_sync_hand_row_alignment")
	assert_true(method_exists, "GameApp should expose _sync_hand_row_alignment")
```

**Step 2: Run test to verify it fails**

Run:
`"D:/Program Files/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe" --headless -s res://tests/test_runner.gd --path "D:/Program Files/Game/Godot/rouge-dou-di-zhu"`

Expected: FAIL with `_sync_hand_row_alignment` missing.

**Step 3: Write minimal implementation**

Update `src/ui/game_app.gd`:
- preload `HandLayoutSync`.
- add `_sync_hand_row_alignment()` to compute:
  - `content_width = hand_row.get_combined_minimum_size().x`
  - `viewport_width = hand_scroll.size.x`
  - alignment via helper (`center` or `left`)
- call `call_deferred("_sync_hand_row_alignment")` after `_update_hand`.
- connect `hand_scroll.resized` to `_sync_hand_row_alignment`.
- when centered, set `hand_scroll.scroll_horizontal = 0`.

Update `src/ui/GameApp.tscn`:
- ensure `HandRow` supports alignment control and keeps scroll container config.

**Step 4: Run tests to verify pass**

Run:
`"D:/Program Files/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe" --headless -s res://tests/test_runner.gd --path "D:/Program Files/Game/Godot/rouge-dou-di-zhu"`

Expected: PASS.

**Step 5: Commit**

```bash
git add src/ui/game_app.gd src/ui/GameApp.tscn tests/test_runner.gd
git commit -m "feat: stabilize first-frame hand centering with deferred sync"
```

### Task 3: Rebuild Left Hand-Level Panel Rendering

**Files:**
- Modify: `src/ui/game_app.gd`
- Modify: `src/ui/GameApp.tscn`
- Test: `tests/test_runner.gd`

**Step 1: Write the failing test**

Add this test:

```gdscript
func test_hand_level_row_builder_shape() -> void:
	var app_script = load("res://src/ui/game_app.gd")
	assert_true(app_script != null, "game_app.gd should load")
	if app_script == null:
		return
	var app = app_script.new()
	assert_true(app.has_method("_build_hand_level_row_data"), "GameApp should expose _build_hand_level_row_data")
```

**Step 2: Run test to verify it fails**

Run test runner command.

Expected: FAIL for missing `_build_hand_level_row_data`.

**Step 3: Write minimal implementation**

Update `src/ui/game_app.gd`:
- add pure helper:

```gdscript
func _build_hand_level_row_data(stats: Dictionary, level: int) -> Dictionary:
	return {
		"title": "%s | Lv %d" % [String(stats["name"]), level],
		"meta": "底注 %d | 倍率 x%.2f" % [int(stats["base_chips"]), float(stats["mult"])],
	}
```

- rewrite `_update_hand_levels()` to render each row as:
  - `PanelContainer` -> `VBoxContainer` -> two `Label`s (`title`, `meta`)
  - both labels `autowrap_mode = TextServer.AUTOWRAP_OFF`
  - `size_flags_horizontal = Control.SIZE_EXPAND_FILL`
  - optional highlight style for focused hand type.

Update `src/ui/GameApp.tscn`:
- keep left overlay width stable and scroll-only vertical.

**Step 4: Run tests**

Run test runner command.

Expected: PASS.

**Step 5: Commit**

```bash
git add src/ui/game_app.gd src/ui/GameApp.tscn tests/test_runner.gd
git commit -m "feat: replace left panel wrap labels with readable row cards"
```

### Task 4: Add Icon Registry (svg First, png Fallback)

**Files:**
- Create: `src/ui/icon_registry.gd`
- Modify: `tests/test_runner.gd`
- Test: `tests/test_runner.gd`

**Step 1: Write the failing test**

Add test:

```gdscript
func test_icon_registry_missing_key_safe_fallback() -> void:
	var registry = load("res://src/ui/icon_registry.gd")
	assert_true(registry != null, "icon_registry.gd should exist")
	if registry == null:
		return
	var tex = registry.resolve_icon("missing_key_for_test")
	assert_true(tex == null, "missing icon should return null, not crash")
```

**Step 2: Run test to verify it fails**

Run test runner command.

Expected: FAIL with `icon_registry.gd should exist`.

**Step 3: Write minimal implementation**

Create `src/ui/icon_registry.gd`:

```gdscript
class_name IconRegistry
extends RefCounted

const ICON_DIR := "res://assets/icons/ui"
static var _cache: Dictionary = {}

static func resolve_icon(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var svg_path := "%s/%s.svg" % [ICON_DIR, key]
	var png_path := "%s/%s.png" % [ICON_DIR, key]
	var tex: Texture2D = null
	if ResourceLoader.exists(svg_path):
		tex = load(svg_path)
	elif ResourceLoader.exists(png_path):
		tex = load(png_path)
	_cache[key] = tex
	return tex
```

**Step 4: Run tests**

Run test runner command.

Expected: PASS.

**Step 5: Commit**

```bash
git add src/ui/icon_registry.gd tests/test_runner.gd
git commit -m "feat: add svg-first icon registry with safe fallback"
```

### Task 5: Wire Icon Slots Into UI Nodes

**Files:**
- Modify: `src/ui/GameApp.tscn`
- Modify: `src/ui/game_app.gd`
- Modify: `src/ui/components/RewardFlowPanel.tscn`
- Modify: `src/ui/components/reward_flow_panel.gd`
- Test: `tests/test_runner.gd`

**Step 1: Write the failing test**

Add test that checks required icon slot nodes exist:

```gdscript
func test_game_app_icon_slots_exist() -> void:
	var scene: PackedScene = load("res://src/ui/GameApp.tscn")
	assert_true(scene != null, "GameApp scene should load")
	if scene == null:
		return
	var app = scene.instantiate()
	assert_true(app.get_node_or_null("Root/Main/Header/HBox/Actions/LogIcon") != null, "Log icon slot missing")
	assert_true(app.get_node_or_null("Root/Main/Header/HBox/Actions/NewRunIcon") != null, "NewRun icon slot missing")
	assert_true(app.get_node_or_null("Root/Main/Header/HBox/Actions/SettingsIcon") != null, "Settings icon slot missing")
```

**Step 2: Run test to verify it fails**

Run test runner command.

Expected: FAIL because nodes do not exist yet.

**Step 3: Write minimal implementation**

Update `GameApp.tscn`:
- add `TextureRect` icon slot nodes near button labels for:
  - `LogBtn`, `NewRunBtn`, `SettingsBtn`
  - action buttons `PassBtn`, `PlayBtn`
- keep existing text as fallback.

Update `game_app.gd`:
- preload `IconRegistry`.
- add `_apply_icons()` that resolves keys and applies textures if present.
- no hard failure when icon is absent.

Update reward panel files similarly for title icon slot.

**Step 4: Run tests**

Run:
`"D:/Program Files/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe" --headless -s res://tests/test_runner.gd --path "D:/Program Files/Game/Godot/rouge-dou-di-zhu"`

Expected: PASS.

**Step 5: Commit**

```bash
git add src/ui/GameApp.tscn src/ui/game_app.gd src/ui/components/RewardFlowPanel.tscn src/ui/components/reward_flow_panel.gd tests/test_runner.gd
git commit -m "feat: add icon slots and registry-based icon wiring"
```

### Task 6: Final Verification and Manual Acceptance

**Files:**
- Modify: `docs/plans/2026-03-04-godot-ui-parity-design.md` (optional status notes)
- Test: project-wide checks

**Step 1: Run static checks**

Run:
`"D:/Program Files/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe" --headless --check-only --path "D:/Program Files/Game/Godot/rouge-dou-di-zhu"`

Expected: exit 0, no parse/load errors.

**Step 2: Run runtime smoke**

Run:
`"D:/Program Files/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe" --headless --path "D:/Program Files/Game/Godot/rouge-dou-di-zhu" --quit-after 2`

Expected: exit 0, no runtime script errors.

**Step 3: Run automated tests**

Run:
`"D:/Program Files/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe" --headless -s res://tests/test_runner.gd --path "D:/Program Files/Game/Godot/rouge-dou-di-zhu"`

Expected: `failures=0` in `C:/Users/xueweijun/AppData/Roaming/Godot/app_userdata/RougeDouDiZhu/test_report.txt`.

**Step 4: Manual checklist**

- First battle load: hand is centered without pressing sort toggle.
- Sort toggle changes order only; centering behavior remains deterministic.
- Left overlay lines are readable and horizontally laid out.
- Table text is readable and not garbled.
- Icon slots render when svg files are present in `res://assets/icons/ui/`.

**Step 5: Commit**

```bash
git add -A
git commit -m "chore: verify godot ui parity fixes and tests"
```

