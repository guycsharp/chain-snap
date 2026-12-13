# Phase 1 decisions

## Grid and board format

- Grid coordinates are `Vector2i(column, row)` everywhere. JSON positions are `[column, row]`, with zero at the top-left.
- Direction names in JSON are uppercase cardinal strings and are normalized to the shared direction enum during validation.
- The board loader returns an error instead of repairing invalid data. One solid object is allowed per cell; one target may overlap that solid, but multiple targets in one cell are rejected.
- Runtime IDs are generated in source-array order. Keeping IDs out of JSON avoids duplicate or conflicting identity data.

## Simulation and events

- The model stores state; the controller owns the ordered step loop, queue, event log, and terminal state. The visual layer reads model state and never decides gameplay outcomes.
- Domino activation and fall are separate phases. A ball-hit or propagated domino activation is queued for the next step because the activation phase has already passed.
- Dominoes propagate only to the adjacent cell in their facing direction. A wall, ball, fallen domino, empty cell, or board edge stops propagation; these outcomes are logged.
- Balls move one at a time in stable ID order. Each movement updates occupancy immediately, so later balls see earlier moves.
- Targets are non-solid. A ball activates a target it enters; a falling domino activates only a target in the domino's own cell.
- Success requires all targets active, no pending events, and no further ball movement or domino activation possible. A stable board with inactive targets fails. An empty target list is considered fully active.
- The default safety limits are 200 logical steps and 500 recorded events. Exceeding either limit always produces FAILURE.

## Presentation and input

- The project uses a 1080×1920 portrait reference layout with scalable containers and `canvas_items` stretching for varied Android screen sizes.
- GO and RESET are standard on-screen buttons so the prototype does not depend on keyboard or hover input.
- A repeating Timer advances the controller one logical step at a time for visibility. Timing only affects presentation cadence; it cannot change the event order or simulation outcome.
- The renderer uses primitive 2D shapes and redraws after model changes rather than running per-frame gameplay logic.
