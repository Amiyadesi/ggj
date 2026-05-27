# Copilot Instructions - Shanghai GGJ (Godot 4.5)

This is a visual novel/investigation game built with Godot 4.5 featuring a dialogue-driven puzzle system where players examine evidence and cross-examine witnesses.

## Architecture Overview

### Core Game Systems

- **Dialogue System**: Uses the `DialogueManager` addon (autoload) for narrative flow. Dialogues are defined in `.dialogue` files and managed through `DialogueResource` and `Balloon` UI components.
- **Evidence/Proof System** (`Prove`): Players collect and present evidence (`ZhenWu` resources) during investigation phases. The `ProveSolt` class manages individual evidence slots with dual states (0=证物/evidence, 1=人物/character).
- **Witness Examination** (`ZhenYanScreen`): Displays witness statements (array of strings) that player can navigate, with special indices for evidence matching. Includes "追问" (follow-up question) mechanics after statement verification.
- **Global State** (`Global`): Singleton tracking current dialogue balloon, game reference, statement/character/condition context, and zhenyan (witness) data.

### Data Flow: Evidence Matching

1. Player selects evidence in `Prove` UI (ProveSolt selection via `select_slot()`)
2. Player clicks "证明" button during witness examination
3. `Prove._on_prove_button_pressed()` validates: `current_index == special_index AND prove_resource == needed_zhenwu`
4. Result passed to `ZhenYanScreen.handle_prove_result(is_correct: bool)` which dispatches dialogue: "zhenque" (correct) or "cuowu" (wrong)

## Key Files & Patterns

| File | Purpose |
|------|---------|
| `scene/game/game.gd` | Main game controller, manages GameState enum (NORMAL/ZHENYAN), UI visibility, character camera follow |
| `scene/game/prove.gd` | Evidence selection & presentation UI, delegates validation to zhen_yan |
| `scene/game/prove_solt.gd` | Individual evidence slot with dual-state support and animation ("chosen" anim) |
| `scene/game/zhen_yan.gd` | Witness statement navigator, dialogue dispatcher for statements/follow-ups |
| `resource/zhenwu.gd` | Base resource class for evidence/characters: name, description, icon, packed_scene |
| `resource/zhenyan.gd` | Witness statement resource: array of statements, target index, required evidence |
| `utils/global.gd` | Global state cache (current_balloon, game ref, dialogue context) |

## Development Patterns

### Resource Creation
- Evidence/characters: Create `ZhenWu` resources with icon (Texture2D) and optional packed_scene for detail view
- Witness statements: Create `ZhenYan` resources with statement array, special_index, and needed_zhenwu reference
- Export assets in `resource/` folder (e.g., `zhenwu1.tres`, `zhenyan1.tres`)

### Dialogue Integration
- Dialogue files in `dialogue/` (stage0.dialogue is the main game; other stage files are from prior projects and non-canonical)
- Key dialogue titles: `"beforezhenyan"`, `"zhuiwen%d"` (follow-up), `"afterzhenyan"`
- Always emit `DialogueManager.dialogue_ended` after awaiting dialogue completion

### UI State Management
- Use CanvasLayer visibility (`.show()` / `.hide()`) to toggle UI layers (Prove, History, Setting)
- Connect visibility_changed to update parent GameState (see game.gd line ~81)
- Use `@onready` with `%NodeName` unique naming for robust node references

### Animation & Feedback
- Use AnimationPlayer nodes for state changes (e.g., `prove_solt.gd` "chosen" animation)
- Character portraits auto-follow camera based on dialogue character name (prove.gd line ~63)

## Dependency Graph

```
Autoload: DialogueManager, Global, SaveManager, SoundManager, MusicManager, GuiTransitions
Game Scene
├── ZhenYanScreen (witness examination)
│   └── DialogueManager, DialogueResource, Balloon
├── Prove (evidence UI)
│   ├── ProveSolt[] (evidence slots)
│   └── ZhenYanScreen (validation callback)
└── History, Setting (modal UI layers)
```

## Build & Runtime

- **Main Scene**: Referenced in project.godot as `uid://b8ow230trcw4x` (likely `scene/main.tscn`)
- **Resolution**: 1920×1080 fixed, canvas_items stretch mode
- **Audio Buses**: "Sound" and "Music" configured via `default_bus_layout.tres`
- **Editor Plugins**: Dialogue Manager plugin active; use inspector to export resources

## Common Tasks

- **Add new evidence**: Create ZhenWu resource → assign to ProveSolt via inspector
- **Add witness statement**: Create ZhenYan resource → set in ZhenYanScreen.current_zhenyan_resource
- **Add dialogue**: Edit `stage0.dialogue` file, use DialogueManager to dispatch by title
- **Debug state**: Use `DebugHelper` (utils/DebugConsole) autoload for runtime inspection
- **Handle evidence validation**: `Prove._on_prove_button_pressed()` calls `ZhenYanScreen.handle_prove_result(is_correct: bool)` which triggers "zhenque" or "cuowu" dialogue based on correctness
