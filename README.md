# Chain Snap — Phase 1

A small Godot 4 prototype for a deterministic, grid-based chain-reaction simulation. Gameplay is implemented in GDScript and does not use physics to decide outcomes.

## Requirements

- Godot 4.4.1 stable (the version used to validate this project)
- No third-party plugins or packages

## Run the prototype

Open `project.godot` in Godot. The configured main scene is `res://scenes/test_board.tscn`.

The project is designed for portrait Android screens, using a 1080×1920 reference viewport. The UI uses scalable containers and standard touch-capable buttons:

- **GO** starts the simulation from READY.
- **RESET** stops playback and rebuilds the initial board.

The timer only paces visible logical steps. It does not affect simulation results. The board and objects are drawn from primitive shapes.

## Run the headless tests

From the project directory, with Godot 4.4.1 on `PATH`:

```text
godot --headless --path . --script res://tests/test_runner.gd
```

On Windows, the corresponding console executable command is:

```text
Godot_v4.4.1-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd
```

The test runner exercises grid helpers, board validation, the real simulation, determinism, and the sample scene's GO/RESET controls.

## Board data

The sample board is `res://data/test_level.json`. Board coordinates are zero-based `[column, row]`; NORTH decreases the row, EAST increases the column, SOUTH increases the row, and WEST decreases the column.

Each board requires `version`, `width`, `height`, `dominoes`, `balls`, `targets`, and `walls`. Domino entries contain `position` and uppercase `facing`; ball entries contain `position` and uppercase `direction`; targets and walls contain `position`. For example:

```json
{
  "version": 1,
  "width": 8,
  "height": 10,
  "dominoes": [{ "position": [2, 4], "facing": "EAST" }],
  "balls": [{ "position": [1, 4], "direction": "EAST" }],
  "targets": [{ "position": [2, 4] }],
  "walls": []
}
```

The loader rejects malformed data, unsupported versions, invalid dimensions, out-of-bounds coordinates, invalid directions, overlapping solid objects, and multiple targets in one cell. A target may share a cell with one solid object. Object IDs are generated from each object's array order (`D1`, `B1`, `T1`, `W1`, and so on).

## Simulation

`SimulationController` processes each logical step in this order:

1. Domino activation events
2. Domino falls and propagation
3. Ball movement in ascending ball ID order
4. Target activation
5. End-condition checks

Events receive globally increasing sequence numbers and are recorded for comparison. The defaults are 200 logical steps and 500 logged events; exceeding either limit ends in FAILURE with a reason. SUCCESS requires all targets active, no pending events, and no further ball movement or domino activation possible. A stable board with inactive targets ends in FAILURE.

## Project layout

- `scripts/core/` — directions, grid, board loading, simulation model, events, and controller
- `scripts/objects/` — domino, ball, target, and wall state
- `scripts/visuals/` — primitive board renderer
- `scripts/ui/` and `scenes/` — test controls and portrait test scene
- `data/` — JSON sample board
- `tests/` — headless test runner and tests

Android export and on-device behavior have not been tested yet.
