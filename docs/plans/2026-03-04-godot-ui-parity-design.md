# Godot UI Parity Design (Latest Web Baseline)

## Goal
Align the Godot UI to the latest Web implementation (`src/app/GameApp.tsx`) for three high-priority issues: initial hand centering, left panel text stacking, and icon parity with resource placeholders.

## Scope
- In scope:
  - Fix first-frame hand alignment behavior.
  - Rebuild left hand-level panel rendering so text is readable and not vertically stacked character-by-character.
  - Add icon slot architecture with `svg`-first loading and text fallback.
- Out of scope:
  - No combat rule changes.
  - No save protocol changes.
  - No engine/store architecture rewrite.

## Baseline
- Visual truth source: latest Web UI.
- Godot keeps existing Model/Store logic and updates only View-layer wiring and UI-specific helpers.

## Design Decisions

### 1. Hand Layout Synchronization
- Replace spacer-based centering with deterministic layout sync:
  - Compute `content_width` from `HandRow` minimum width.
  - Compare against `HandScroll` viewport width.
  - If content fits: center align.
  - If overflow: left align and keep horizontal scrolling.
- Re-run sync:
  - after hand rebuild,
  - on deferred frame (first-frame stability),
  - on `HandScroll` resize.

### 2. Left Overlay Readability
- Replace one-label autowrap lines with fixed card rows:
  - Row line 1: `name | Lv`.
  - Row line 2: `base chips | mult`.
- Disable wrapping and enforce horizontal fill to avoid one-character vertical wrapping.
- Keep it as an overlay panel that does not push center table layout.

### 3. Icon Resource Slots
- Add an icon registry service for View layer:
  - directory: `res://assets/icons/ui/`
  - key naming: `<icon_key>.svg`
  - fallback order: `svg -> png -> null`
- UI nodes receive icon by key only; path logic is centralized.
- If no icon exists, UI remains readable through text-only fallback.

## Component Impact
- `src/ui/game_app.gd`
  - hand layout sync logic
  - icon mount calls
  - left panel row rendering
- `src/ui/GameApp.tscn`
  - optional icon slots for header/action buttons
  - non-breaking node additions only
- `src/ui/components/reward_flow_panel.gd/.tscn`
  - reward title icon slot
- `src/ui/icon_registry.gd` (new)
  - icon lookup and caching

## Error Handling
- Missing icon file: no exception, return `null`, use text fallback.
- Invalid text value: sanitize before rendering labels.
- First-frame size not stable: use deferred relayout.

## Testing Strategy
- Automated:
  - existing `tests/test_runner.gd`
  - add tests for hand layout decision function (fit vs overflow)
  - keep existing pre-ready `CardView` safety test
- Runtime checks:
  - headless `--check-only`
  - short startup run `--quit-after 2`

## Acceptance Criteria
1. Initial load shows centered hand without requiring sort toggle.
2. Toggling sort does not create first/second-frame alignment mismatch.
3. Left panel text is readable as horizontal rows, not stacked characters.
4. Table text is not garbled.
5. Icon slots exist and map correctly; missing files degrade gracefully.

