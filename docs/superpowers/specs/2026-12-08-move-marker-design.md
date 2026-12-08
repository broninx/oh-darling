# Move marker: an icon on the ground at the click-walk target

Date: 2026-12-08. Asked by Daniel. Size: a small change.

## Intent

When the player clicks the ground, the MC walks to that point (click walk, `player.gd`).
The player gets no sign of where the MC goes. A small icon on the ground shows the target.
It has the look of the game cursors.

## Goals

- An icon shows on the ground at the clicked point when a click walk to the ground starts.
- The icon uses the cursor style: flat shapes with corners, cream `#F1EFE8`, dark line
  `#2C2C2A`, a dark shadow copy, gold `#FAC775` as an accent.
- The icon goes away when the MC arrives, and when the walk stops (a WASD key, a dialogue,
  a pause, a click on an object).
- A new click moves the icon to the new point.

## Non-goals

- No icon for a click on an object or a person. The eye cursor already shows that target.
- No path line, and no different icon for the jog (double click).
- No sound.

## Anti-goals

- The icon must not take mouse clicks.
- The icon must not stay on the ground after the walk ends.
- No new autoload, no new signal on a manager, no change to `project.godot`.

## Approaches

| Approach | Result | Decision |
| --- | --- | --- |
| A. A 2D picture over the paint filter, at the screen position of the point | Sharp, like the cursors. It draws over walls and the MC. | Not chosen. |
| B. An object in the 3D world, flat on the ground | It is part of the world: walls hide it, and the paint filter puts strokes over it. | **Chosen by Daniel (2026-12-08).** |

How B is built (my calls, not Daniel's):

- **A `Sprite3D` that lies flat** (`axis` Y, unshaded, no shadow), 3 cm above the ground.
  Reason: it is a built-in node (CLAUDE.md, work rule 7), and it needs no shader.
  A `Decal` was not chosen: I am not sure that the Compatibility renderer of Godot 4.7
  supports it (D40), and I do not guess the API.
- **The marker is a child of `player.tscn`** with `top_level` on, so it does not move with
  the MC. `player.gd` calls it directly. Reason: the player owns the click walk, so one
  owner (T03) has all of it, and each scene with the player gets the marker. The other way
  (a node in `town_v4.tscn`, found through a group, like `GameCursor`) touches the shared
  main scene.
- **The picture is a square ring with a gold centre.** The camera looks from the
  south-east, so a square on the ground shows as a diamond on the screen (the shape of the
  eye cursor).
- The marker is at the clicked ground point, also when the MC can only reach a place near it.

## Design

New files:

| File | Content |
| --- | --- |
| `oh-darling/art/ui_components/cursors/move_marker.svg` | The picture, 64 x 64 px, in the cursor style. |
| `oh-darling/scenes/components/move_marker/move_marker.gd` | `class_name MoveMarker`, extends `Sprite3D`. Banner comment as in the other components. |
| `oh-darling/scenes/components/move_marker/move_marker.tscn` | The `Sprite3D` with the picture and the script. |

`MoveMarker` public API:

- `show_at(point: Vector3)`: put the marker on the point and show it with a short pop
  (scale 0.6 to 1.0, about 0.15 s).
- `hide_marker()`: fade out (about 0.2 s), then `visible = false`. A second call does nothing.

Exports (tune in the Inspector): `size` (metres, 0.9; the first value 0.6 was too small in a test picture), `lift` (metres above the
ground, 0.03), `pop_time`, `fade_time`.

Changes in shared files (Daniel must say yes):

- `scenes/characters/player/player.tscn`: one instance of `move_marker.tscn`, named `MoveMarker`.
- `scenes/characters/player/player.gd`:
  - `_walk_to_click()` calls `show_at(point)` after `walk_to(point)`.
  - The marker hides when the action queue is empty, and when `approach()` replaces the queue.

Rules that apply: the marker has no physics body, so it takes no click (D42). A tween is
made only when a tweener is added (D21). The marker does not use `get_parent()` (D10).

## Test

A temporary headless test scene in `scenes/test/_tmp_move_marker/` (removed at the end):

1. `show_at(p)` makes the marker visible at `p` + `lift`.
2. `hide_marker()` makes it not visible after `fade_time`.
3. With the player: `walk_to()` from a ground click shows it, `cancel_actions()` hides it,
   `approach()` hides it.

Then `godot --headless --import` and `godot --headless --quit`, and a look by Daniel in the game.

## Left to the builder

- The exact shapes and sizes in the SVG.
- The turn of the sprite, so the square shows as a diamond and the shadow copy is at the
  lower right of the screen.
- A new entry in `documents/decisions.md` (the next free number after D71).

## Known limit

The paint filter puts brush strokes over the marker, so its edges are soft. This is the
price of option B. `size` and the line width can go up if it is hard to see.
