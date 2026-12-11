# Oh Darling: Decision Log

This file records technical and design decisions for the team and for Claude Code.
The GDD (`documents/gdd.md`) says WHAT the game is. This file says WHY we built it this way.

**How to use this file**

- Add a new entry when the team makes a decision. Put the newest entries at the end of its section.
- Do not delete an old entry. Change its status to `Replaced` and write the new entry number.
- Each entry has a status:

| Status | Meaning |
| --- | --- |
| **In code** | The decision is in the code in the snapshot of 2026-11-24. |
| **Planned** | The team agreed on it. The code does not have it yet. |
| **Check** | It is only in a chat, or the code and the README disagree. Ask the team before you rely on it. |
| **Replaced** | A later entry changed it. |

Sources: the design chats of 2026-11-06 to 2026-11-09, the README, the code snapshot of 2026-11-24, and the group chat of 2026-11-25 (section 7).

---

## 1. Project setup

### D01. Engine and tools
**Status:** In code
- Godot **4.7**, Compatibility renderer (since 2026-12-04, see D40; before: Forward Plus), Jolt Physics, typed GDScript.
- Dialogue: the **Dialogue Manager** plugin (`.dialogue` files).
- The game has a 3D world, an isometric camera, and a painterly look.

**Check:** `project.godot` also turns on the editor plugins `gittydot` and `godot_vim`. They were not in the snapshot. If they are not in the repository, other people get an error when they open the project. Commit them, or turn them off.

### D02. Folders: by feature, and snake_case
**Status:** In code
- Scenes and scripts stay together, grouped by feature. Raw assets go by type (`art/`, `audio/`).
- Each person owns a folder. This gives fewer Git conflicts.
- All names use `snake_case`.

`scenes/world/` exists since 2026-11-25 (D27). Planned folders that do not exist yet: `scenes/ui/`, `scenes/camera/`, `scenes/main/`.

### D03. Language of the team documents
**Status:** In code
README and code banners use short sentences and simple words (mostly ASD-STE100). Each autoload starts with a banner comment: task, data, signals, public functions, and a "MUST NOT" list. Read it before you change the script.

### D32. Resolution 1920 x 1080
**Status:** In code (2026-11-26)
`project.godot` sets the viewport to 1920 x 1080. The stretch mode stays `canvas_items` with aspect `expand`. On a 1080p screen with a taskbar, the window can be larger than the free space. Then use full screen or maximize the window.

### D40. The game runs in the browser: Compatibility renderer and a web export
**Status:** In code (2026-12-04), on the branch `web-compat-test`.
- The game must be playable on itch.io in the browser, without a download. A Godot 4 web build uses WebGL 2, and only the Compatibility renderer supports it. Forward Plus and Mobile do not run in a browser. So the whole project uses Compatibility. The team tests in the editor with the same renderer as the players.
- `project.godot`:
  - `rendering_method` and `rendering_method.mobile` are `gl_compatibility`.
  - `window/dpi/allow_hidpi.web` is off. On a HiDPI screen the game renders at the CSS size, not at 2x. Reason: the painterly filter costs more for each pixel.
- `export_presets.cfg` has the preset `Web`:

| Option | Value | Reason |
| --- | --- | --- |
| Thread support | off | itch.io then needs no special headers (`SharedArrayBuffer`). |
| Extensions support | off | We use no GDExtension. |
| VRAM compression for desktop | on | Needed for the imported textures. |
| Canvas resize policy | adaptive | The game fills the itch.io frame. |
| Progressive web app | off | Not needed. |
| Exclude filter | the editor plugins (`godot_vim`, `gittydot`, the formatter), and the C# files of Dialogue Manager | The C# files gave 10 export errors. The game uses the GDScript balloon. |

- Make a build: `godot --headless --export-release "Web" ../build/web/index.html` (from `oh-darling/`). Use `--export-debug` for tests. `build/` is in `.gitignore`.
- Test it on your computer: `python -m http.server 8060` in `build/web`, then open `http://127.0.0.1:8060`. The game takes the keys, so F12 does not open the browser tools. Use the browser menu.
- **A release build ignores all input for now.** `GameManager` calls `new_game()` only in a debug build. A release build stays in `MAIN_MENU`, and world input works only in `EXPLORATION` (D07). The main menu (T02) fixes this. Until then, use a debug build. Fixed on 2026-12-05 (D57): a release build shows the main menu, and Play starts the game.
- Painterly shader: Compatibility has no `dFdxFine`. The shader uses `dFdx` there, with `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`. The times in D39 were measured with Forward Plus.
- The light is different. Compatibility gives a darker image with more colour and more contrast: the sky ambient light is weak, and the tone curve is different. `town_v3.tscn` got start values. A script compared 6 views with the Forward Plus images and chose these:

| Setting | Before | Now |
| --- | --- | --- |
| Ambient light source | Sky | Colour `(0.5, 0.55, 0.62)` |
| Ambient energy | 1.0 | 2.5 |
| Adjustments | off | on: contrast 0.85, saturation 0.7 |
| Sun energy | 1.0 | 0.75 |
| Exposure | 0.6 | 0.6 |

- Known limits of the light:
  - The interiors have lighter shadows and less colour. The pub floor is less warm, because Compatibility lights the omni lamps differently. The owner of each place tunes the lamps by eye.
  - `scenes/world/town.tscn` and `town_hills.tscn` did not get the new values.
  - Higher light limits (`rendering/limits/opengl/*`) gave only a small gain. They are not changed.
- First test (debug build, desktop browser, GTX 1070 Ti, 1080p): 78 to 82 FPS outside, 99 to 112 FPS inside. The audio works. A test on a laptop is still to do. If it is slow, add a lower render scale for the web.

---

## 2. Architecture

### D04. Autoloads: one task each
**Status:** In code

| Autoload | Task |
| --- | --- |
| `GameManager` | Game state: `MAIN_MENU`, `EXPLORATION`, `DIALOGUE`, `PAUSED`. Opens dialogues. |
| `TimeManager` | The clock. |
| `EmotionManager` | The hidden emotions, the mood, the Distortion level. |
| `SaveManager` | One autosave file. |
| `AudioManager` | Music stems. |
| `UiManager` | Menus and HUD. The name is `UiManager`, not `UIManager`. |
| `DebugPanel` | Debug tool. It is not a game manager. |

`DialogueManager` is the plugin autoload. Only `GameManager` talks to it.

### D05. Managers send signals. They do not call each other.
**Status:** In code
- Only `EmotionManager` changes emotion values. Only `TimeManager` changes the clock.
- Other scripts ask, or listen. Connect to a signal in `_ready()`, and read the first state once.
- Do not read a manager in `_process()`.

### D06. Only `GameManager` opens a dialogue
**Status:** In code
- Call `GameManager.start_dialogue(resource, title)`.
- Reason: the state must change to `DIALOGUE` BEFORE the balloon opens. Then the player cannot click the world during a dialogue.
- The plugin signal `dialogue_ended` was not sure to exist in every version. So `GameManager` listens to it if it exists. If the balloon does not send it, the balloon calls `GameManager.end_dialogue()`.

### D07. World input works only in `EXPLORATION`
**Status:** In code
- Continuous movement is polled in `_physics_process()`, with a state check at the top.
- One-shot actions (interact, pause) use `_unhandled_input()`.
- Reason for polling: with events only, a key released during a dialogue is never seen, and the player runs when input comes back.
- Do not pause the tree for a dialogue.
- The balloon must stop its own mouse and key input, so a click on it does not reach the world.

### D08. Data goes in `.tres` files, not in code
**Status:** Planned
Mood presets, schedules, and NPC data are Resources. The code has only the Resource scripts that exist so far. `data/` is empty in the snapshot.

### D09. The player never sees hidden numbers
**Status:** In code
Only the debug panel shows them. The player reads the world.

---

## 3. World objects

### D10. Composition, not inheritance
**Status:** In code (this replaces an earlier answer that said "inheritance")
- Objects are made from small components. Each component has one job.
- Reason: objects may change shape, dialogue and interaction mode by mood and Distortion level. Many optional behaviours need composition.
- `item.tscn` and `npc.tscn` are prefabs with the wiring already done. Make an NPC with *New Inherited Scene* from `npc.tscn`. Do not edit `npc.tscn`.
- A component never uses `get_parent()`. It knows only what an export gives it.
- If NPCs walk later, a wrapper scene (`CharacterBody3D`) holds the `npc` scene as a child.

### D11. `InteractionComponent` rules
**Status:** In code
- Hover outline and click work only if the player is in range. Default 6 m. `0` means no limit.
- A key (Ctrl, or right mouse button) shows a highlight on all usable objects. The key was Alt until 2026-12-04. Firefox uses Alt for its menu bar, so the web build needs another key (D40).
- Other components stop it with `block(source)` and free it with `unblock(source)`. They do not use `enabled`. Each source has its own block, so two sources cannot remove each other's block.
- It sends the signal `interacted`. It works only in `EXPLORATION`.
- 2026-12-08: a click on an object that is out of range is not lost now. The player walks near the object first, and then the interaction starts (the click walk, D75). The hover outline still shows only in range, and the interaction itself still starts only in range. An object with range `0` starts at once, with no walk.
- `target_mesh` is a node export. Open the instance with **Editable Children**, so the default mesh stays set.

**Check:** In a nested scene, `target_mesh` can show as null. An old chat gave a fix: change it to `@export_node_path` and find the node in `_ready()`. The team did not use it. Use it if the bug comes back.

### D12. One scene for each place. Data decides what is visible.
**Status:** In code (`ConditionGate`). Replaces the first idea (`StateLayer`).
- Do not make one scene for each day or time. 10 days x 3 times x 5 moods is too many files.
- Three axes, three tools:

| Axis | Tool |
| --- | --- |
| Mood and Distortion | Screen filters and shader presets (D15) |
| Time of day | Light presets (`TimeOfDayPreset`, planned) |
| Day and story | `ConditionGate` |

- First try an `if` in the `.dialogue` file. Use a `ConditionGate` only when an object must appear, disappear, or stop being clickable.
- `ConditionGate` conditions: day range, hour range, moods, minimum Distortion, story flags, invert. Effects: hide target, block interaction, locked dialogue title.
- A gate checks when the scene loads. After that it checks only in `EXPLORATION` (see D13).
- For the prototype, each place is a sub-scene inside one town scene (D24). The rule "do not make one scene for each day or time" stays.

### D13. Staging Rule: an object never changes while the player looks at it
**Status:** Planned (partly in code)
- The `ConditionGate` already waits for the end of a dialogue.
- The reusable node `OffscreenSwapper` (change when the object is out of view) is not in the code yet. It belongs to T11.

### D14. NPCs change place only through one function
**Status:** Planned (T07)
- The function is `go_to_spot(spot)`. It teleports now.
- Reason: the clock moves only during dialogues, so the player never watches an NPC walk. If NPCs walk later, only this function changes.
- Not in the prototype (D26).
- 2026-12-09: `go_to_spot(spot)` is in code, in `scenes/characters/npcs/npc.gd`. Only the `NpcDirector` calls it. Roger uses it (D78).

### D27. Greybox town
**Status:** In code (2026-11-25)
- `scenes/world/town.tscn` holds `Streets` and the 4 places under `Places`. Each place has its own file in `scenes/world/places/<place>/`. Repeated props are in `scenes/world/props/`.
- The town is 60 x 60 m (it was 100 x 100 until 2026-11-26; made smaller because the player only walks, at 1.35 m/s). Home to Town Hall takes about 27 s. The square is in the centre, home north-west, Town Hall north-east, Neon Padma south-west, the park and Roger's shelter south-east.
- Everything is CSG (`CSGBox3D`, `CSGCylinder3D`) with `use_collision`. Reason: it is fast to change. Artists replace it later, place by place.
- The camera looks from the south-east. So the north and west walls are 3 m high, and the south and east walls are 1 m high (cutaway).
- Test NPCs: `scenes/characters/npcs/` (mayor, pr_agent, neha, roger), inherited from `npc.tscn`. Test items use the files in `dialogue/test_characters/`.
- The NPCs have no physics body, so the player can walk through them. A body belongs in `npc.tscn` (T06) if the team wants it.

### D28. Dark interiors
**Status:** In code (2026-11-25)
- Problem: the rooms have no roof, so the sun lit them fully, and the 1 m walls cast odd shadows.
- Fix: each building has an `Exterior` node with the roof and the upper south and east walls. They block the sun. Window holes (CSG subtractions) let sun patches in.
- `OmniLight3D` lamps without shadows light the room. A `ReflectionProbe` with `interior` on gives a dark ambient light inside.

### D29. `InteriorZone`: the outside disappears when the player is inside
**Status:** In code (2026-11-25)
- An `Area3D` component in `scenes/components/interior_zone/`. While the player is in it, the `Exterior` parts change to "shadows only". So they are not visible, but the light inside does not change.
- An instant switch, not a fade. Reason: a fade needs transparent materials, and CSG with transparency sorts badly. A fade needs a dither shader. That can come later.
- **Rule:** a big `Area3D` must have `input_ray_pickable` off. The first version did not, and it caught every mouse click inside the building.
- Known issue: outside, a building can hide the player when the player walks behind it (north or west of it). The fix (fade the building between the camera and the player) is not done.

### D30. Character model slot, UAL mannequin and AnimationTree
**Status:** In code (2026-11-26)
- The player and `npc.tscn` have a `Model` node (`CharacterModel`) with the model (`Character`) and an `AnimationTree`. `Model` turns toward the walk direction and sends the speed to the tree. Only `Model` turns, because the camera is a child of the player body.
- Model and animations: the **Universal Animation Library** (Quaternius, CC0), `art/models/characters/ual/UAL1_Standard.glb`, without root motion (the code moves the body). It is imported with a humanoid `BoneMap`, so any humanoid model retargeted the same way can use its 43 animations.
- `locomotion.tres` is a `BlendSpace1D` on speed: `Idle` at 0, `Walk` at 1.35 m/s and `Jog_Fwd` at 4.0 m/s. Reason: the standard Godot way, and the designer can edit it in the AnimationTree editor.
- The character walks with the normal `Walk` (`Walk_Formal` was tried and looked too elegant). Holding Shift (the Input Map action `jog`) makes it jog with `Jog_Fwd` at 4.0 m/s: 4.92 m per cycle at 1.80 m, slowed to 0.76x (custom timeline 1.23 s; first 5.29 m/s, too fast) (decided on 2026-11-26). No sprint. The walk plays 1.4x faster than in the file (custom timeline 0.95 s, `stretch_time_scale`). The model is scaled to 1.80 m (0.984). So one cycle is 1.28 m in 0.95 s, and the player speed is 1.35 m/s. The distance was measured from the root-motion version of the file. If the speed, the scale or the timeline changes, the other values must change too, or the feet slide.
- First version (replaced the same day): a generated box rig with hand-made bone animations. It was removed, because a real imported model tests the real pipeline.
- The NPC click shape is a capsule (`fit_collision_to_mesh` off), because the mesh is in a T-pose and 1.9 m wide. The NPC colour is `surface_material_override/0` on the mannequin.
- Import bug: "Remove Tracks → Except Bone Transform" deletes almost all tracks in Godot 4.7.2. Keep it off.

---

## 4. Emotion, mood and look

### D15. Mood and Distortion are calculated from four axes
**Status:** In code. **Not in the GDD.** Add it to the "Technical specification" section.
- Axes (each from -1 to 1): `dereism`, `energy`, `paranoia`, `self_perception`.
- The side is the sign of `self_perception + energy`. If it is 0, the last side stays.
- Intensity = `0.5 * side * energy * |energy| + 0.35 * dereism + 0.15 * paranoia^2`, limited from 0 to 1.
- The mental state (side x intensity) chooses the mood:

| Distance from 0 | Low side | High side |
| --- | --- | --- |
| up to 0.25 | `clear` | `clear` |
| up to 0.5 | `overcast` | `bright` |
| up to 0.75 | `fog` | `storm` |
| above 0.75 | `fog` | `storm` (the "Echo zone": no extra effect yet) |

- Distortion exists only in `fog` and `storm`. It comes from `dereism`: 0.25 gives level 1, 0.5 gives level 2, 0.75 gives level 3.
- Moods are strings: `"fog"`, `"overcast"`, `"clear"`, `"bright"`, `"storm"`. Distortion is an integer from 0 to 3.
- Dialogue files ask only for the mood **name**. The thresholds stay in `EmotionManager`.

### D16. Mood and Distortion visuals are screen filters
**Status:** Replaced by D33 (2026-12-03).
- Code: `art/shaders/mood_filter.tscn` has one child for each mood. The child name is the mood name. It fades between them when `mood_changed` comes. `distortion_filter.tscn` shows level 2 (sway) and level 3 (shatter). Add both to a level scene.
- README (T05): `MoodPreset` Resources and an `EnvironmentController` that tweens light, fog and camera values. This is not in the code.
- Ask the team: do the filters replace the presets, or do both stay? Change the README or the code to match.

### D17. Camera
**Status:** Planned (T04)
- The camera is a child of the player now. If the camera becomes a separate rig, the player movement code must change, because it reads the camera direction.
- GDD: the camera changes only in extreme moods (Storm: it sways. Fog: it moves back).

### D31. Camera controls in the style of Disco Elysium
**Status:** In code (2026-11-26). T04 has no owner yet. Tell the T04 owner.
- `scenes/camera/player_camera.gd` on the player camera. The mouse wheel zooms (0.45x to 1.4x of the default distance). When the mouse leaves the screen centre (dead zone 20%), the camera moves up to 3.5 m toward it, on the ground plane. Both are smooth.
- It only changes the camera position, never the rotation. Reason: the player movement reads the camera direction (D17).
- It works only in `EXPLORATION` (D07). In other states the view stays where it is.
- Changed by D68 (2026-12-07), only on the branch `daniel`: the wheel range and the look distance now come from a `CameraPreset`, and the camera reacts to places and dialogues.

### D33. Mood visuals: screen filters AND MoodPresets
**Status:** In code (2026-12-03). This replaces D16 and answers Q3.
- Both systems stay. Each one has a different job:

| System | Job | Values |
| --- | --- | --- |
| `art/shaders/mood_filter.tscn` | The 2D look: brush strokes (`painterly.gdshader`) and a colour pass. | `art/shaders/moods/<mood>_painterly.tres` and `<mood>_tint.tres` |
| `art/shaders/environment_controller.tscn` | The 3D weather: fog, rain, lightning. | `data/moods/<mood>.tres` (`MoodPreset`) |
| `art/shaders/painted_backdrop/` | The dark painted canvas in the void (on again since 2026-12-04, with a ragged edge of brush strokes that is fixed in the world, see D51). The wash under the strokes of the whole screen was removed on 2026-12-04. | `palettes` and `strengths` in the node |
| `art/shaders/distortion_filter.tscn` | The Distortion effects. Empty since 2026-12-03: the glass rain of storm was removed (it looked bad). Its files stay in `art/vfx/glass_rain/`. | - |

- The mood materials are `.tres` files (D08), so a designer can tune a mood without opening the shared scene `mood_filter.tscn`.
- `clear` is the calm centre (warm light, near the shader defaults). `overcast` is grey, cool and flat, with a light 3D haze.
- 2026-12-04, mood tuning (Franco asked for it): `overcast` and `fog` were too hard to read. Now `overcast` is about 60% as clear as `clear`, and `fog` about 40%: less 3D fog (`data/moods/`), less `flatten` and more contrast in the tints, less `soften` and `paint_over` in the strokes. `bright` was too harsh (tint saturation 3.0, brightness 1.5, glow 0.7). It now has the stroke values of `storm`, a little weaker, with its own warm colours and a soft tint (1.3, 1.12, 0.3). Its backdrop strength is 0.55. `storm` and `clear` did not change. A second pass the same day made `bright` calmer again (tint 1.15, 1.06, 0.2) and gave `overcast` and `fog` more visibility. The values are in the mood files. Then Franco set new values for `clear` (`underpaint_smear` 0, `edge_respect` 1.0, `paint_over` 0.137, `smear_cross_edges` 0.776, `impasto` 0.067, `boil_fps` 1.0). They are the reference. The other moods follow: the values that are off or at the maximum in `clear` are the same in all moods (`underpaint_smear` 0, `follow_edges` 0, `edge_respect` 1.0, `fine_strokes` 1.0, `smear_cross_edges` 0.776), and `impasto` and `paint_over` went up by the same step. Kept on purpose: the moving swirl and `angle_jitter` of `bright` and `storm` (their style), and `boil_fps` 0 in `overcast` and `fog` (still air, and the paint bake needs it, D51). With `boil_fps` 1.0, `clear` is not baked any more.

### D34. Brush strokes in screen space
**Status:** In code (2026-12-03).
- The painterly strokes are a 2D painting over the 3D image. The stroke grid and the swirls stay still on the screen, and the image moves under them. The stroke size on screen is the same at every zoom.
- Reason: the strokes on the ground were not well aligned, and walls and other tall things moved in an odd way when the camera moved. The screen look is also the art direction that we want: a good painting with clear edges.
- The old mode stays: `anchor_to_world` on the `PainterlyCamera` node in `mood_filter.tscn`. Default off. (Removed on 2026-12-04, see D39.)
- For clearer edges, all moods have `edge_respect` 0.8 and `detail_keep` 0.9 (storm 0.7 and 0.85).
- 2026-12-03: the strokes live on the camera view plane, in metres. They move with the camera pan and grow and shrink with the zoom. The player camera is orthographic, so this is exact at every depth.
- The stroke direction is fixed: `follow_edges` is 0 in all moods. Edge following read the edges of the image, and they change a little at each zoom step. `edge_respect` still keeps the edges clean.

### D35. Character and shadow capsules for the strokes
**Status:** Replaced by D36 (2026-12-04).
- Screen capsules around each character and its sun shadow. The background strokes read the screen outside the capsules, and a second stroke layer painted inside them.
- Removed: the capsules are much larger than the character, so the effect was easy to see and it changed the paint around the character.

### D36. Characters have their own strokes, with a mask and blob shadows
**Status:** Replaced by D37 (2026-12-04).
- Problem: the strokes read the whole screen. A character or its shadow that moved changed the direction, colour and clip of the background strokes near it.
- `CharacterModel` puts its meshes on render layer 20 and joins the group `dynamic_paint`. With `blob_shadow` on (default), the meshes cast no real shadow, and a soft disc under the feet (`blob_shadow.gdshader`) replaces it.
- `painterly_camera.gd` renders a small mask of layer 20 (a `SubViewport` with a second camera that copies the active one: unshaded, transparent background, `mask_scale` 0.5 of the screen) and sends one screen rectangle per character.
- In the shader, the background strokes read the nearest unmasked pixel to the left or right instead of a character pixel, so they stay still. A second layer of smaller strokes paints the masked pixels. Its grid moves with the character.
- Cost: the mask render (only the characters, unshaded) and some extra reads near the characters. Not measured yet. To compare, turn off `paint_characters` on `PainterlyCamera`.
- Layer 20 is now reserved for this. Do not use it for other things.
- Known limit: a character behind a wall is still in the mask, so the wall pixels there get the character strokes.
- Uniforms in the `dynamic` group of each mood material: `dynamic_paint` (0 = off), `dynamic_brush`, `dynamic_debug` (the rectangles in blue, the mask in red).

### D37. Characters are drawn after the background paint (option A)
**Status:** Replaced by D38 (2026-12-04).
- Problem with D36: the background strokes still guessed the colour behind a character (left/right reads), so they changed near it. A cache of the background was also tried and rolled back.
- The main image has no characters: `CharacterModel` puts its meshes and the blob shadow on render layer 20 ONLY, and `PainterlyCamera` removes layer 20 from the cull mask of the active camera.
- `PainterlyCamera` renders layer 20 alone into a transparent `SubViewport` (`CharacterView`, lit like the main image, full size) and sends it to the shader (`dyn_char_tex`).
- The painterly shader paints the background from the screen only, then draws the characters over it, with the second stroke layer of D36. The outlines, colour grading, mood tints and FXAA come after, so the characters get them too.
- A camera only uses the lights on the layers that it sees. So `PainterlyCamera` adds layer 20 to every `Light3D`, `ReflectionProbe`, `VoxelGI`, `LightmapGI`, `Decal` and `FogVolume`, also the ones added later. Without this, the characters were lit by the ambient light only.
- Without the mood filter, the camera sees layer 20 and the characters show as normal.
- Cost (`town_v3`, 1080p): `CharacterView` 0.41 ms GPU, the filter about 0.3 to 0.6 ms more. About 1 ms per frame in total.
- Known limit: the characters are drawn over everything, also over a wall in front of them. Fix later with a depth test (option C: copy the depth of both renders with a `CompositorEffect`) or a ray test for each character.
- A real shadow of a character (`blob_shadow` off) is still cast on the main image, because the light does not use the camera cull mask.
- Layer 20 is reserved for this.

### D38. No separate character layer for now
**Status:** In code (2026-12-04). This replaces D35, D36 and D37.
- The code is back to the state of commit `bcef9be` (screen-space strokes on the view plane, orthographic camera, retuned moods). The characters are part of the screen again, so the strokes near a moving character can change.
- Reason: every character layer had a cost or a visible limit (D35 to D37). The look of `bcef9be` is a good compromise for the prototype.
- The blob shadows, the `dynamic_paint` group and the render layer 20 rule are gone. Layer 20 is free again.
- Later (final version): pre-rendered backgrounds with passes (albedo, normal, depth), as in Pillars of Eternity and Disco Elysium. The depth pass gives per-pixel occlusion of 3D characters. Not planned yet.

### D39. A faster painterly shader, and low quality is the default
**Status:** In code (2026-12-04).
- Problem: the painterly filter took about 80% of the GPU time of a frame (12 to 14 ms of 15 ms at 1080p, high quality, GTX 1070 Ti).
- The camera is orthographic and never turns, and the strokes live on the view plane (D34). So the shader now has only this case:
  - The mode "strokes on the ground" (`anchor_to_world`, the two stroke octaves and their fade during a zoom) is removed from `painterly.gdshader` and `painterly_camera.gd`. It is in the Git history (commit `ca888cd`).
  - The `cam_*` uniforms are removed. The mood `.tres` files lost the line `cam_valid = false`.
- Fewer texture reads: 3 blurred reads in a triangle give the edges, the direction and the blurred colour (before: 5). The original image is read only during a mood fade.
- The stroke loop does the cheap tests first. A stroke is skipped when the pixel is out of its box, before the other hashes. The direction of a pixel has no `atan`, `cos` or `sin`.
- Low quality now has the small strokes near detail. Low is the default (`quality` in `painterly_camera.gd`).
- GPU time of the filter (graphics demo, 1080p, GTX 1070 Ti, the 5 moods, ms):

| Quality | Before | After |
| --- | --- | --- |
| Low | 2.7 to 3.7 (no small strokes) | 3.2 to 3.8 (with small strokes) |
| Medium | 9.5 to 11.5 | 6.0 to 7.0 |
| High | 11.4 to 14.1 | 7.4 to 8.7 |

- Tested and rejected (no gain or slower): reading the stroke colours after the loop, a test of each cell before its hash, a cheaper 1D hash, painting the strokes before the smear. The GPU seems limited by registers more than by arithmetic or texture reads.
- In fast mode (low and medium), the small strokes bend along the flow of the pixel, so some look curled. High gives straight small strokes.

### D51. Baked paint tiles (test)
**Number:** this entry was D41 on the branch `paint-bake`. It became D51 in the merge into `ohdarling-experimental` (2026-12-04), because D41 was already the MC model.
**Status:** In code (2026-12-04), only on the branch `paint-bake`. A test. The team has not agreed on it. Gaia owns T05: ask her before a merge.
- Idea: the camera is orthographic and never turns, and the strokes live on the view plane (D34). So the painted image of the static world is always the same picture. Paint it once, keep it, and show it.
- The whole town is too large for one image (about 320 x 220 m on the view plane, 450 megapixels). So `art/shaders/paint_bake/paint_bake.gd` (the node `PaintBake` in `mood_filter.tscn`) keeps a cache of square tiles near the camera:
  - A tile is 888 pixels (about 11 m) at the default zoom. The cache has 24 tiles (about 76 MB of video memory).
  - Every 4 frames it bakes one tile: a hidden `SubViewport` renders the world there, and the painterly material of the mood paints it. The image goes into one layer of a `Texture2DArray`.
  - `painterly.gdshader` shows the tile of a pixel and skips all the stroke work. A pixel without a tile is painted live, as before.
- Painted live, always: a screen rectangle around the player, its sun shadow, each NPC (group `npcs`) and each `InteractionComponent` mesh (for the hover outline and the highlight). The void is also live if it shows only sky, because the sky moves with the screen. With the painted backdrop the void is baked (see "The void is cheap" below).
- The border of a live rectangle is soft (`bake_blend` in the shader, 3% of the screen height): there the live paint and the tile are mixed. The 4 pixels of each 2 x 2 block make the same choice, because the relief light (`dFdx`) needs the neighbour pixels.
- Two errors of the first version made a visible square around the player (fixed on 2026-12-04):
  - The bake painted with `intensity` 1. The mood material has its own value (clear: 0.835), so the tiles had a little more paint and less blue. The bake now keeps the value of the material.
  - A hole in a tile (where the player stood during the bake) is black with alpha 0. The texture filter mixed some black into the pixels next to it: thin dark lines. The shader now divides the colour by alpha.
- The cache is emptied when the mood changes, when a dialogue ends (the world changes only then, D13 and D18), and when the window height changes.
- Only moods with still strokes are baked (`boil_fps` = 0 and `swirl_speed` = 0): clear, overcast, fog. Bright and storm use the live filter.
- Test keys in a debug build: F9 = bake on / off, F10 = baked pixels in green.
- First numbers (`town_v3`, mood clear, 1080p, GTX 1070 Ti, Compatibility, whole frame):

| Place | Live filter | Bake |
| --- | --- | --- |
| Town square | 5.5 ms | 2.8 ms |
| Home (much void on screen) | 4.8 ms | 4.0 ms |

- The baked image and the live image have the same strokes in the same places. The mean difference is about 1.3 of 255. What is left: sharp edges are a little softer in a tile (it is scaled to the screen), small strokes on fine textures (the wood floor) can differ, and the soft edge of a sun shadow can be in a slightly different place.
- **The void is cheap (2026-12-04).** In an interior, about half of the screen is void. It was painted live.
  - The painted backdrop is on again: `mode = 1` (only the canvas, no wash) on `PaintedBackdrop` in `mood_filter.tscn`. Its canvas is flat on the view plane, so it is the same picture at each camera position. The bake keeps it in the tiles like the world. The void mask is not used then (one GPU read less for each bake).
  - The soft, ragged edge of the canvas is removed (24 depth reads for each pixel, and strokes that came and went at the room corners). The quad is now at the far plane with the depth test on: the edge is the clean edge of the geometry, and the shader reads no depth or screen texture. The old backdrop cost 6 ms in the home. The new one costs about 1 ms when it is live.
  - The stroke maths of the canvas is cheaper (the gradient of the swirl noise in one call, cheap tests first). The look is the same.
  - Under a baked tile the canvas draws one flat colour and does no stroke maths: `paint_bake.gd` sends the tile window and the live rectangles also to the canvas material. The bake cameras have bit 21 in their cull mask, and the canvas shader reads it (`CAMERA_VISIBLE_LAYERS`), so the bake gets the full canvas.
  - The canvas was made with Forward Plus. With Compatibility it was pure black. Measured: Compatibility does not change `source_color` uniforms to linear light here, and it shows values below about 0.11 as black. `backdrop.gdshader` corrects both (group `compatibility`). The raw canvas now has the Forward Plus values in all 5 moods (difference 1 to 2 of 255, storm up to 8). The numbers are for the Environment of `town_v3`.
  - Whole frame, home, 1080p, GTX 1070 Ti (ms):

| Mood | Live, no backdrop | Bake, no backdrop (before) | Bake with backdrop (now) | Live with backdrop |
| --- | --- | --- | --- | --- |
| clear | 5.0 | 4.2 | 3.2 | 6.0 |
| overcast | - | 4.4 | 3.7 | 6.6 |
| fog | - | 4.9 | 4.3 | 7.0 |
| bright (not baked) | 5.3 | - | - | 6.4 |
| storm (not baked) | 5.0 | - | - | 6.5 |

  - Town square (no void): 3.0 ms, no change.
  - Cost: in bright and storm the bake is off, so the canvas is live. An interior is 1.0 to 1.5 ms slower there than without the backdrop.
  - **The ragged edge is back, and it is fixed in the world (2026-12-04, later the same day).** Franco asked for it: the clean edge was too hard.
    - On the world, the canvas shader draws two layers of small strokes (`edge_stroke_width` 0.24 m, about the size of the painterly strokes). A stroke shows only if its centre is in the void (one depth read at the centre). So each stroke is there as a whole or not at all, and the edge looks like the end of the paint.
    - The strokes live on the view plane in metres, like the canvas. They do not move when the camera moves, and the bake keeps them in the tiles. Baked and live images differ by about 1.1 of 255, as before.
    - The quad has the depth test off again and reads the depth texture: 1 read for the pixel, 6 reads on a circle as a cheap test, then 1 read for each stroke near the pixel. No screen texture.
    - `edge_amount` (0.7) in the group `look` is the part of the strokes that go over the edge. 0 gives the clean edge.
    - Cost (1080p, GTX 1070 Ti, ms): home, bake: clear 3.3 to 3.6 (was 3.2), overcast 3.8, fog 4.2. Home, bright and storm: 6.2 to 6.4, no change. Town square: bake 3.2 (was 2.8 in the same test), bright and storm about 0.4 more.
    - The wash ("B": the two mood colours under the strokes of the whole screen) is removed from `painterly.gdshader`, the mood materials and `painted_backdrop.gd`. It was off already. The backdrop is now only in the void. `mode` is `OFF` or `BACKDROP`.
    - Limits: the strokes also go over a character that stands in front of the edge (up to about 0.4 m). In the live filter, a stroke with its centre out of the screen does not show, so a stroke can appear in a thin band at the screen border when the camera moves. The tiles do not have this limit.
- Known limits:
  - A bake frame is slow: about 10 ms more on the GTX 1070 Ti, mostly to read the image back from the GPU. A slow GPU can show a small stutter when the camera comes to new tiles.
  - A tile has the sharpness of the default zoom. It is soft when the camera zooms in.
  - Not tested yet: the web build (the shader uses a texture array), the moods overcast and fog, NPCs, a zoom, a slow GPU.
  - Things that move outside a live rectangle stay frozen in the tile (water, doors that open).

---

### D41. The player uses the MC model and its own animations
**Status:** In code (2026-12-04). This changes the player part of D30. The NPCs still use the UAL mannequin.
- `player.tscn` instances `art/models/characters/mc/mc.glb` (a Quaternius Ultimate Animated Character, edited) at scale 0.387, so the body is 1.80 m.
- The player tree is `locomotion_mc.tres`: `Man_Idle` at 0, `Man_Walk` at 1.35 m/s (timeline 1.25 s), `Man_Jog` at 4.0 m/s (timeline 1.35 s). The timelines were measured from the planted foot, so the feet do not slide. `locomotion.tres` stays for the NPCs.
- The GLB has 13 animations: the 12 `Man_*` of the Quaternius pack and `Man_Jog`. `Man_Run` was too fast for a jog, so `Man_Jog` is the UAL `Jog_Fwd_Loop` retargeted in Blender to the MC rig (script `jog_bake2.py`, kept next to `oh_darling_character_mc_game.blend`). Its legs are FK: the leg IK has influence 0 in `Man_Jog` and 1 in the other actions (a key in each).
- The hair is parented to the `Head` bone, so Godot puts it under a `BoneAttachment3D`.
- Export from Blender with Animation mode "Actions". The first export of this model had all animations empty (only the rest pose). Check that an export has moving bone channels before you use it.

## 5. Time, save and debug

### D18. The clock moves only in dialogues
**Status:** In code. This is in the GDD.
A new game starts on day 1 at 07:00. `TimeManager.advance(minutes)` moves the clock. `is_between(start_hour, end_hour)` supports ranges that cross midnight (22 to 4).

### D19. Autosave only, one slot
**Status:** In code, but see the check.
- One file: `user://autosave.json`, with a `SAVE_VERSION`. A temp file is used when it writes. Each person has a save on their own computer. It is not in the repository.
- Change `SAVE_VERSION` when old saves are no longer valid.
- To save new data: give the script `get_save_data()` and `load_save_data(data)`. Add one line in `SaveManager.save()` and one in `SaveManager.load_game()`.

**Check:** the autosave time.
- The GDD loop says "after each choice".
- In the code, `end_dialogue()` does not save (the call is a comment). Only `on_choice_made()` saves, and the balloon must call it. The banner of `game_manager.gd` still says "autosave when a dialogue ends".
- Open question: what does "Continue" do if the player quit in the middle of a dialogue?
- The prototype does not save (D25). This question can wait until after the prototype.

### D20. The debug panel is an autoload scene
**Status:** In code
- It is in `core/debug_panel/`. It is the last autoload. F1 opens it in any scene, also with F6.
- It removes itself in a release build. No game code may call it.
- It uses only the public API, plus `EmotionManager.debug_get_axis()` and `debug_get_mental_state()`. Game code must not call those.
- Reason: if `GameManager` loaded it, `core/` would depend on a feature folder, and the "one task" rule would break.
- In a debug build, `GameManager` starts a new game when it loads. The README says this deletes the save file.

### D21. Tweens
**Status:** In code (rule)
Do not call `create_tween()` before you know that you will add at least one tweener. An empty tween gives the error "started with no Tweeners". (The first case was in `AudioManager._apply_mood()`.)

### D63. Day and night: the light follows the game clock
**Status:** In code (2026-12-06), on the branch `ohdarling-experimental`. Not committed. This is the "Time of day" axis of D12. It touches the area of T05: tell the owner.
- `scenes/components/day_night/day_night_controller.tscn` is in `town_v4.tscn` (`WorldView/World`, D61), next to the `EnvironmentController`. It listens to `TimeManager.time_changed` and only reads the clock. The way the clock moves did not change (D18).
- The values are in `data/time_of_day/day_night.tres` (`DayNightPreset`). Each curve has the hour (0 to 24) on the X axis. Each gradient goes from 00:00 to 24:00. A designer edits them in the Inspector.

| Value | What it changes | Day (06:30 to 17:30) | Night (20:30 to 05:00) |
| --- | --- | --- | --- |
| `sun_energy`, `sun_color` | The `DirectionalLight3D` in the group `sun` | 0.75, white (the town_v4 look) | 0.15, blue (0.5, 0.62, 1.0) |
| `ambient_energy`, `ambient_color` | The ambient light of the Environment | 2.5, (0.5, 0.55, 0.62) | 1.6, (0.22, 0.32, 0.62) |
| `sky_energy` | `background_energy_multiplier` | 1.0 | 0.25 |
| `night_lights` | The lamps | 0 (off) | 1 (on) |

- Dusk is 17:30 to 20:30: a warm sun (orange at 18:30, violet at 19:30). Dawn is 05:00 to 06:30.
- The lamps in the group `night_lights` come on from 18:30 to 19:15, and go off from 06:00 to 06:30. Each lamp keeps its energy from the scene, and the curve multiplies it. A lamp at 0 is hidden. Now the group has the 49 lamps of `town_exterior.tscn` (street, square, shops, pub, Town Hall, Roger's camp, road ends). A light in the group `day_lights` does the opposite: now only `Window` in `roger_shelter_interior.tscn` (cool light through the window). The lamps inside the rooms are always on.
- When the clock moves, the light changes in 3 s (`transition_time`). The clock moves only in dialogues, so the change happens during a dialogue. After the change the controller empties the paint bake (`invalidate()`), because the tiles have the old light. The lamps of a level that a door loads get the light of the hour at once (`SceneTree.node_added`).
- The ambient light is the same inside and outside, so the rooms are darker and bluer at night. The lamps of the rooms are not changed.
- Test in a debug build: the debug panel (F1) has +10 min and +60 min.
- Tested (headless, preset High): 07:00 and 12:00 have the same image as before. 18:00, 18:45, 19:30 and 22:00 change step by step. The lamps are off at 18:00, at 33% at 18:45 and full at 19:30. The night is dark blue. (A first test with the old auto preset of D52 went down to Potato, and the night looked grey. D62 replaced that auto preset.)
- **Check:** the light pools of the street lamps are weak under the night ambient. Tune the lamp energy or the night curve by eye in the game.

---

## 6. Git and team

### D22. Git rules
**Status:** In code (README section 8)
- Do not commit `.godot/`. Do commit `addons/`, `project.godot`, `default_bus_layout.tres`.
- Save the audio bus layout in the Audio panel. If you do not, Git has nothing to commit.
- One branch for each task. Small commits. Merge into `main` often.
- Only the lead changes autoloads, signals, the Input Map and `project.godot`. Tell the team.
- Do not edit the same `.tscn` as another person. Say in the group chat when you take a scene.
- After a pull that changes `project.godot`, use *Project → Reload Current Project*.

**Check:** the snapshot has a stray file `scenes/test/test_scene.tscn3894257751.tmp`. Delete it. Add `*.tmp` to `.gitignore`.

---

## 7. Prototype (December 6)

Proposed in the group chat on 2026-11-25. The team has not answered yet. When the team agrees, change the status of D23 to D26 to **Planned**.

### D23. The prototype is day 1 only
**Status:** Replaced by D84 (2026-12-11).
- Deadline: 2026-12-06. The prototype is day 1 of the story, playable from start to end. It is the vertical slice (T16).
- The full game is one in-game week, about 2 to 6 hours. (The example in D12 says 10 days. The number of days is not final.)
- Places: home, Town Hall, Neon Padma, Roger's shelter, and the streets with a part of the town outside.
- Reason: the time goes into dialogues and story. The professors said that good dialogue is our main effort.
- Rule: make a system only if the game uses it 3 or more times. Otherwise, use an `if` in the `.dialogue` file or a `ConditionGate`.
- The README has a "Prototype" column in the task list.

### D24. One town scene, no level loading
**Status:** Replaced by D42 (2026-12-04)
- All places are in `scenes/world/town.tscn`. Each place is a sub-scene with its own file, so each person edits only their place. Only the T08 owner edits `town.tscn`.
- Open map: the player walks between the places. There are no doors (Q8, chosen on 2026-11-25).
- Reason: level loading needs a `Main` scene, spawn points, a new game state, and the level in the save. The prototype does not need this.
- After the prototype, if the town is too big for 60 FPS, the doors can load a scene. A door then changes only the way it moves the player.

### D25. No save in the prototype
**Status:** Replaced by D84 (2026-12-11).
- The prototype does not save or load. The main menu has no Continue button.
- The code of `SaveManager` stays. Only `on_choice_made()` saves. The dialogue balloon must not call it in the prototype.
- In a debug build, `GameManager.new_game()` deletes the save file. This is not a problem, because the prototype does not save.
- T14 and Q2 wait until after the prototype.

### D26. No NPC schedules in the prototype
**Status:** Replaced by D84 (2026-12-11).
- Put each NPC where it is on day 1. If an NPC moves during the day, put one instance in each place. A `ConditionGate` with hours shows the correct one.
- T07 (`NpcData`, `ScheduleEntry`, `ScheduleComponent`, `go_to_spot()`) waits until after the prototype. D14 stays for later.
- 2026-12-09: Roger does not follow this entry now. He is one node, and the `NpcDirector` places him (D78). The other 3 NPCs still follow it.

### D42. The town and each interior are separate levels. A door loads the level.
**Status:** In code (2026-12-04). This replaces D24.
- Problem: town v4 had all interiors in one scene (far from the town), so all 115 lamps and all meshes were in the tree at the same time.
- The main scene `scenes/test/town_v4/town_v4.tscn` (the `run/main_scene`) keeps only what stays: the sun, `WorldEnvironment`, the player (MC, D41), the mood and distortion filters, the `EnvironmentController`, and a `LevelLoader`.
- The levels are in `scenes/test/town_v4/levels/`: `town_exterior.tscn`, `home_interior.tscn`, `pub_interior.tscn`, `town_hall_interior.tscn` (4 floors and the archive). Each level has its models, its `Lights` and its `Doors`. The interiors keep their old world positions, so the door destinations did not change.
- `LevelLoader` (`scenes/components/level_loader/`) holds one level as its child. A door with `destination_scene` calls `change_level(path, spawn)` through the group `level_loader`. A door without it (stairs, floors in the same building) only moves the player. After a change, the loader loads in the background the levels that the doors lead to, so the next door does not stop the game.
- The game starts in `town_exterior` (`start_level`), with the player in the square. The player belongs only in the main scene, never in a level.
- 2026-12-08: the main scene and the levels moved to `scenes/world/` (D76). The paths in this entry and in the older entries are the old ones.
- Each interior is its own level. Only the floors of one building share a level (the MC home: 2 floors; the Town Hall: 3 floors and the archive). In a level, the floors are 100 m apart on X, so the camera never sees one floor from another: home ground floor at x ≈ 150, first floor at x ≈ 250; Town Hall ground x ≈ 190, first x ≈ 290, second x ≈ 390, archive x ≈ 490. The stairs are doors without `destination_scene`.
- The home model is two files: `home_v4_ground.glb` and `home_v4_first.glb` (exported from `oh_darling_home_mc_v4.blend` with the settings of `oh_darling_home_mc_v4_build.py`). `home_v4_interior.glb` is no longer used.
- Light with the Compatibility renderer (D40): `town_v4.tscn` uses the same environment as town v3 (ambient 2.5, contrast 0.85, saturation 0.7, sun 0.75). On 2026-12-05 the sun became 1.25 (Franco: the outside was too dark for daytime). The town square has about 18% more light, and the shadows did not change. Only the sun changed, because the roofs of the interiors block it (D46). The ambient light and the exposure also light the interiors. Compatibility lights at most 8 lights per mesh and 32 in the view by default. The town ground is one mesh, and the town level has 44 lamps, so most lamps did not light the street. `project.godot` now sets `max_lights_per_object` and `max_renderable_lights` to 64. On a GTX 1070 Ti the game stays at the 240 FPS screen limit. **Check:** test it in the web build.
- Click through (2026-12-04): only `InteractionComponent` areas take the mouse click ray. The `LevelLoader` sets `input_ray_pickable = false` on every other physics body when it enters the tree (walls, columns, furniture, the player). Reason: the Town Hall door was behind the columns, and the exit doors were inside the wall collision, so the click never reached them. A big door can have a hand-made click box: `fit_collision_to_mesh = false` and a `CollisionShape3D` in the component (the Town Hall entrance: 3 x 3.6 x 1 m, range 8 m). Do not scale the component: the shape follows the mesh, and a non-uniform scale on an Area3D is not supported.
- An instant change, no fade (a fade can come later). The game state does not change, and the save does not store the level (the prototype does not save, D25).

### D43. Roger's shelter has an inside, and the Margins have camps
**Status:** In code (2026-12-04).
- The shelter and the Margins have their own Blender file and model files. The old shelter, sculptures, pig and Margins (and their 6 collision boxes) are no longer in `town_v4_park.glb`. The new model has its own collisions. **Check:** the objects are still in `oh_darling_town_v4.blend` (the file was open in Blender, so it was not saved). Delete them there before the next export of the park. Done on 2026-12-04 (17:52): the 6 objects and their 6 collision boxes are deleted in the blend, and the park was exported again from it.
- Content comes only from the GDD and the Figma board:

| Thing | Source |
| --- | --- |
| A tin and plank shack, "extremely messy and chaotic" | GDD, The Park and the Shelter |
| Junk sculptures (tyres, drums, plank arch) and the pig made of junk, the "town's savior" | GDD |
| The Annual Harvest Day flyer on the ground near the shelter (`SM_Roger_Flyer`) | Figma, clue items |
| Bottles inside and outside | GDD: Roger abuses recreational substances |
| Makeshift camps in the Margins (tarps, cardboard, crates) | GDD: the homeless live in the Margins |

- No fire (not in the GDD). The light of the camp is a lantern next to the door. The inside has a lantern on a crate.
- 2026-12-04, later: the lead asked for light that people without a home use. Still no fire. The models have candles in bottles, in tins and in jars, and storm lanterns: `SM_Roger_Ext_Candles_Decor` (left of the door, on the crates), `SM_Margins_Camp_Lights_Decor` (one light for each camp), `SM_Roger_Int_Candles_Decor` (on the drum, next to the armchair, at the foot of the bed). Each group has a warm `OmniLight3D` without shadows: 6 in `Lights/RogerCamp` of `town_exterior.tscn` (energy 1.4 to 2.5) and 4 in `roger_shelter_interior.tscn` (energy 1.2 to 2.2). The town level now has 49 lamps (limit 64, D42).
- The sky of `town_v4.tscn` has the ground colour equal to the horizon colour. Reason: in an interior, the void around the room showed a hard line between the sky and the dark ground. The ambient light is a colour (D40), so the light did not change.
- The hedges of the park (`SM_T4_ParkBeds`) were almost black. Their green is 1.9x lighter in `town_v4_park.glb` only. **Check:** `oh_darling_town_v4.blend` still has the dark green (it was open in Blender). Change it there too, or the next export brings the dark hedges back. Done on 2026-12-04 (17:52): the blend has the lighter green too.
- The inside is a new level, `scenes/test/town_v4/levels/roger_shelter_interior.tscn`, at x ≈ 590 to 596 (D42). Doors: `RogerDoor` in the town, `RogerExit` inside.
- The inside has full walls and a roof. The top of the south and east walls and the roof are one object, `SM_Roger_Int_Exterior`. An `InteriorZone` in the level has it as `exterior` (D29): while the player is inside, it is not visible but it still casts its shadow. The always visible part (`SM_Roger_Int_Shell`) has the north and west walls at full height and the south and east walls up to 1 m. A Godot tool script wrote the node reference, not a person.
- Model files: `art/models/town/roger_margins_v4_exterior.glb` (6,510 triangles), `roger_shelter_v4_interior.glb` (3,960 triangles), and the two door meshes in `art/models/town/doors/`.
- The flyer has no interaction yet. It is a separate object, so the owner of the day-1 clues can add an `InteractionComponent`.
- The camps have no people. NPCs for the Margins are not in the prototype list.

### D44. Old town files are in `_unused/`, and the graphics demo shows town v4
**Status:** In code (2026-12-04).
- `oh-darling/_unused/` holds the files that the game does not use: town v3 (`town_v3.tscn`, its models, `home_v3_items.tscn`, the `townhall_textured_*` models), the town of 2026-11-25 (`oh_darling_town.glb`, `town_hills.tscn`), `home_v4_interior.glb` and `home_v4_curtains_closed.glb`. The folder has a `.gdignore`, so Godot does not import or export it. Nothing was deleted. `_unused/README.md` has the list.
- Older entries (D40, D42) name `town_v3.tscn` and `town_hills.tscn` with their old paths. The files are now under `_unused/`.
- `scenes/test/graphics_demo/` now instances `scenes/test/town_v4/town_v4.tscn`. A stop can give a `level`: the demo asks the `LevelLoader` to load it and to move the player (the pub and the archive stops). The spots are town v4 positions.
- The greybox town (`scenes/world/town.tscn` and `places/`) did not move. It is the T08 scene of the README.

### D84. The prototype is done. The team works on the beta.
**Status:** In code (2026-12-11). broninx decided it. This replaces D23, D25 and D26.
- The prototype (day 1) is done. The team now works on the beta.
- The limits of the prototype stop: the systems that the "Prototype" column of the README marks "After" can be built (for example save and load, T14, and NPC schedules, T07).
- The beta scope is not written down yet. If you are not sure that a task is in the beta, ask the team.

---

## 8. Open questions

| # | Question | Where it matters |
| --- | --- | --- |
| Q1 | `StoryFlags` (T15) does not exist. `ConditionGate` looks for `/root/StoryFlags` and ignores flags if it is missing. Write the half-page proposal. The lead approves it, because it adds an autoload. See D77: `ConditionGate` now reads `EventManager`. | T15, T14, `ConditionGate` |
| Q2 | Autosave: after each choice, or at the end of a dialogue? What does "Continue" do after a quit in the middle of a dialogue? (D19) | T14, T02 |
| Q3 | Answered on 2026-12-03: both (D33). | T05, T10 |
| Q4 | Answered on 2026-12-08: the player changed, the GDD did not. The player has WASD and the click walk now (D75). Before, the player used WASD only, and the GDD says "point-and-click mouse and keyboard". | GDD, T03 |
| Q5 | Above mental state 0.75, nothing new happens (the "Echo zone"). What should happen? | T11 |
| Q6 | Answered on 2026-11-26: no sprint. The player walks, and jogs while Shift is held (D30). `SPRINT_SPEED` was replaced by `JOG_SPEED`. | T03 |
| Q7 | The GDD sections "Technical specification" and "Design History" are empty. Fill them from D15 and this file. | GDD |
| Q8 | Answered on 2026-11-25: open map, no doors (D24). | T08 |
| Q9 | Does the prototype need these tasks, and how much of them: T04, T05, T10, T11, T12, T13, T15, T17? They are "Ask" in the README. | Prototype |
| Q10 | In day 1, the player asks Roger OR Neha about a name, and the afternoon dialogue changes. This needs one fact that more than one dialogue reads. Use a Dialogue Manager variable, or a small `StoryFlags` (T15)? | T15, T02, dialogues |

### D45. No image textures on the models. The colour is in Blender materials and vertex colours.
**Status:** In code (2026-12-04, evening). This changes D44.
- The lead decided: the textures of the Town Hall were a test. They make the project heavy. For now, a model gets its colour from Blender materials and vertex colours, like the town (`MAT_Town4_Painted`). Do not add image textures.
- Only the Town Hall used textures (9 `MAT_TH_*` materials, 13 images, 7 MB). In `oh_darling_townhall_v4.blend`, the mean colour of each texture was multiplied into the vertex colours (`Col`, now on the face corners), and each `MAT_TH_*` material reads only the vertex colour. The normal maps are gone. The textures were almost grey, so the look is close to the old one.
- The 5 `townhall_v4_*.gltf` files were exported again without images and without UVs (4.6 MB of `.bin`, before 7.3 MB). Checked in Godot: the same meshes, collision bodies, triangles and vertex colour flags as before, and no texture.
- The door of the Town Hall is now `art/models/town/doors/townhall_v4_ext_door.res` (the old one had a texture).
- `art/textures/` no longer exists. The images are in `_unused/art/textures/townhall/`.
- Also moved to `_unused/` on the same day: the greybox town (`scenes/world/`), `scenes/test/test_scene.tscn`, `scenes/test/room/`, `scenes/test/test_shaders/`, `scenes/characters/test_npc/`, `art/models/room.glb` and `clock.glb`. Nothing used them. So the line of D44 "the greybox town did not move" is no longer true, and the README still names `scenes/test/test_scene.tscn` and `scenes/world/town.tscn` (T08). **Check:** the lead updates the README.
- To export the Town Hall again: `test_utili/export_townhall.py` (outside the repository).

### D46. Every interior has full walls and a roof, and an `InteriorZone` hides them
**Status:** In code (2026-12-04, evening). This applies D28 and D29 to the town v4 levels. Before, only Roger's shelter had it (D43).
- Each interior floor has a new object in its model file: the upper part of the south and east walls (from the top of the low wall to the full wall height) and a roof slab. It is one closed quad mesh (24 faces) with the wall colour in the vertex colours, and no collision.

| Floor | Object | Low wall top | Full height |
| --- | --- | --- | --- |
| Home, ground | `SM_Home4_G_Exterior` | 1.0 m | 3.0 m |
| Home, first | `SM_Home4_F_Exterior` | 1.0 m | 3.0 m |
| Pub | `SM_Pub2_Int_Exterior` | 0.6 m | 3.7 m |
| Town Hall, ground | `SM_Hall_Gnd_Exterior` | 0.4 m | 3.5 m |
| Town Hall, first | `SM_Hall_1st_Exterior` | 0.4 m | 3.3 m |
| Town Hall, second | `SM_Hall_2nd_Exterior` | 0.4 m | 3.4 m |
| Town Hall, archive | `SM_Hall_Arc_Exterior` | 1.0 m | 3.6 m |

- Each level has one `InteriorZone` for each floor (`InteriorZoneGround`, `InteriorZoneFirst`, ...; the pub has `InteriorZone`). Its `exterior` is the object above. A Godot tool script wrote the node references, not a person.
- While the player is on a floor, the object of that floor is not visible but it casts its shadow. The objects of the other floors stay visible, but the camera never sees them (D42).
- The sun does not light the interiors now. The lamps and the ambient colour light them. So the interiors are darker than before, most of all the archive and the wood floor of the home. The owner of each place tunes the lamps.
- Later on the same day the lead asked for more light. The lamps of the home have 1.8x the energy and 1.3x the range (now 0.7 to 1.8). The lamps of the archive have about 3x the energy and 1.6x the range (now 2.8 to 4.9). The pub and the other floors of the Town Hall did not change.
- A few parts are taller than the full wall height (the stairs of the home, the clock wall of the second floor). They go through the roof. The player cannot see this, because the roof is not visible from inside.
- To build the objects again: `oh_darling_interior_exteriors_build.py` (outside the repository). It saves the `.blend`. Then export with the usual scripts.

### D47. MPFB characters: the MC and four NPC models (test)
**Status:** In code (2026-12-04, night), as a test. Not checked in Godot yet. This changes the model part of D41.
- The MC and four NPCs are made with MPFB 2 (MakeHuman for Blender, CC0 output) and the MakeHuman system assets (CC0). Each has the MPFB `game_engine` rig (53 bones) and animations from the Universal Animation Library (CC0), baked to that rig in Blender. No retarget in Godot.
- Files: `art/models/characters/<name>/<name>.glb` for `mc`, `neha`, `roger`, `mayor`, `pr_agent`. The Blender files are `oh_darling_character_<name>_mpfb.blend` (outside the repository).
- Each GLB has the clips `Man_Idle`, `Man_Walk`, `Man_Jog`, `Man_Talk`, `Man_Sit_Enter`, `Man_Sit_Idle`, `Man_Sit_Talk`, `Man_Sit_Exit` (the MC has `Man_Sprint` too). The names are the same as in `locomotion_mc.tres`, so all five use that tree. The clips are in place (no root motion).
- Size: 14,000 to 16,000 triangles for each character. The NPC models are in metres (scale 1): Neha 1.57 m, Roger 1.75 m, the Mayor 1.89 m, the PR agent 1.74 m, the MC 1.74 m.
- The look comes from the GDD and the Figma board (age, job, backstory). The system assets have few clothes, so the clothes are the nearest ones with new colours.
- Test scenes: `scenes/characters/npcs/models/<name>_model.tscn` (model, `CharacterModel`, `AnimationTree`, name label). They have no `InteractionComponent`. The four are in `town_exterior.tscn` under the node `NpcModelTest`, in the square next to the fountain. The NPC scenes with dialogue (`scenes/characters/npcs/*.tscn`) did not change and still use the UAL mannequin.
- The old MC is in `_unused/art/models/characters/mc/`.
- **Check:** these models have image textures (1024 px, about 8 MB for each NPC GLB, 23 MB for the MC). D45 says no image textures on the models. The lead decides: keep textures for characters, or change them to vertex colours.
- **Check:** `animation_tree` in the four test scenes was written by hand (the same line as in `npc.tscn`). Open each scene in Godot and look for warnings.

### D48. The Mayor's car in front of the Town Hall
**Status:** In code (2026-12-04, night).
- The lead asked for a car for the Mayor, with small scratches on the side.
- Model: `art/models/town/mayor_car.glb` (1,472 triangles). A dark navy executive saloon with chrome trims: clean and formal, for a perfectionist Mayor (GDD). It has a small pennant in the red of the Town Hall flags. The number plates have no text.
- Objects: `SM_Mayor_Car` (body, glass, trims, scratches), `SM_Mayor_Car_Wheels` (the 4 wheels, one group) and one collision box (`SM_Mayor_Car_COL-colonly`). Closed quad meshes. The colour is in the vertex colours, and the glass is a Blender material (D45).
- Scratches: 7 thin marks on the right side (rear door and rear fender), 9 to 24 cm long. With the painterly filter the player cannot see them. The lead knows this.
- Place: the node `MayorCar` in `town_exterior.tscn`, at (8, 0.04, -11.2), east of the stairs, in front of the flower bed. The nose points east and the right side faces the camera.
- The car has no interaction. The owner of the day-1 clues can add an `InteractionComponent`.
- To build it again: `oh_darling_mayor_car_build.py` (outside the repository). It writes `oh_darling_mayor_car.blend` and the GLB.

### D49. Home: the high walls come from the walls of the `.blend`, at export time
**Status:** In code (2026-12-04, night). This changes the home part of D46.
- The lead did not want the generated `Exterior` objects of the home (upper walls and roof slab). The lead made the south and east walls of the ground floor 3 m high by hand in Blender. The `.blend` has no `SM_Home4_G_Exterior` and no `SM_Home4_F_Exterior`.
- The export script `oh_darling_home_mc_v4_split_export.py` (outside the repository) now makes these two objects during the export. It does not save the `.blend`:

| Wall in the `.blend` | What the script does |
| --- | --- |
| Higher than 1 m (ground floor, south and east) | It cuts the wall at 1 m. The upper part goes into `SM_Home4_G_Exterior`. |
| 1 m high (first floor, south and east) | It makes an upper part from 1 m to 3 m (a stretched copy of the wall). It goes into `SM_Home4_F_Exterior`. |

- The object names are the same as before, so `InteriorZoneGround` and `InteriorZoneFirst` in `home_interior.tscn` did not change.
- The home has no roof slab now, so some sun comes into the two floors.
- Always export the home with the script. A hand-made export has no `Exterior` objects, and Godot 4.7.2 shows it white (the script also puts the glass material first in the ground shell).
- For a hand-made GLB of the ground floor there is `test_utili/split_home_ground_exterior.py`. It does the same cut on the GLB.
- A copy of a material (for example `MAT_Home4_Painted.001` on `SM_Home4_Bedroom_Window`) goes back to the normal material during the export. Godot 4.7.2 does not use the vertex colours of the copy, so the brown window was white. To change the colour of one object, change its vertex colours, not the material.

### D50. The four MPFB NPCs in the town have their dialogues
**Status:** In code (2026-12-04, night). This changes the "no `InteractionComponent`" line of D47.
- The lead asked: give the NPCs their dialogues and keep them where they are in `town_exterior.tscn` (`NpcModelTest`, next to the fountain).
- Each `scenes/characters/npcs/models/<name>_model.tscn` now has the same parts as the old NPC scene of that character (`scenes/characters/npcs/<name>.tscn`): an `InteractionComponent` with the dialogue and the title `one`, a capsule click shape (0.35 x 1.7 m), the group `npcs`, and the same `EmotionImpact`:

| NPC | Dialogue | EmotionImpact |
| --- | --- | --- |
| Neha | `NS_convos.dialogue` | energy 0.4, mode 2 |
| Roger | `JR_convos.dialogue` | energy 0.8, 3 steps |
| Mayor | `CM_convos.dialogue` | none |
| PR agent | `FLI_convos.dialogue` | energy -0.8, 1 step |

- The hover outline is on the clothes mesh (`SM_Char_<Name>_Cloth_Outfit`), because `target_mesh` takes one mesh.
- A Godot tool script wrote the node references, not a person.
- Test: with the player next to each NPC, `interact()` opens the balloon and the state is `DIALOGUE`.
- The old NPC scenes did not change. The graphics demo still uses them.
- The dialogues are the test dialogues of `dialogue/test_characters/`. Neha's day-1 dialogues are on the branch `t16-neha-day1`, not merged yet.

### D52. A prototype graphics menu in the pause
**Status:** In code (2026-12-05), on the branch `ohdarling-experimental`. A prototype. The UI owner can move the controls into the settings screen later.
- `scenes/ui/graphics_settings/graphics_settings.tscn` is a `CanvasLayer` in `town_v4.tscn`. It shows while the state is `PAUSED` (the `pause` action, Esc). Each change applies at once, so the player sees the result behind the menu. The menu shows the frame rate and the image size.

| Setting | Values | How |
| --- | --- | --- |
| Display resolution | 1280 x 720, 1600 x 900, 1920 x 1080, full screen | The size and the mode of the `Window`. Off in a web build (the browser owns the window). |
| Render resolution | Same as display, 1080p, 900p, 720p | "Same as display" is the project stretch mode (`canvas_items`). A fixed height changes the stretch mode to `viewport`: the game draws a smaller image and the window stretches it. |
| Paint bake | on / off | `enabled` of the node in the group `paint_bake`. One switch for all moods. Bright and storm are never baked (D51). |
| Brush quality | Low, Medium, High | `quality` of the node in the group `painterly_camera`. A choice turns `auto_quality` off. |

- Reason for the stretch mode: the painterly filter is a 2D pass on the whole window, so the 3D scale of the viewport (`scaling_3d_scale`) does not make it cheaper. The stretch mode is built in and changes while the game runs.
- Limit of the render resolution: the UI is in the same image. At a lower height the UI is less sharp and looks larger (1.5x at 720p). A sharp UI needs the world in a `SubViewport` (the `WorldView` test in `scenes/test/render_scale/`). Fixed on 2026-12-06 (D61): the world is in a `SubViewport`, and the UI keeps its size.
- `paint_bake.gd` and `painterly_camera.gd` join the groups `paint_bake` and `painterly_camera`. The bake now also runs in a pause (the world does not move then), so the switch shows its result at once. The bake reads the image height from the visible rectangle when the stretch mode is `viewport`.
- The bake cache is also emptied when the `LevelLoader` changes the level (before, tiles of the old level stayed until they were old).
- The settings are not saved (D25).
- The pause menu of the UI task (`scenes/ui/ui.tscn`) is not in `town_v4.tscn` yet. When it is, show only one of the two in the pause. Done on 2026-12-05 (D57): the menu is now a panel in the Settings screen of the UI.
- Test (pub, mood clear, 1080p window, GTX 1070 Ti, whole frame, ms):

| Setting | Time |
| --- | --- |
| Bake on, low, same as display | 3.5 |
| Bake off, low / medium / high | 6.2 / 8.6 / 10.2 |
| Bake on, low, render 900p | 2.7 |
| Bake on, low, render 720p | 2.0 |

- **Presets, window mode and auto preset (2026-12-05, later).** Franco asked for them.
  - Presets (the constant `PRESETS` in `graphics_settings.gd`). "Custom" shows when the values are not those of a preset.

| Preset | Render resolution | Paint bake | Brush quality |
| --- | --- | --- | --- |
| Potato | 720p | Yes | Medium |
| Low | 900p | Yes | Medium |
| Medium | Same as display | Yes | Medium |
| High | Same as display | Yes | High |
| Maximum | Same as display | No | High |

  - Brush quality has two values now. "Medium" is the old "Low" (shader quality LOW). "High" is shader quality HIGH. The menu does not use shader quality MEDIUM. The shader still has it.
  - Window mode is a new list: Windowed, Maximized, Full screen. Display resolution works only in Windowed. Paint bake is a list with Yes and No.
  - Auto preset: the game starts with High (`start_preset`). While the player explores, the menu measures the frame rate for 2 seconds. Below 56 FPS (`min_fps`, 45 until 2026-12-05) it goes down one preset, then waits 3 seconds. Reason for 56: on a GTX 750 Ti at 1080p, Medium gives 49 to 52 FPS and Low gives 65 to 68 FPS (60 with vsync), so the recommended preset is Low there. The limit is below 60, so a game at the 60 Hz screen limit does not go down. It never goes up. The last preset that it chose is the recommended preset of the computer. A change by the player turns the auto preset off. The button "Reset to recommended" applies the recommended preset and turns the auto preset on again. Replaced by D62 (2026-12-06): the recommended preset now comes from a GPU-time measurement when the game opens.
  - The menu turns `auto_quality` of `painterly_camera.gd` off. Only the menu changes the quality. A scene without the menu works as before.
  - Web build only (`OS.has_feature("web")`): Display resolution is off, Window mode has no Maximized, Paint bake is always No (the bake is not tested in a browser, D51), the preset Maximum is off, and the start preset is Medium. `simulate_web` on the node gives these rules on a desktop computer for tests. **Check:** test the bake in a web build. If it works, remove this rule.
  - Whole frame, home start position, mood clear, 1080p window, GTX 1070 Ti (ms): Potato 2.6, Low 3.3, Medium 4.2, High 5.2, Maximum 10.3.

### D54. Ambience: one `AmbienceZone` for each place
**Status:** In code (2026-12-05), on the branch `franco`. Franco asked for it. T13 (audio) has no owner yet: tell the owner.
- `scenes/components/ambience_zone/` is an `Area3D`. While the player is in one of its shapes, it asks `AudioManager` to play a looped sound. It can have a second sound for the night (`night_stream`, default 19:00 to 06:00). It listens to `TimeManager.time_changed`, so the switch happens during a dialogue (D18).
- `AudioManager` owns the ambience players (`play_place_sound`, `stop_place_sound`), not the zone. Reason: a zone dies with its level, so a door to another level cut its sound. Now the old place fades out slowly (`fade_out_seconds`, 6 s) while the new place fades in (`fade_in_seconds`, 4 s). The same happens between two zones in one level (the Town Hall floors and the archive). The fade changes the linear volume, not the dB value: a dB fade from -80 dB sounds short.
- Reason: `LevelLoader` keeps one level in the tree (D42), so a sound in the level starts and stops with it. A zone is needed only because the Town Hall level holds the office floors and the archive. A 3D player with a distance limit was not used: the camera is up to about 50 m from the player, too near the 100 m between the floors.

| Level | Zone | Sound | Night | Volume |
| --- | --- | --- | --- | --- |
| `town_exterior` | one large box | `amb_town` | `amb_town_night` | 0 dB |
| `home_interior` | one large box | `amb_home` | - | -6 dB |
| `pub_interior` | one large box | `amb_bar` | - | 0 dB |
| `town_hall_interior` | `AmbienceOffice` (a box on each of the 3 floors), `AmbienceArchive` | `amb_town_hall`, `amb_archive` | - | -3 dB |
| `roger_shelter_interior` | one large box | `amb_town` (the town through thin walls) | `amb_town_night` | -8 dB |

- The files are in `audio/ambience/`. Each one is cut, levelled to a median of -30 dBFS and crossfaded at the loop point. It has a loop marker (`smpl` chunk), so Godot loops it with the default import setting. Sources: `audio/CREDITS.md` (all CC0).
- The ambience plays on the new `Ambience` bus (`default_bus_layout.tres`: Master, Music, SFX, Ambience).
- The volumes are first values. Tune them by ear in the Inspector of each zone.
- Doors and footsteps (2026-12-05, later):
  - Each door plays `door_open` when it moves the player, also the stairs (`door.gd`).
  - The player plays `footstep` twice in each animation cycle: every 0.625 s when it walks (Man_Walk 1.25 s) and every 0.675 s when it jogs (Man_Jog 1.35 s). Below 0.3 m/s (against a wall) and outside `EXPLORATION` there is no step. If a timeline in `locomotion_mc.tres` changes, change `STEP_TIME_WALK` or `STEP_TIME_JOG` in `player.gd` too.
  - `footstep` is one sound in an `AudioStreamRandomizer` (`audio/sfx/footstep.tres`): pitch up to 12% and volume up to 2 dB different on each step, so one file does not repeat exactly. The same sound on all floors for now.
- Music of the town (2026-12-05, evening): `audio/music/outside.ogg` (Franco, FL Studio). 82 BPM, 36 bars, 105.366 s, in three parts of 12 bars (35.122 s): build-up, main part, loop. A `MusicZone` (`scenes/components/music_zone/`) in `town_exterior.tscn` plays it on the `Music` bus at -3 dB:
  - It starts at 0 (the build-up) each time the player goes outside. Franco asked for this (2026-12-05): the drums must come in again after a while. `MusicZone` can still start a return later in the track (`return_from_seconds`, a static list remembers the tracks that played), but in the town the value is 0.
  - The loop goes from 70.2439 s (bar 25, `loop_from_seconds`) to the end. The file has no reverb tail, so the end goes straight back to bar 25. The time is the exact bar line at 82 BPM: the 70.24 of the FL Studio display is 4 ms early, and the beat stumbles at each repeat.
  - `MusicZone` sets `loop` and `loop_offset` of the OGG stream in `_ready()`, so the import settings of the file stay at their defaults.
  - `AudioManager` plays it with the ambience functions, now named `play_place_sound()` and `stop_place_sound()` (with a bus and a start time). So the music fades out slowly through a door, like the ambience.
  - It does not use the mood stems of `AudioManager` (`audio/music/stems/`, still empty). The mood does not change the town music yet.
- Volume sliders: the pause menu (`graphics_settings.tscn`, D52) has a section "Audio" with four sliders: Master, Music, Ambience, Effects (SFX). Each one is `volume_slider.gd` on an `HSlider`, with the bus name as an export, so it can move to the settings screen of the UI task (`scenes/ui/sub_uis/settings.tscn`) when that screen is in the game. 0 mutes the bus. The values are not saved (D25).
- Night music of the town (2026-12-05, evening). For now the archive track of Franco (FL Studio, 90 BPM, 64 bars, 170.667 s) is the night music. Later it goes to the archive.
  - The track has an intro (0 to 42.667 s), a calm part without lead and drums (42.667 to 85.333 s), and a full part (128 to 170.667 s).
  - Two WAV files, made from the track: `night_calm.wav` (intro + calm part) and `night_full.wav` (intro + full part). They are the same length. Each one has a loop marker from the end of the intro (42.667 s) to the end.
  - `audio/music/night.tres` is an `AudioStreamSynchronized` with the two files. They play in exact sync. Only the volume of each layer changes.
  - `MusicZone` has a new `night_stream` (19:00 to 06:00) and a list `mood_layers`: overcast and fog → layer 0 (calm), clear, bright and storm → layer 1 (full). A mood change crossfades the layers in 4 s (`layer_fade_seconds`), at the same position in the bar. Day and night crossfade like two places.
  - The intro plays each time the player goes outside, like the day music (`night_return_from_seconds` is 0).
  - Reason for two WAV files and not `AudioStreamInteractive`: its bar sync needs `bpm`, and a WAV stream has no `bpm`. The synchronized stream needs no sync at all.
- Dialogue (2026-12-05, evening): during a dialogue the Music and Ambience buses are 6 dB quieter. `AudioManager` adds an `AudioEffectAmplify` to each bus in `_ready()` and tweens it on `state_changed` (down in 0.8 s, up in 1.5 s). The sliders change the bus volume, so they stay independent of this.

### D53. Model credits go in `art/models/CREDITS.md`
**Status:** In code (2026-12-05).
- The lead asked for one place for the rights of the models. It is `oh-darling/art/models/CREDITS.md`, with the same table as `audio/CREDITS.md`: file, source, author, license.
- Models from other people: the UAL mannequin and animations (Quaternius, CC0) and the MakeHuman system assets in the 5 MPFB characters (CC0). The town, the interiors and the car are made by the team.
- The license text of a downloaded pack stays next to its model (`characters/ual/LICENSE.txt`).
- **Check:** the MPFB characters have no license file in their folders. The CC0 line comes from D47.

### D55. Day-1 props, and which of them the player can click
**Status:** In code (2026-12-05), not committed. The dialogues of most props are on the branch `gameplay-changes`, not merged.
- The lead asked for the props that the day-1 dialogues name. The source is the dialogue files of `gameplay-changes` and the Figma board (clue items). Nothing else was added.
- New model files: `art/models/town/day1_props_town.glb` and `day1_props_hall.glb` (from `oh_darling_day1_props.blend`, scripts `oh_darling_day1_props_build.py` then `oh_darling_day1_props_place.py`, outside the repository). The node `Day1Props` in `town_exterior.tscn` and in `town_hall_interior.tscn` instances them. The home props are in the home model files.
- Each level has a node `Interactables`. Its children are `InteractionComponent` instances with `target_mesh` set to a mesh of the model. A Godot tool script wrote the node references, not a person.

| Prop | Place | Click | Dialogue |
| --- | --- | --- | --- |
| Answering machine | Home, hall table | Yes | `answering_machine.dialogue` |
| Pill organizer | Home, bedside table (south) | Yes | `pill_organizer.dialogue` |
| Calendar | Home, fridge door | Yes | None yet (`dialogue/home/calendar.dialogue` on `gameplay-changes`) |
| Bedroom curtains (closed) | Home, first floor | Yes | None yet (`curtains.dialogue`) |
| Harvest Day flyer | Next to the Mayor's car, and at Roger's shelter | Yes | None yet (`harvest_flyer.dialogue`) |
| Archive boxes 14 to 22, box 17 | Town Hall archive, middle tall shelf row (`SM_Hall_Arc_Books_04`), south face, bottom level, second bay from the east end (since 2026-12-06, later; the 6 book blocks of that bay level were removed; the row of boxes is 0.88 m wide to fit the bay) | Yes | None yet (`archive_room.dialogue`) |
| The stack of files | Town Hall archive, reading table | Yes | None yet (`d1_archive_files.dialogue`) |
| The list of names | Town Hall first floor, office grid, the desk with the red chair (`SM_Hall_1st_OfficeGrid_Brass_05`), used as the PR agent's desk (since 2026-12-06) | Yes | None yet (`d1_owners_list.dialogue`) |
| Alarm clock | Home, bedside table (north) | No | - |
| Spray can and fresh paint | Next to the Mayor's car | No | - |
| Harvest Day banner ("HARVEST DAY", "7-8 SEPTEMBER") | Over the Town Hall door | No | - |
| Wall clock | Archive, north wall | No | - |
| Round Neon Padma sign | Pub front, in the last big window | No | - |

- A component without a dialogue only sends `interacted`. The owner of the day-1 dialogues sets the dialogue after the merge of `gameplay-changes`.
- Not changed: the clock of the Town Hall tower (it only exists), the mandalas in the pub (they already have emission 5.0), the fridge (only the calendar takes the click).
- The curtains: `SM_Home4_Bedroom_Curtains_Closed` is in the game. `SM_Home4_Bedroom_Curtains_Open` is in the `.blend` with the eye off, so the export does not have it. No code changes closed to open. **Check:** somebody must write that change (a `ConditionGate` or a small component), then export the open model.
- The bedroom changed: the bed is now at the west side with a bedside table on each side of the head, and the dresser is at the east wall. Reason: the alarm clock must be on a bedside table that the camera can see. The lights `BedsideNorth` and `BedsideSouth` moved with the tables.
- The protected zone of the archive (the low shelf rows behind the grille, north-east corner) is open since 2026-12-06: the grille has a doorway of 1.2 m in its south face, between the first two posts (the top rail stays), and the collision box of that face starts at the second post. The lead asked for it. The 5 book blocks of `SM_Hall_Arc_Books_05` are back. **Check:** `archive_room.dialogue` calls this zone the protected archive. Tell the owner of the day-1 dialogues.
- 2026-12-06, later: the boxes 14 to 22 are darker (vertex colours x 0.6 linear; `BOX_DARK` in the build script), because they stood out too much on the shelf. The three low shelf rows in the open zone have collision boxes (`SM_Hall_Arc_Books_05_COL-colonly`, `_06_`, `_07_`, 0 to 1.56 m high). The player walks only in the aisles at the west and the south of the rows.
- Removed: the punch card (the lead chose the wall clock), and the two dark boxes `SM_Hall_Arc_Books_11` and `_12` on the reading table (the day-1 boxes are there now).
- **Check:** `gameplay-changes` also changes `town_exterior.tscn` and `town_hall_interior.tscn`. A merge can give conflicts in these files.

### D56. Doors inside a level use the paint transition, and the bake runs under the paint
**Status:** In code (2026-12-05), on the branch `ohdarling-experimental`.
- A door without `destination_scene` (stairs, a door to another floor) now calls `LevelLoader.move_player(spawn)`. The loader covers the screen with the `LevelTransition`, moves the player, and removes the paint. This is the same as a change of level. In a scene without a `LevelLoader`, the door moves the player at once, as before.
- Under the paint, the loader calls `bake_screen()` of the paint bake (group `paint_bake`). The bake makes one tile in each frame, only for the tiles on the screen. It takes `BAKE_WAIT` seconds at most (0.8, a constant in `paint_bake.gd`). Then the paint goes away. The tiles around the screen wait the same time, so their long frames are not in the animation.
- Reason: after a door, the player saw the tiles come one by one for 1 to 2 seconds, and each bake frame is long (about 110 ms at 900p on a GTX 750 Ti).
- A fault is fixed: a tile could have the upper walls and the roof of a room (the `Exterior` of an `InteriorZone`, D46). The zone hides them a few physics frames after the player arrives, and the bake was sometimes faster. Now each `InteriorZone` calls `invalidate()` on the group `paint_bake` after a switch (Franco, the same day), and the bake empties the cache. The first version of this entry connected the bake to `player_inside_changed`. It did the same work, so the merge removed it.
- Time of a door on the GTX 750 Ti (preset Low): the paint is on the screen for about 0.9 to 1.05 s before it goes away (0.35 s before). `invalidate()` waits 0.1 s before the next bake, so this is a little more than `BAKE_WAIT`. On a fast GPU the bake needs much less time.
- The player can still walk while the paint covers the screen. The state does not change (D42).

### D57. The UI of T02 is in the main scene, with the graphics and audio panel in its Settings screen
**Status:** In code (2026-12-05), on the branch `franco`. Franco asked for it. The UI is alba's task (T02): tell her.
- `town_v4.tscn` has `scenes/ui/ui.tscn` (node `UI`, layer 60, above the paint filters and the door transition at layer 50). `UiManager` shows its screens by the game state: `MainMenu` in `MAIN_MENU`, `HUD` in `EXPLORATION` and `DIALOGUE`, `Pause` in `PAUSED`. `Settings` opens from the main menu and from the pause menu.
- The graphics menu of D52 is no longer a separate screen. `graphics_settings.tscn` is now a panel (`PanelContainer`) in the Settings screen, above the Back button: graphics on the left, audio on the right. Reason: one pause menu, and one place for the settings, as D52 asked. Two columns, so the panel fits at the 720p render resolution (the UI is in the same image, D52).
- The auto preset still runs all the time, also when the panel is not visible. The panel joins the group `graphics_settings`. The benchmark (`scenes/test/graphics_benchmark/`) finds it by this group. Use only one panel in a scene.
- The HUD root and the guide root fill the screen. They now ignore the mouse (`mouse_filter` ignore). Before, they took every click, so a click on the world would not reach an `InteractionComponent`.
  - 2026-12-07: the journal commit (`b254a7f`) set `mouse_filter = 0` (stop) on the `HUD` instance in `ui.tscn`. The world took no click and no hover again. The line is removed. Do not set a mouse filter on the `HUD` instance: its buttons (pause, phone) take their own clicks.
- A release build starts in `MAIN_MENU` and shows the main menu over the town. Play calls `GameManager.new_game()`. So a release build is playable now, also in the browser (D40). A debug build still skips the main menu (D20). "Back to Menu" in the pause shows it.
- Known limits:
  - Play after "Back to Menu" resets the clock and the emotions, but the player stays in the same place and level. `new_game()` does not load a level yet (the TODO in `game_manager.gd`).
  - The guide picture still shows Alt for the highlight. The key is Ctrl since 2026-12-04 (D11).
  - The main menu title waits for a beat signal from `AudioManager` (`beat_occurred`). It does not exist, so the title uses its own timer.

### D58. Back to the main menu starts the game again, and the menu shows the town far away in all moods
**Status:** In code (2026-12-05), on the branch `franco`. Franco asked for it. It changes the shared autoloads `GameManager`, `AudioManager` and `UiManager`, and alba's menu scripts (T02).
- "Back to Menu" in the pause calls `GameManager.return_to_main_menu()`. It unpauses, resets the clock and the emotions, changes the state to `MAIN_MENU`, and loads the main scene again (`reload_current_scene()`). So the level, the player, the NPCs, the dialogue balloon and the UI are new, as when the game opens. The game starts again in `town_exterior`, in the square. (D64: the main menu always shows the town, and Play takes the player to the home.)
- What stays: the graphics choices of the player (static values in `graphics_settings.gd`), the volume of each bus, and the window. The prototype does not save (D25).
- `AudioManager` fades out all place sounds in 0.5 s when the state becomes `MAIN_MENU`. The new zones start their sounds again (the town music from the start).
- `UiManager` skips a screen that was freed. The new screen registers with the same id.
- The main menu shows the town from far away: `PlayerCamera` has `menu_zoom` (5x the default view, about 68 m high) and `menu_smooth`. Play zooms in slowly to the normal view. A game that starts in the main menu (a release build) starts at the far view.
- The town changes its look with the title: alba's `GameTitle` changes its picture every 5 s (in `main_menu.tscn`: 5 beats at 60 BPM without a beat signal; it was 4 beats at 100 BPM, 2.4 s, too fast, then 8 s, too slow. With a real beat signal at 82 BPM, 7 beats are 5.1 s) in the order clear, bright, storm, bright, clear, overcast, fog, overcast. It now sends `mood_shown(mood)`. The main menu calls `preview_mood(mood)` on the group `mood_preview`: the mood filter and the `EnvironmentController` (fog, rain, lightning) show that mood. The emotions do not change, so the music layers and the debug panel keep the real mood. When the game leaves `MAIN_MENU`, `end_preview()` shows the real mood again. The Settings screen of the main menu keeps the preview.
- The paint bake does nothing in `MAIN_MENU`: the tiles would have the wrong mood, and the far view needs more tiles than the cache has. The menu uses the live filter.
- The camera is about 23 m above the player. At zoom 5 the bottom of the orthographic view is lower than the camera, so the ground there was behind the camera and cut off: a dark band of the void at the bottom of the screen. `PlayerCamera._pull_back()` now moves the camera back along its view direction when the view is that large (about 17 m at zoom 5, 0 at the normal zooms). An orthographic image does not change when the camera moves along its view direction.
- Strokes in the far view: they are in metres on the view plane (D34), so at zoom 5 they were 5x smaller on the screen. `painterly_camera.gd` now has `far_view_height` (19.2 m, just above the farthest game zoom 1.4) and `far_stroke_scale` (1.4). Above that view height the strokes stop getting smaller and grow back to the size of the default game view (0.99x at the menu zoom). The game zooms do not change. The value is continuous, so the zoom after Play has no jump. The paint bake starts again when `ref_view_height` changes (the tiles would have the old stroke size).
- Speed in the menu (1080p, GTX 1070 Ti): 53 to 75 FPS, because the bake is off and the far view is painted live. In the game after Play: 120 FPS.
- Menu look (Franco asked for it: very painterly and smeared, the town does not have to be easy to read). `art/shaders/moods/menu_painterly.tres` is a `ShaderMaterial` of `painterly.gdshader` with only stroke values: larger and longer strokes, a full smear across the edges, `soften` 1.0, low `edge_respect` and `detail_keep`, more `paint_over`, more swirl (`swirl_size` 20 m), more impasto. It is `menu_look` on `PainterlyCamera` in `mood_filter.tscn`.
  - In `MAIN_MENU` each value in the file replaces the value of every mood material. The colour values are not in the file, so each mood keeps its colours. The change takes `menu_blend_time` (1.5 s) in both directions.
  - When the blend back ends, the paint bake starts again (`restart()` in `paint_bake.gd`), because it keeps a copy of the material. The camera gives the materials their game values back when it leaves the tree (the shared `.tres` stay in memory after "Back to Menu").
  - Put only stroke values in `menu_painterly.tres`. A colour value there replaces the colour of all 5 moods.
  - Speed in the menu with this look: 78 to 83 FPS (before: 66 to 73). The extra blur uses smaller mip levels, and there are fewer small strokes.
- Limits:
  - A debug build still starts the game at once (D20). "Back to Menu" shows the main menu.

### D59. Each mood filter has its own materials, and the dialogue portrait does not bake
**Status:** In code (2026-12-05), on the branch `franco`. Franco asked for it. It changes Gaia's portrait setup (T05) and the shared autoload `GameManager`.
- The dialogue balloon paints the portrait with its own instance of `mood_filter.tscn` in a `SubViewport` (`PortraitViewport`, with its own `World3D`). Three faults came from this, all measured in a test (town square, 1080p, GTX 1070 Ti):

| Fault | Cause | Before | After |
| --- | --- | --- | --- |
| The portrait showed bake tiles of the town over the face. | Both mood filters used the same 5 `<mood>_painterly.tres`. The game bake set `bake_on`, the tile window and the view values on them. | 43 of 255 difference between bake on and off | 0 |
| Each dialogue made a second tile cache and two bake viewports. | The portrait's `MoodFilter` has its own `PaintBake`. | +154 MB of video memory | +1 MB |
| Each dialogue froze the game. | The plugin loaded the balloon scene again for each dialogue (4 portraits of 1536 x 2048 px, and a mood filter). | 155 to 198 ms | 4 to 7 ms |

- Fixes:
  - The 5 `<mood>_painterly.tres` have `resource_local_to_scene = true`. Each instance of `mood_filter.tscn` gets its own copies. Inside one instance the nodes still share one copy (the mood rectangles, `PainterlyCamera` and `PaintBake`), so the game bake works as before. Code must not `load()` these files to change the look: that gives the original, not the copies in use. Use the `materials` of `PainterlyCamera` or `PaintBake`.
  - `PaintBake` turns itself off when its viewport does not show the game world (`find_world_3d()` is not the world of the root viewport). Then it makes no cache, no viewports and joins no group. A filter in a `SubViewport` that shares the game world still bakes.
  - `GameManager` loads the balloon scene once, in the background (`ResourceLoader.load_threaded_request()` in `_ready()`), keeps it, and opens dialogues with `show_dialogue_balloon_scene()`.
- **Check (Gaia):** the portrait pictures are imported at 1536 x 2048 px, lossless, without mipmaps, and shown at 210 x 280 px. They use about 50 MB of video memory, now kept all the time. In the Import dock, set `Process > Size Limit` to 512 (and turn on mipmaps) for the 4 files in `art/portraits/images/`, then Reimport.

### D60. The paint bake is off in all graphics presets, and it is "experimental"
**Status:** In code (2026-12-05), on the branch `franco`. Franco asked for it. This changes the presets of D52.
- No preset turns the paint bake on (D51). The option stays in the graphics menu as "Paint bake (experimental)". A player who turns it on gets the preset "Custom".
- Reason: for the prototype, a stable image is more important than the frame rate. The bake has known limits: a long frame for each new tile (about 10 ms on a GTX 1070 Ti, about 110 ms on a GTX 750 Ti), soft tiles when the camera zooms in, frozen tiles where something moves, and it is not tested in a browser. A fault in the dialogue portrait came from it on the same day (D59). Without the bake, the auto preset keeps the frame rate: it lowers the render resolution on a slow computer.
- The preset "Maximum" (High without the bake) is removed, because it is now the same as "High". The presets are Potato (720p, medium brushes), Low (900p, medium), Medium (same as display, medium) and High (same as display, high).
- Cost (whole frame, home start position, mood clear, 1080p, GTX 1070 Ti, from D52): High 5.2 ms with the bake, about 10.3 ms without it. The game starts on High and the auto preset goes down only below 56 FPS.
- `paint_bake.gd` did not change. A scene without the graphics menu (the graphics demo, the benchmark) still bakes, because the node is on by default.

### D61. The world has its own viewport, an FPS limit, and the moods boil in the main menu
**Status:** In code (2026-12-06), on the branch `franco`. Franco asked for it. It changes the main scene `town_v4.tscn` and Gaia's `mood_filter.tscn` (T05).
- **Render resolution without a larger UI.** `town_v4.tscn` has a new node `WorldView` (`scenes/components/world_view/`, a `SubViewportContainer`) with a `SubViewport` named `World`. The world nodes are in it: the sun, `WorldEnvironment`, `LevelLoader`, the player, the mood and distortion filters and the `EnvironmentController`. The UI and the `LevelTransition` stay outside, at the size of the window.
  - The graphics menu sets `render_height` of the `WorldView` (group `world_view`). It no longer changes the stretch mode of the window. At 720p the world image is 1280 x 720 and is scaled 1.5x, and the UI stays 1920 x 1080 and sharp.
  - The `SubViewport` shares the `World3D` of the window, so the paint bake still works (D59). It gets the MSAA, screen-space AA and debanding of the window, and physics picking.
  - Tested headless: a click on an NPC opens the dialogue at full size and at 720p (the mouse position is scaled), the render resolution does not change the UI size, and the scene loads with no script errors.
  - Code that looks for the world must use groups, not paths. The graphics demo and the benchmark looked for `MoodFilter` by path: their path is now `WorldView/World/MoodFilter`.
  - The old `WorldView` test (`scenes/test/render_scale/`, Daniel) did not change. It has its own auto quality.
- **FPS limit.** The graphics menu has "FPS limit": 30, 60, 120, 144, no limit (`Engine.max_fps`). Default 60 (`default_fps_limit`). It is not part of a preset, and a change does not stop the auto preset. The auto preset counts a game at the limit as fast enough: its limit is `min_fps` (56) or 93% of the FPS limit (28 at 30 FPS), whichever is lower. (Replaced by D62 the same day: the auto preset no longer measures the frame rate.) V-Sync can still limit the frame rate. The choice stays after "Back to Menu" (D58). Not saved (D25).
- **Boil in the main menu.** In `MAIN_MENU` the strokes of each mood change at their own speed: `menu_boil_fps` on `PainterlyCamera` in `mood_filter.tscn`, one value for each material, in the order of `materials`:

| Mood | Menu boil (changes per second) | Game boil |
| --- | --- | --- |
| fog | 1.0 | 0 |
| overcast | 1.5 | 0 |
| clear | 2.0 | 0 |
| bright | 3.0 | 2.0 |
| storm | 4.5 | 3.5 |

  - Slow in the tired moods, fast in the agitated ones. The values are first values: tune them in the Inspector.
  - `boil_fps` does not blend: it switches at the middle of the menu blend. The shader uses `floor(TIME * boil_fps)`, so a blend would change the stroke pattern in each frame.

### D62. The recommended preset comes from the GPU time, measured when the game opens
**Status:** In code (2026-12-06), on the branch `franco`. Franco asked for it. This replaces the auto preset of D52 and D61 (the frame rate check).
- Problem: the auto preset measured the frame rate while the player explored. A frame drop of the CPU (a level load, the first draw of a material) made it go down one preset, also on a fast computer. It never went up again.
- Now a screen "Setting the recommended graphics preset..." covers the game for 2 seconds when the game opens (`scenes/ui/graphics_settings/calibration_screen.tscn`, layer 70). It stops all input. The world renders under it: in a release build this is the main menu view of the town (D58). Then the screen fades out in 0.5 s and the main menu shows.
- During the 2 seconds, `graphics_settings.gd`:
  - shows the mood clear (`preview_mood`), the full render resolution and no FPS limit.
  - measures the GPU time of the world viewport and the window in each frame (`RenderingServer.viewport_set_measure_render_time()` and `viewport_get_measured_render_time_gpu()`): High brushes from 0.3 to 1.1 s, Medium brushes from 1.3 to 2.0 s. It keeps the median of each.
  - The GPU time does not count the frame drops of the CPU. The FPS limit and V-Sync do not hide it.
- The estimate of each preset in the game view is: menu time x `menu_to_game_high` (0.93) or `menu_to_game_medium` (0.68) x (render height / image height)². (D64: the factors are now 1.2 and 1.16.) The recommended preset is the best preset that fits in 90% of a frame at 60 FPS (`gpu_budget` 0.9, `target_fps` 60: 15 ms). If no preset fits: Potato.
- With `auto_preset` on (the default), the game applies the recommended preset. A change by the player turns it off. "Reset to recommended" applies it again. The frame rate check of D52 (`min_fps` and its timers) is removed.
- It runs once in each session (a static value). "Back to Menu" (D58) does not run it again. A debug build skips the main menu (D20), so there it measures the game view, and the factor is 1. (Changed by D64: a debug build calibrates only when the main menu shows.)
- Why only clear: a change of mood fades two moods for a moment, and that costs more. The first test had this fault: it showed up to 45% difference between the moods. With the title cycle stopped, the 5 moods cost 12.0 to 12.7 ms in the menu (High, 1080p, GTX 1070 Ti). The title shows clear for the first 5 s, so it does not change the mood during the measurement.
- Measured (GTX 1070 Ti, 1080p, mood clear, GPU time in ms):

| View | High brushes | Medium brushes |
| --- | --- | --- |
| Main menu (far view, menu look) | 12.0 | 8.6 |
| Game (town square) | 11.2 | 5.9 |
| Game / menu | 0.93 | 0.68 |

- The menu look (D58) has more blur and larger strokes. With Medium brushes it costs much more than the game look. With High brushes it costs a little more.
- Tests:
  - Debug build (game view): High 10.9 ms, Medium 5.8 ms. Recommended: High.
  - Windows release build (menu view): the estimate for the game view is High 11.2 ms, Medium 5.8 ms. Recommended: High. No script errors.
- Without GPU timers (some browsers): it uses the median frame time, and a preset fits up to 1.1 frames at 60 FPS (V-Sync holds the frame time at one frame or more). **Check:** not tested in a browser.
- Limits:
  - The factors 0.93 and 0.68 come from one GPU. On another GPU they can be different.
  - It measures at the window size of the game start. A larger window later (full screen) costs more, and the preset does not change. "Reset to recommended" does not measure again.
  - The paint bake is not measured. It is off in all presets (D60).

### D64. The main menu always shows the town. Play takes the player to the home.
**Status:** In code (2026-12-06), on `main`. Franco asked for it. This changes D58 and D62.
- Problem: PR #4 changed `start_level` to `home_interior.tscn`, so the game starts in the MC's room. The main menu then showed the home from far away, not the town (D58), and the calibration (D62) measured the home view.
- `LevelLoader` has two new values. In `town_v4.tscn`:
  - `menu_level` = `town_exterior.tscn`
  - `menu_position` = (-5.41, 0.1, 3.17), the square
- In `MAIN_MENU` the loader loads `menu_level` and puts the player on `menu_position`. The camera shows the town from far away around it (D58).
- When the game leaves `MAIN_MENU` (Play):
  1. The paint covers the screen (`LevelTransition`).
  2. The loader loads `start_level` and puts the player on its `PlayerSpawn`.
  3. The camera jumps to the game view: `jump_to_game_view()` in `player_camera.gd`, called through the new group `player_camera`. The slow zoom of D58 is not used, so the first picture of the game is the room at the normal zoom.
  4. The paint goes away.
- A game that does not start in `MAIN_MENU` (a debug build, D20) loads `start_level` at once, as before. `menu_level` empty: the main menu shows the start level, as before.
- The calibration (D62) now runs only in `MAIN_MENU`, so it always measures the town from far away. A debug build skips the menu at the start, so it calibrates the first time the menu shows ("Back to Menu").
- PR #4 (the day-night light, D63) also changed the costs. The menu view is now cheaper than the game, so the old factors made the estimate too low. New measurement (GTX 1070 Ti, 1080p, mood clear, 07:00, title cycle stopped, GPU time in ms):

| View | High brushes | Medium brushes |
| --- | --- | --- |
| Main menu, the town from far away | 7.7 | 4.1 |
| Game, town square | 9.1 | 4.5 |
| Game, home (`PlayerSpawn`) | 9.2 | 4.8 |
| Game (the heavier place) / menu | 1.20 | 1.16 |

- `menu_to_game_high` is now 1.2 and `menu_to_game_medium` 1.16. Measure again when the look of the menu or the game changes a lot.
- Tests (debug build in a window): the start is in the home on `PlayerSpawn`. "Back to Menu" loads the town, the player is on the square, and the camera size is 68 (far view). The calibration screen shows, and the calibration measures the town. Play loads the home, the player is on `PlayerSpawn`, and the camera size is 13.6 (normal view). No script errors.

### D65. Day-1 thoughts start by themselves: `DialogueTrigger`
**Status:** In code (2026-12-06), on the branch `ohdarling-experimental`. Not committed. Daniel asked for it. It changes the shared files `door.gd`, `town_v4.tscn`, three levels and `data/events.json`.
- Problem: 9 dialogue files of day 1 had no trigger. No scene started them. Each file says in its header when it must start.
- `scenes/components/dialogue_trigger/` is a new component (`Node3D`). It opens its dialogue with `GameManager.start_dialogue()` when its conditions are true, only in `EXPLORATION`. Modes: `LEVEL_START`, `PLAYER_ENTERS` (a radius on the ground), `EXPLORATION` (after each dialogue and at each mood change), `IDLE`, `MANUAL`. Conditions: hours, moods, required events, blocked events, a "once" event, levels to skip.
- Reason for a radius and not an `Area3D`: one component has all the modes, and most modes need no shape (an `Area3D` without a shape shows a warning).
- A door with a `DialogueTrigger` child (`MANUAL`) opens that dialogue first, and moves the player when it ends. The thought does not block the door.

| Dialogue | Node | When |
| --- | --- | --- |
| `home/wake_up` | `home_interior` `Triggers/WakeUp` | Level start, 04:00 to 09:00, once, 3 s delay. In a release build the home loads after Play (D64). |
| `home/front_door` | `home_interior` `Doors/HomeExit/FrontDoorThought` | Click on the front door, 04:00 to 12:00, pill not taken, once. |
| `home/fridge_door` | `home_interior` `Interactables/FridgeDoor` | Click on the papers of the fridge. |
| `neon_padma/leaving_without_breakfast` | `pub_interior` `Doors/PubExit/LeaveHungryThought` | Click on the pub door, 07:00 to 10:00, no breakfast, once. |
| `town_hall/outside_at_five` | `town_exterior` `Triggers/OutsideAtFive` | The player arrives through the Town Hall door, 17:00 to 04:00, once. |
| `thoughts/first_visit` (fog, storm) | `town_v4` `StoryTriggers/FogFirstVisit`, `StormFirstVisit` | The mood becomes fog or storm, once each. |
| `town_hall/late_for_work` | `town_v4` `StoryTriggers/LateForWork` | 09:00 to 12:00, outside the Town Hall level, before the Mayor's morning talk, once. |
| `thoughts/nudge` | `town_v4` `StoryTriggers/Nudge` | 120 s of `EXPLORATION` with no dialogue. It can come again. |

- The fridge click box covers only the three papers (routine, letter, flyer). The convex shape of the whole fridge covered the calendar, so the calendar took no click.
- Overlays of the fridge papers: `InteractionComponent` has a new export, `extra_meshes` (empty by default). These meshes get the same overlays as the target mesh. `FridgeDoor` has the routine sheet as its target and the letter and the flyer as extra meshes. Other objects did not change.
- The papers lie flat on the fridge door, so the door hides the outline hull (`outline.tres`). `FridgeDoor` uses `hover_tint.tres` instead: a yellow tint over the whole paper, like the hover of the front door and the flyer.
- `FridgeFlyerSwitch` (`EventSwitch`) hides the flyer on the fridge when `HOME_D1_fridge_flyer_gone` is true.
- New events in `data/events.json`: `HOME_D1_woke_up`, `HOME_D1_front_door_thought`, `NEON_D1_left_without_breakfast`, `TH_D1_late_for_work`, `TH_D1_outside_at_five`, `THOUGHT_fog_first_visit`, `THOUGHT_storm_first_visit`.
- `mayor/mayor_day1_morning.dialogue` has no trigger on purpose. It is an old copy of `chris/chris_d1_morning1.dialogue`, which the Mayor already uses.
- Tested (headless): each trigger opens its dialogue at the right moment, a "once" trigger does not come again, the doors move the player after the thought, and the calendar and the papers each take their own click.
- `town_hall/roger_noise.dialogue` has no trigger (Daniel decided on 2026-12-06). It says that somebody damages the Mayor's car from 07:00 to 09:00, but Roger stands at his shelter in the park then (`RogerOutside`). The `PLAYER_ENTERS` mode stays in the component.

### D66. The day-1 sound effects play from the dialogues
**Status:** In code (2026-12-06), on the branch `ohdarling-experimental`. Not committed. Daniel asked for it. It changes the shared autoload `AudioManager` and six dialogue files of the day-1 writers. T13 (audio) has no owner yet: tell the owner.
- Problem: 11 day-1 sounds were in `SFX_PATHS` of `AudioManager` (Franco, 2026-12-05), but no script and no dialogue played them.
- Each dialogue plays its sound with an inline tag at the word that names the sound: `[do AudioManager.play_sfx("tape_click")]`. The plugin (4.1.0) runs an inline tag when the typing reaches it. A `[wait]` and a `[do]` at the same place run in the order of the text.
- New public function `AudioManager.stop_sfx(sfx_name, fade_seconds)`. It stops all copies of one sound, with a short fade if `fade_seconds` is above 0. A new `play_sfx()` of the same sound cancels the fade. Reason: some files are longer than the text (the phone rings for 10 s, the alarm beeps for 4.5 s).

| Sound | Dialogue | Where it plays |
| --- | --- | --- |
| `alarm_clock` | `home/wake_up` | "Beep." It stops after `[wait=0.3]`: one beep, because the MC turns the alarm off. |
| `tape_click` | `home/answering_machine` | Each "Click." (start and end of the morning and the evening message). |
| `tape_hiss` | `home/answering_machine` | "Hiss." It fades out (0.2 s) at the last "Click." if it still plays. |
| `answering_beep` | `home/answering_machine` | At the start of Mum's recorded voice, before her words (Daniel chose it). |
| `tape_rewind` | `home/answering_machine` | "Whirr." (erase the message). |
| `phone_ring` | `home/answering_machine` | "It rings once." It fades out (0.15 s) when Mum answers. |
| `tower_clock` | `town_hall/late_for_work` | "strikes nine". The file has 9 strikes, 2 s apart, about 20 s. It goes on after the dialogue. |
| `shop_bell` | - | Replaced the same day: it plays on the two pub doors, not in a dialogue (see below). |
| `spray_can` | `roger/roger_day1_car` | "He sprays on three long lashes". |
| `laugh_loud` | `roger/roger_day1_car` | Roger's "Hehehe." (Daniel chose it). |
| `metal_scrape` | - | Not used. Its only place was `town_hall/roger_noise`, and Daniel does not want that dialogue or anything connected to it (D65). The file and its line in `SFX_PATHS` stay. |

- Timing: the balloon types 0.01 s per letter and stops 0.3 s after `.`, `?` and `!`. So a tag in the middle of a line plays almost at once. New `[wait]` tags, only where the sound must come before the text:
  - Morning call: `[wait=0.6]` after "Twice." The two short rings of the file then match "once" and "Twice", and Mum answers after about 2 s.
  - Evening call: `[wait=0.4]` after "It rings once." One ring, then Mum.
  - Mum's message (morning and evening): `[wait=1.1]` after the beep, before her words.
- When the player skips the typing of a line, all its tags run at once and a `[wait]` does not wait. So the alarm and the phone stop at once.
- The other sounds (`ui_click`, `dialogue_open`, `mood_up`, `mood_down`, `clock_tick`, `door_open`, `footstep`) were already used. They did not change.
- Tested (headless, the real `DialogueLogLine`, seconds from the start of the line): alarm 0.01 to 0.38, morning phone 0 to 2.13, evening phone 0 to 0.97, click 0 and hiss 0.4, beep 0 to 1.4 with the text at 1.1, rewind 0 to 2.7, tower clock 0.3, shop bell 0.1, spray 0 to 1.6, laugh 0.9 to 2.5. The main scene runs with no script error, and `wake_up` (it starts at the game start in a debug build) plays and stops its beep.
- **Check:** all these sounds play at 0 dB on the `SFX` bus. Tune them by ear in `SFX_VOLUME_DB`. "Somewhere above the roofs" can need a quieter `tower_clock`.
- The pub bell (2026-12-06, later). Daniel asked for it: `shop_bell` rings each time the player goes in or out of the Neon Padma.
  - `door.gd` has a new export `open_sfx` (group Sound, empty by default). It plays at the click on an open door, together with `door_open`, before a leave thought. `PubDoor` in `town_exterior.tscn` and `PubExit` in `pub_interior.tscn` have `open_sfx = "shop_bell"`.
  - On the way in, the bell rings when the paint of the transition fills the screen (Daniel asked for it: at the click it rang before the transition). `PubDoor` has `open_sfx_when_covered = true`. `LevelTransition` has a new signal `covered` (end of `cover()`, also when the transition is off). The door connects `AudioManager.play_sfx` to it once, because the door is freed with its level under the paint. On the way out (`PubExit`) the bell still rings at the click.
  - A closed pub door (outside the opening hours) does not ring.
  - The `[do]` tags of `shop_bell` are removed from `neha_day1_breakfast` and `leaving_without_breakfast`, so the bell does not ring twice. The text "The door bell rings" stays. In `leaving_without_breakfast` the bell now rings at the click, just before the thought.

### D67. An exported packed array has the default `PackedStringArray()`, not `[]`
**Status:** In code (2026-12-06), on the branch `ohdarling-experimental`. Not committed. Daniel found the fault in a playtest of the web build. It changes `dialogue_trigger.gd` (D65).
- Problem: in the web release, the thoughts of The Fog and The Storm (`thoughts/first_visit`) opened just after Play, in the mood clear.
- Cause: `dialogue_trigger.gd` declared its lists as `PackedStringArray = []`. An export of Godot 4.7.2 converts each scene for the build. The conversion lost each list value that a scene gives to a trigger. The editor reads the `.tscn` files, so a run from the editor did not show the fault. The emotions, the main menu and the graphics calibration were not the cause: the mood stayed clear.
- The builds of 2026-12-06 ignore these values:

| Trigger | Lost value | Effect in the build |
| --- | --- | --- |
| `town_v4` `FogFirstVisit` | `moods` fog | Opens in any mood, just after Play. |
| `town_v4` `StormFirstVisit` | `moods` storm | Opens in any mood, after the Fog thought. |
| `town_v4` `LateForWork` | `blocked_events` `CML_D1_MORNING1`, `skip_levels` Town Hall | Opens from 09:00 to 12:00 also after the Mayor's talk and inside the Town Hall. |
| `home_interior` `FrontDoorThought` | `blocked_events` `HOME_D1_took_pill` | Opens also after the pill. |
| `pub_interior` `LeaveHungryThought` | `blocked_events` `NEHA_D1_breakfast` | Opens also after the breakfast. |

- Fix: the default of each list in `dialogue_trigger.gd` is `PackedStringArray()`. The `.tscn` files did not change.
- Tested:
  - A clean export keeps all 6 values. With `[]`, a clean export loses them.
  - A comparison of all 54 scenes of the project and the exported pack: on the nodes, only these 6 values were different. The build does not store some other properties, but they are default values, and the nodes have the same values.
  - The 45 `.dialogue` resources are the same in the project and the build.
  - The trigger test on the exported data: the start opens only `wake_up`, and the Storm thought opens when the mood becomes storm.
  - In the browser (web release, clean export), Play opens `wake_up`.
- **Export cache.** Godot keeps the converted scenes in `.godot/exported/`. It converts a scene again only when the `.tscn` file changes, not when a script changes. So an export after this fix, on a computer that exported before, still uses the old scenes and still has the fault. Delete the folder `.godot/exported/` once before the next export (it is only a cache, and the export makes it again). Each person who exports a build must do this.
- Rule: for an `@export` of a packed array, write the default with the constructor (`PackedStringArray()`), not `[]`. `Array[Vector2i] = []` (`hours`) kept its values in the same test. The plugin `addons/dialogue_manager` uses `= []` in its resources, and they are not affected.

### D68. Semi-fixed camera: place presets, camera zones, dialogue framing
**Status:** In code (2026-12-07), only on the branch `daniel` (experimental). Not committed. Daniel asked for it. This changes D31. T04 has no owner: tell the T04 owner.
- The camera is "semi-fixed". Each place has one fixed zoom. The player changes it with the wheel only a little. The zoom is a product of layers, each one smooth with its own speed:

```
zoom = preset.zoom  x  (1 + wheel)  x  (1 + move_open)  x  dialogue
```

| Layer | Value | Changes when |
| --- | --- | --- |
| `preset.zoom` | The fixed zoom of the place | The player enters or leaves a `CameraZone` |
| `wheel` | From `-wheel_in` to `+wheel_out` of the preset | The mouse wheel, only in `EXPLORATION` |
| `move_open` | 0 at rest, 3% at walk speed, 8% at jog speed | The speed of the player body |
| `dialogue` | 0.8 in `DIALOGUE`, else 1 | The game state |

- `CameraPreset` (`scenes/camera/camera_preset.gd`) is a Resource: `zoom`, `wheel_in`, `wheel_out`, `look_distance`. The files are in `data/camera/` (D08):

| File | Zoom | Wheel in / out | Look | Used in |
| --- | --- | --- | --- | --- |
| `outside.tres` | 1.0 (view height 13.6 m) | 15% / 15% | 3.5 m | The default of the camera (the town) |
| `interior_large.tres` | 0.85 | 15% / 10% | 2.5 m | Town Hall: 3 floors and the archive |
| `interior_medium.tres` | 0.7 | 15% / 10% | 2.0 m | Home (2 floors), pub |
| `interior_small.tres` | 0.55 | 10% / 10% | 1.0 m | Roger's shelter |

- `CameraZone` (`scenes/components/camera_zone/`) is an `Area3D` with a `preset` and a `camera_priority` (the name `priority` exists already in `Area3D`). While the player is in it, the camera uses its preset. It calls `enter_zone()` and `leave_zone()` on the group `player_camera`, also when a door removes its level. With no zone, the camera uses `default_preset`. If zones overlap, the highest `camera_priority` wins, then the newest.
- Each interior floor has one `CameraZone` (8 in total) at the position of its `InteriorZone`, 1.5 m larger on each side, so the player at a door is inside. Reason for a new component and not an export on `InteriorZone`: one job for each component (D10), and a zone can be anywhere, also in the town.
- The wheel value is relative. It stays when the place changes, and it is clamped to the range of the new preset. The old full range (0.45x to 1.4x) is gone. The largest game zoom is about 1.24, below the 1.4 that `far_view_height` expects (D58).
- The zoom change at a door is smooth, not a jump. The paint covers the screen for a short time (D56), so the player sees the end of the zoom.
- Dialogue: the look offset goes to zero and the camera zooms to 0.8x. `InteractionComponent.interact()` calls `set_dialogue_focus(point)` on the group `player_camera` after `GameManager.start_dialogue()`, with the centre of its target mesh. The view centre moves to the middle between the player and that point, at most 4 m (`dialogue_max_offset`). A dialogue without a click (a `DialogueTrigger`) centres on the player. No manager changed.
- The dialogue box covers the right part of the screen (the panel of `dialogue_balloon.tscn` starts at 64% of the width, its soft edge at 50%). So in a dialogue the camera also moves to its right by half of `dialogue_box_width` (0.4 of the view width): the centre of the dialogue view is at 30% of the screen width, the middle of the free part. Added on 2026-12-07 after Daniel's first test: the pair was in the middle of the whole screen, next to the box. If the layout of the balloon changes, change `dialogue_box_width` on the camera.
- Movement: the camera reads the flat speed of the player body (group `player`) in `_process()`. The player is not a manager (D05). The opening is slow (`move_smooth` 1.5), so a tap on Shift changes little. If `SPEED` or `JOG_SPEED` in `player.gd` change, change `walk_speed` and `jog_speed` on the camera too.
- Removed exports of `PlayerCamera`: `zoom_min`, `zoom_max`, `look_distance`. `jump_to_game_view()` now goes to the zoom of the place (the game starts in the home, D64).
- A new camera feature is one more factor in the product, or a new field in `CameraPreset`. Not done: mood effects (storm sway, fog pull-back), zones in the town.
- Tested headless (a temporary scene, removed): 43 checks, and 6 more for the dialogue box shift. The wheel limits, the zone order and priority, a freed zone, the dialogue centre, the speed curve, the 8 zones, and the real main scene (each interior, back to the town, a real click dialogue).
- **Check:** all numbers are first values. Tune them by eye in the Inspector. With the paint bake on (off in all presets, D60), a tile is soft when the camera zooms in, and the interiors are now always zoomed in.
- Design and plan: `docs/superpowers/specs/2026-12-07-dynamic-camera-design.md` and `docs/superpowers/plans/2026-12-07-dynamic-camera.md`.

### D69. The dialogue balloon has short animations
**Status:** In code (2026-12-07), only on the branch `daniel` (experimental). Not committed. Daniel asked for it: snappy, clean and fast, not smooth. It changes `scenes/ui/dialogue_ui/dialogue_balloon.gd`, a shared file of T02: tell the UI owner. The `.tscn` file did not change.
- Before, the balloon appeared and disappeared in one frame, and the log jumped to each new line.
- All values are exports of the balloon, group "Animation". A time of 0 turns that animation off.

| Moment | What happens | Export | Value |
| --- | --- | --- | --- |
| Open | The panel, its soft edge and the portrait slide in from the right and fade in. Fast start, hard stop. The first line types at once. | `open_time`, `slide_distance` | 0.18 s, 60 px |
| New line | It fades in while it types. The log glides up to it. | `line_fade_time`, `scroll_speed` | 0.1 s, 22 |
| Options | They fade in one after the other. CONTINUE fades in too. | `option_fade_time`, `option_stagger` | 0.08 s, 0.03 s |
| Other speaker | The portrait dips to dark and comes back with the new picture. | `portrait_swap_time` | 0.12 s |
| Close | All slides out to the right and fades. | `close_time` | 0.12 s |

- The slide moves the whole `CanvasLayer` (`offset`). The camera moves to its right when a dialogue opens (D68), so the panel and the world move in the same direction.
- Close: `GameManager.end_dialogue()` runs first, so the state changes at once and the camera goes back while the panel leaves. The balloon takes no input while it closes. A new dialogue can open during these 0.12 s: the two balloons overlap for a moment.
- The open tween starts two frames late. The frame that makes the balloon can be long, and a tween that starts in it ends at once.
- The log glides only until it arrives, so the player can still scroll up.
- "Dialogue" includes thoughts. All of them open through `GameManager.start_dialogue()` and use this balloon: clicks on NPCs and objects, `DialogueTrigger`, and doors. So all have the animations.
- A dialogue cue (`[#cue=...]`): the balloon slides out before the cue (`close_time`) and slides in after it (`open_time`).
- Tested headless (temporary scenes, removed): 12 checks for the open, the options and the close, and 8 checks for the cue and the close after it. The main scene starts with no script error.

### D70. The MC looks at the cursor: `HeadLook`
**Status:** In code (2026-12-07), only on the branch `daniel` (experimental). Not committed. Daniel asked for it. It changes the shared files `character_model.gd` (two new public functions) and `player.tscn` (one new node): tell the owners (T03).
- `scenes/components/head_look/` is a new component. The player has it as the node `HeadLook`, with `model` set to `Model`.

| Situation | What the MC does |
| --- | --- |
| He stands, the cursor is up to 60° to the side (`head_limit`) | Only the head turns to the cursor. |
| He stands, the cursor is farther to the side and calm for 0.3 s (`body_turn_delay`) | The model turns to the cursor, with steps. The head stays on the cursor. |
| He walks or jogs | The model follows the walk direction (`CharacterModel`). The head looks at the cursor up to 60°. Above 100° (`walk_give_up_angle`) the head looks forward. |
| The cursor is on him (the mouse ray is nearer than 0.6 m to his body, `near_distance`) | The head looks forward. |
| Not in `EXPLORATION` (a dialogue, a thought, the pause, the main menu) | The head goes back to forward. |

- No new animation. The component uses the built-in `LookAtModifier3D` of Godot (work rule 7). At the start it finds the `Skeleton3D` of the model, adds the modifier for the bone `head` and a target point, and then only moves the target point. The modifier turns the bone on top of the animation.
- The head turns left and right only (`use_secondary_rotation` off). The direction goes to the ground point under the cursor.
- Below 8° of head turn the influence of the modifier goes to 0, so the head movement of the idle animation shows when he looks forward.
- `CharacterModel` has two new public functions: `get_speed()` (the real speed) and `turn(angle, delta)`. `HeadLook` turns the model only while it stands, and `set_motion()` turns it only while it moves. The NPCs do not call the new functions.
- The node reference `model` in `player.tscn` comes from a Godot tool run. A scene that Godot saves from a script loses its UIDs, so only the new lines went into the original file.
- The body turn (changed the same day, after Daniel's first test: the model slid, and it followed a fast cursor):
  - No clip for a turn in place exists (the MC has 9 clips, the UAL library 43). So the model steps with the walk animation: `CharacterModel.turn()` gives the turn speed, and `set_motion()` shows it as a walk speed (turn speed x `turn_step_radius` 0.3 m, at most `turn_step_max` 1.0 m/s).
  - The turn starts slowly and stops slowly (a critically damped spring, `body_turn_time` 0.45 s, at most `body_max_turn_speed` 240° in each second). Before, it started at its top speed (472° in each second for a turn of 120°).
  - The turn starts only when the cursor is calm: it goes around the MC slower than `cursor_calm_speed` (120° in each second) for `body_turn_delay`. A fast cursor during a turn does not change the turn: the model goes to the last calm cursor place. A good turn is more important than an exact one.
- Tested headless (temporary scenes, removed): 10 checks for the head (35° left and right with the body still, the cursor on the character, the pause), then 7 checks for the body turn (slow start, speed limit, steps during the turn and none after it, no turn for a cursor that circles at 400° in each second). The main scene starts with no script error.
- **Check:** not tested: the head while the MC walks. All numbers are first values. Tune them by eye in the Inspector.
- Later: the head can look at the NPC in a dialogue, and NPCs can get the component to look at the player.

### D71. The game has its own mouse cursor: `GameCursor`
**Status:** In code (2026-12-08), only on the branch `daniel` (experimental). Not committed. Daniel chose the look ("just use 1 for now"), so the pictures can change. It changes the shared files `interaction_component.gd` (T06) and `town_v4.tscn`: tell the owners.
- Two cursors: a cream wedge with a hard dark shadow (normal), and a diamond eye with the same shadow (the mouse is on an object that the player can use now).
- The pictures are SVG files (text, 32 x 32 px): `art/ui_components/cursors/cursor_normal.svg` and `cursor_hover.svg`. Godot imports an SVG as a texture, so there is no binary file. To change the look, edit the SVG or replace the texture in the Inspector.
- `scenes/ui/game_cursor/game_cursor.tscn` (`GameCursor`) is one node in `town_v4.tscn`. It uses the built-in `Input.set_custom_mouse_cursor()` (work rule 7). Exports: the two textures and their hotspots (the tip of the wedge, the centre of the eye).
- The hover cursor replaces the picture of the arrow shape. Reason: the world is in a `SubViewportContainer` (D61), and a `Control` under the mouse sets its own cursor shape. With one shape, the cursor is right on each `Control` and in each viewport.
- `InteractionComponent` decides what "hover" is: the mouse is on it, the state is `EXPLORATION`, nothing blocks it, and the player is in range. These are the rules of the hover overlay. It calls `set_hover(instance_id, on)` on the group `game_cursor`. It also gives the hover back when a door removes its level.
- A scene without a `GameCursor` uses the system cursor. `GameCursor` gives the system cursor back when it leaves the tree.
- Not in `project.godot` (Display > Mouse Cursor) on purpose: that file belongs to the lead, and the setting has only one picture.
- Tested headless (a temporary scene, removed): 16 checks. Two sources, a real `InteractionComponent` (mouse on and off, a block, out of range, freed while hovered). The main scene starts headless and in a window with no script error.
- **Check:** nobody saw the cursor in the game yet. Not tested: the web build, a HiDPI screen (the picture is 32 px), the highlight key (Ctrl) does not change the cursor.
- **Pointer hand (2026-12-08, later).** Daniel asked for it. A third picture, `cursor_interact.svg` (a pointing hand with the same shadow), replaces the system pointing hand: `GameCursor` sets it once for the shape `CURSOR_POINTING_HAND` (`pointer_texture`, `pointer_hotspot`). Each `Control` that asks for that shape gets it, with no change in the UI files: the dialogue options and LEAVE, the menu options, the HUD buttons, the phone, the guide, the journal. The other shapes (for example the forbidden sign on a locked option) are still system cursors. Not seen in the game yet.
- **Highlight cursor (2026-12-08, later).** Daniel asked for it. A fourth picture, `cursor_highlight.svg` (the wedge of the normal cursor in the gold of the highlight; first a four-point spark, replaced the same day because Daniel wanted it nearer to the normal cursor), shows while the player holds the highlight key (the action `highlight_interactables`: Ctrl or the right mouse button, D11) in `EXPLORATION`. On a usable object the eye wins. `GameCursor` reads the action in `_input()` (so it sees the release when the UI handles the input), drops it when the window loses focus, and listens to `GameManager.state_changed`. It reads the same action as `InteractionComponent`, but the two do not talk. Tested headless (a temporary scene, removed): 10 checks. Not seen in the game yet.

### D72. The click walk shows a splash of paint on the ground: `MoveMarker`
**Status:** In code (2026-12-08), on the branch `move-marker`. Not committed. Daniel asked for it. It changes `player.gd` and `player.tscn` (T03, the click walk of broninx): tell the owner.
- A left click on the ground shows a splash of paint on the clicked point: a gold drop in the centre, and six cream strokes that shoot outward from it, over a dark underpaint. It has the painted look of the game. The colours are those of the game cursors (D71).
- Daniel chose an object in the 3D world, not a 2D picture over the paint filter. So walls hide the marker, and the paint filter puts its brush strokes over it.
- History of the same day: first a flat `Sprite3D` with a picture in the cursor style (a square ring with a gold centre, with a pulse). Daniel then asked for a painted look with brush strokes in the animation, and chose the splash from 5 proposals (brush ring, dabs, cross, swirl, splash). The picture file is removed.
- `scenes/components/move_marker/` is a flat `MeshInstance3D` (a `PlaneMesh` of 1 x 1 m, scaled by `size`), 3 cm above the ground. No physics body, so it takes no click (D42).
- `move_marker.gdshader` (spatial, unshaded) draws the splash without a texture. Reason for a shader: no built-in node makes rough edges that change, or a stroke that paints itself. A noise moves the edges, and the noise changes `boil_fps` times each second (4), like the boil of the paint filter (D33). The strokes have bristle lines.
- The script animates only four shader values. At the click, `progress` goes from 0 to 1 in `paint_time` (0.22 s): the gold drop grows, with a small pop. The drop then stays. The strokes loop while the marker shows (a looped tween): `ray_progress` paints them outward (`paint_time`), they stay (`hold_time`, 0.4 s), then `fly` makes them fly off outward and fade (`fly_time`, 0.3 s), and the loop starts again. One loop is about 0.9 s. At the end, `opacity` fades the whole marker in `fade_time` (0.2 s), and the loop goes on during the fade.
- First the strokes painted only once and stayed. Daniel said that they must pulse as in the proposal, so the loop was added the same day.
- Each click sets a new `seed` and a new `angle`, so no two splashes are the same.
- The look is in the material of the node (`Material Override` in the Inspector): the colours, the sizes of the drop and the strokes, `roughness`, `bristles`, `boil_fps`. The dark underpaint is moved to world +X, the lower right of the screen (the camera looks from the south-east), like the shadow of the cursors.
- The marker is a child of `player.tscn` with `top_level` on, so it does not move with the MC. Reason: the player owns the click walk, and each scene with the player gets the marker. `player.gd` calls `show_at(point)` in `_walk_to_click()`, and `hide_marker()` when the action queue is empty or replaced (arrival, a WASD key, a state that is not `EXPLORATION`, a click on an object).
- A click on an object or a person shows no marker. The eye cursor already shows that target.
- The marker is on the clicked point, also when the MC can only reach a place near it.
- `size` is 0.6 m (Daniel asked for a small marker). The strokes end a little before the border.
- Tested headless (two temporary scenes, removed): the marker alone (paint, hold, fly-off, a new click during a fade, a new seed, and later two full stroke loops with the drop in place) and with the player (a ground click, `cancel_actions()`, arrival, the `DIALOGUE` state). Pictures of a windowed run with the Compatibility renderer showed the right colours, the rough edges, the boil and the fade. Not seen in the game with the paint filter yet.
- **Check:** not tested in the web build.

### D73. The dialogue balloon is painted: brush strokes, a gold line, a new CONTINUE
**Status:** In code (2026-12-08), on the branch `move-marker`. Not committed. Daniel asked for it. It changes the shared files `scenes/ui/dialogue_ui/dialogue_balloon.gd` and `.tscn` (T02, and the portrait of T05): tell the owners. It changes the open and close of D69.
- Daniel's rule: the shape and the way the balloon works stay. The panel (64% to 100% of the width), the portrait, the log, the options, the text, the input and the sounds did not change. Only the look and the motion changed. He chose from animated mockups: variant 1 ("Brushed in") with the CONTINUE and the gold line of variant 4.
- Three small canvas shaders in `scenes/ui/dialogue_ui/paint/` draw the paint. Reason for shaders: no built-in node makes a rough edge that changes, or a stroke that paints itself. The script only animates their `progress` value, and gives them their size in pixels (so the brush marks keep their size in each window).

| Node | Shader | What it shows |
| --- | --- | --- |
| `PaintBackground` (it was `Fade`) | `balloon_paint.gdshader` | The dark panel, made of many brush strokes (see below). The rect goes from 50% to 100% of the width, because the rough left edge needs space. The `Panel` has an empty style now. |
| `Divider` (new, between the log and CONTINUE) | `paint_line.gdshader` | A gold dry-brush line. It paints itself at the end of the open. |
| `ContinueButton/Underline` (new) | `paint_line.gdshader` | A gold line under the word. A hover paints it (`underline_time`, 0.1 s). |
| `ContinueButton/Splash` (new) | `paint_splash.gdshader` | The paint splash of the move marker (D72), small. It loops by itself. |

- The background is made of brush strokes (Daniel asked for it the same day; the first version had three broad vertical strokes). Two layers of strokes, one almost level and one that leans, in a grid of spaces of `stroke_size` (250 x 140 px). Each stroke has its own place, turn, size, tone and bristle lines. At the open, each stroke paints itself along its length, with a ragged head and a light wet rim. The strokes start from the top to the bottom, a little from the right to the left, and a little by chance (`stroke_duration` 0.38 of the open for one stroke). At the end a flat layer closes the gaps. The strokes stay visible in the open panel (`stroke_contrast` 0.03, `bristles` 0.8, `warmth`). A stroke must fit in its space and the 8 spaces around it, or it shows a straight cut: keep this in mind when you change the sizes or the turns in the shader.
- The text has more room at the left: the left margin of `Panel/Margin` is 76 px (it was 40), because the rough edge and the gold line use the first pixels of the panel.
- Cost: each pixel of the panel looks at 18 strokes. Not measured. If it is slow on a weak GPU or in the browser, make `stroke_size` larger or remove one layer.
- Other details in `balloon_paint`: bristle tails at the left edge, a boil of the edge (`boil_fps` 3, `boil_amount` 4 px), a few spatter dots at the left of the edge, and a thin gold dry-brush line inside the edge. Each one has a uniform, and 0 turns it off.
- CONTINUE has no red box now. It is the word, the splash at its left, and the gold line on a hover. The text is gold on a hover. It pops in (`continue_pop_time` 0.14 s, from `continue_pop_scale` 0.75).
- Changed values of D69: `open_time` 0.3 s (it was 0.18: the strokes need a little more time to read), `close_time` 0.16 s (0.12), `slide_distance` 0 px (60; first 30, then Daniel asked for no slide: the panel only appears with the paint strokes). New: `content_fade_start` 0.45: the text and the portrait start to show when the paint is that far. At the close the paint goes away backward.
- 2026-12-08, later: Daniel asked for transitions that last twice as long. `open_time` is 0.6 s and `close_time` is 0.32 s. The other times did not change. A new dialogue can open during the close, so the two balloons can now overlap for 0.32 s (D69).
- CONTINUE is bold: a `FontVariation` with `variation_embolden` 0.9 on the button. It has no base font, so it makes the default font of the game thicker. **Check:** when the game has a real font file with a bold weight, use that weight instead.
- The paint materials are local to the scene (`resource_local_to_scene`), because two balloons can overlap for a moment (D69), and each needs its own `progress`.
- The new nodes ignore the mouse, so the clicks on the panel, the options and CONTINUE work as before.
- Tested headless (a temporary scene, removed): the new nodes exist and ignore the mouse, the paint goes from 0 to 1 at the open, CONTINUE shows after the first line, a hover paints the underline and the end of the hover removes it, CONTINUE gives the next line with 2 options, key 2 chooses, the dialogue ends in `EXPLORATION`, and the balloon is freed. Pictures of a windowed run (1080p, Compatibility) showed the strokes in progress, the open panel, the hover and the options. Not seen in the game yet.
- **Check:** not tested in the web build, at the 720p render resolution, or with a dialogue cue.

### D74. Fonts: Poppins for the game, Playfair Display for the dialogue balloon
**Status:** In code (2026-12-08), on the branch `move-marker`. Not committed. Daniel asked for it. It changes `project.godot` (a new section `[gui]`): tell the lead. After a pull with this change, reload the project in Godot.
- Before, the game had no font file. All text used the default font of Godot.
- Daniel first asked for Playfair Display for the whole game. Then, the same day: Playfair Display only in the dialogue balloon, and Poppins for the rest.

| Where | Font | How |
| --- | --- | --- |
| The whole game (menus, HUD, settings, journal, debug panel) | Poppins | `project.godot`: `gui/theme/custom_font` is `art/fonts/poppins/Poppins-Regular.ttf`, and `gui/theme/custom` is `art/fonts/game_theme.tres`. The theme has only fonts: the default font, and the real bold, italic and bold italic files for `RichTextLabel`. |
| The dialogue balloon (lines, names, options, CONTINUE) | Playfair Display | The theme of the `Panel` in `dialogue_balloon.tscn` has `default_font`. A theme with a default font gives it to each control under it, so the game font does not reach the balloon. |

- These are the built-in ways of Godot: two project settings and a `Theme`. No UI scene has its own font, so no other scene changed.
- The files are from Google Fonts (SIL Open Font License 1.1, free for games). `art/fonts/CREDITS.md` has the source and the license, and each `OFL.txt` is next to its files.
- Poppins has one file for each style (4 files: regular, bold, italic, bold italic). Playfair Display has variable fonts: one file has all weights from 400 to 900 (2 files: upright and italic). The names of the Playfair files do not have the `[wght]` of the source names, because `[` and `]` can give problems in a resource path.
- Bold and italic use the real shapes of the fonts, not shapes that Godot makes. In the balloon: `art/fonts/playfair_bold.tres` and `playfair_bold_italic.tres` are `FontVariation` resources with the weight 700 (`variation_opentype`, the tag `wght`), and the balloon theme sets them for `[b]`, `[i]` and `[b][i]`. CONTINUE uses `playfair_bold.tres` (D73; before, a `variation_embolden` of the default font).
- The inner voices (The Fog, The Storm) and the other `art/fonts/*.tres` did not change. They still use fonts of the computer. **Check:** the web build has no fonts of the computer, so these need font files too.
- Playfair Display has old-style figures: the digits have different heights ("1.", "2." in the options). Daniel keeps them.
- The first import after the change prints errors one time ("No loader found", "Error loading custom project font"), because the fonts are not imported yet at that moment. The second start has no error.
- Tested headless (a temporary scene, removed): outside the balloon a `Label`, a `Button` and a `RichTextLabel` have Poppins, with Poppins Bold and Poppins Italic. In the balloon, CONTINUE, the four fonts of a log line and an option have Playfair Display. Pictures of a windowed run showed the balloon, the main menu, the settings, the HUD and the journal, with no text that is cut. Not seen in the game yet.
- **Check:** not tested in the web build.

### D75. Click walk: the MC walks to a click, and a double click makes him jog
**Status:** In code (2026-12-08), in `main` (pull request #10, made on the branch `broninx-experiments`). It answers Q4. It changes the shared files `player.tscn` (one new node, one new export value) and `interaction_component.gd` (T06): tell the owners.
- The MC has two ways to move in `EXPLORATION`. WASD and Shift did not change (D30).

| Input | What the MC does |
| --- | --- |
| Left click on the ground | He walks to that point, around walls and furniture. |
| Left click on an object or a person | He walks near it. Then the interaction starts by itself. |
| Double click | The same, but he jogs (`JOG_SPEED`, 4.0 m/s). |
| A new click | It replaces the walk in progress. |
| A WASD key, or a state that is not `EXPLORATION` | The click walk stops. The keys win. |

- **Queue.** The click walk is a queue of `PlayerAction` items (`scenes/characters/player/player_action.gd`): `MOVE`, then `INTERACT`. The MC does them in order. Public functions of `player.gd`: `walk_to(point)`, `approach(interaction)`, `cancel_actions()`, `has_actions()`. Reason for a queue: "walk there, then use it" is two steps, and later steps (sit, pick up) can use the same queue.
- **Click on an object.** `InteractionComponent` calls `approach(self)` on the node of the group `player` (it checks `has_method`, so a scene with another player still works). The MC walks to `approach_distance` from the centre of the object (1.6 m in `player.tscn`), or to the `interaction_range` of the object if that is smaller. Then he calls `try_interact()`, which checks all the rules (state, blocks, range). If a wall or a counter stops him sooner, the interaction still starts when he is in range. If he is not in range, nothing happens. An object with range `0` has no walk.
- **Click on the ground.** `player.gd` reads the click in `_unhandled_input()` and casts the ray in the next physics frame (D07). It does not mark the event as handled, because the `InteractionComponent` under the mouse must still get it. The ray passes walls and roofs (at most 8 surfaces). It takes the first ground (a surface that points up) that the MC can reach. If he can reach none, it takes the first ground, and the path ends at the nearest place he can reach.
- **Marker.** A click on the ground shows a splash of paint on the target (`MoveMarker`, D72). D72 has the lower number, but the click walk is older: the marker was made for it.
- **Path.** `LevelNavigation` (`scenes/components/level_navigation/`, a child of `player.tscn`, group `level_navigation`) makes the navigation mesh at runtime, from the static collision of the level, when the `LevelLoader` sends `level_changed`. It uses the built-in `NavigationServer3D` and the built-in mesh bake (work rule 7). The bake runs on a thread (the town: about 4 seconds). The mesh of each level is kept for the session. Values: cell 0.1 m, agent radius 0.3 m, height 1.7 m, step 0.3 m.
  - Reason for no `NavigationRegion3D` in the level scenes: no level scene has to change (other people own them), and the mesh always matches the models.
  - Until the mesh is ready, and in a scene without `LevelNavigation`, the MC walks in a straight line.
  - A walk that makes no progress for 0.5 s ends (a wall, or something in the way).
- **Double click.** Godot sends a double click as a normal click, then a click with `double_click = true`. So the MC starts to walk at the first click, and the second click only starts the jog. The second click never chooses a new target. Reason: the camera follows the MC, so the world moves under the mouse between the two clicks. The second click could miss a small object, or hit a different one and use it by mistake (found in the code review, shown in a test). The jog ends when the walk ends, at the next single click, or with a WASD key.
- Reason for the double click: it is the usual way to run in point-and-click games, and it needs no new key.
- **Limits.**
  - A click on an object that is already in range still makes the MC walk to `approach_distance` first.
  - Only a `StaticBody3D` is an obstacle for the path. The NPCs have no body (D27): the MC stops before them because of `approach_distance`. A body that a `ConditionGate` shows later is not in the mesh until the level loads again.
  - `LevelNavigation` sets the cell size of the default navigation map to 0.1 m. If NPCs walk later (T07), they use the same map: keep that cell size, or give them their own map.
  - The navigation region has no transform. It works because each level root is at the origin, with no rotation.
  - A bake that fails is kept too, so that level has no mesh until the game starts again.
  - The `LevelLoader` does not empty the queue when it moves the player to another level.
  - The game cursor shows the "usable" picture only in range (D71), but a far click works now.
- Tested headless (temporary scenes, removed): the walk to a ground point and around obstacles, the walk to an object and its use, the queue rules (a new click, a WASD key, a dialogue), the jog of a double click and its end, and the target of the second click (14 checks, of which 5 failed before the fix). The main scene starts with no script error. broninx tested the click walk and the double click in the game.
- **Check:** not seen in the game: the fix for the second click of a double click (double-click a small object from far away, at the centre and at the edge of the screen).

### D76. The main scene and the levels are in `scenes/world/`
**Status:** In code (2026-12-08), on the branch `broninx-experiments`. Not in `main` yet. broninx asked for it. It changes `project.godot` (the main scene path) and moves shared scenes: tell the owners (T08).
- Problem: the real game was in a folder named `test`. A new person could not find the main scene.

| Before | Now |
| --- | --- |
| `scenes/test/town_v4/town_v4.tscn` | `scenes/world/main.tscn` |
| `scenes/test/town_v4/levels/*.tscn` (5 levels) | `scenes/world/levels/*.tscn` |

- Only the place and one file name changed. No node changed. The root node of the main scene is still `TownV4Test`, and each scene keeps its UID.
- `scenes/test/` now has only the test tools (`graphics_benchmark`, `graphics_demo`, `render_scale`) and the temporary `_tmp_` test scenes.
- The older entries of this file say `town_v4.tscn` and `scenes/test/town_v4/`. Read them as `main.tscn` and `scenes/world/`. They did not change, because they are history.
- **Rule:** a level path is plain text in 18 places: `destination_scene` of each door (8), `start_level`, `menu_level` and `skip_levels` in the main scene, the three test tools, and `run/main_scene` in `project.godot`. Godot does not change plain text when a file moves. After a move, search the project for the old path.
- After a pull with this change: close the old scene tabs in Godot and reload the project.
- Tested headless (a temporary scene, removed): 21 checks. The main scene loads from the new path, the `LevelLoader` loads each of the 5 levels, and each of the 8 doors leads to a level that exists. The project starts with no script error. The scenes of the three test tools load.
- broninx tested the move in the game (2026-12-08): Play and the doors between the levels work.
- **Check:** `graphics_benchmark` stops with "a node of town v4 is missing". This is older than the move: it looks for the sun as a direct child of the main scene, and the sun is in `WorldView/World` (D61). Not fixed here.

### D77. `StoryCondition`: one script for the world rules, and `ConditionGate` reads events
**Status:** In code (2026-12-08), on the branch `t15-story-condition`. Not in `main` yet. broninx asked for it. It changes `ConditionGate` (T07): tell the owner.
- Problem: `ConditionGate` had the field `required_flags`. It looked for an autoload `StoryFlags` (T15) that does not exist, so a gate with a flag was always false. The story facts are already in `EventManager` (`data/events.json`, 31 events), but no gate could read them. Roger's places used only the hour.
- `StoryCondition` (`data/story/story_condition.gd`, a `Resource`) is the only script that checks a world rule: day range, hours (a list of ranges), moods, Distortion, `required_events`, `blocked_events`. API: `is_met()`, and `get_unknown_events()` for the editor. It reads the managers. It changes nothing and listens to no signal.
- `ConditionGate` gives its fields to one `StoryCondition` at each check. Its Inspector fields did not change, but one:

| Before | Now |
| --- | --- |
| `required_flags` (always false) | `required_events`: all these events must be true |
| | `blocked_events`: if one of these events is true, the gate is false |

- The gate also listens to `EventManager.event_changed` and `events_reloaded`. The Staging Rule did not change: an event that a dialogue sets applies when the dialogue ends.
- A name that is not in `data/events.json` gives a yellow warning on the gate in the editor.
- No level scene changed. No scene used `required_flags`. `StayGate` did not change.
- No autoload and no `project.godot` change. `EventManager` is the store of story facts for the world. A new `StoryFlags` autoload is not necessary for gates.
- This is step 1 of 4 of the design `docs/superpowers/specs/2026-12-08-npc-appearances-design.md` (NPC places from the story, not only from the hour). Steps 2 to 4 are not in code.
- Tested headless (a temporary scene, removed): 34 checks. 20 for `StoryCondition` (days, hours, midnight, moods, Distortion, events, unknown names) and 14 for the gates (an event opens and closes a gate, a blocked event, the Staging Rule, `invert`, the hours 12-13 and 14-7 of the level gates as before, `StayGate`, the editor warning). The project starts with no script error.
- The README text of T15 and the task table did not change.
- This check is closed (2026-12-09): the gates of Roger went away in D78, and broninx saw Roger in his 3 places in the game (D78, D80).

### D78. `NpcDirector`: one Roger, his place comes from data
**Status:** In code (2026-12-09), on the branch `t07-npc-director` (made from `t15-story-condition`). Not in `main` yet. broninx asked for it. It is task T07 and it changes 4 shared scenes (`main.tscn`, `town_exterior.tscn`, `roger_shelter_interior.tscn`, `roger_model.tscn`): tell the owners.
- Problem: Roger was 3 copies of `roger_model.tscn` in 2 levels, each with a gate for its hours. One person was 3 nodes, and only the hour decided where he was. A long story with more days and more paths cannot work in this way.
- This is step 2 of 4 of the design `docs/superpowers/specs/2026-12-08-npc-appearances-design.md`. Step 1 is D77.

| Part | File | Task |
| --- | --- | --- |
| `NpcSpot` | `scenes/components/npc_spot/` | A `Marker3D` with a `spot_id`, in the group `npc_spots`. |
| `NpcAppearance`, `NpcSchedule`, `NpcData` | `data/npcs/` | The rows of an NPC: spot, `StoryCondition`, dialogue, title. |
| `Npc` | `scenes/characters/npcs/npc.gd` | On the root of the NPC scene. `go_to_spot()` (D14) and `set_dialogue()`. It finds its `InteractionComponent` by itself. |
| `NpcDirector` | `scenes/components/npc_director/` | One node in `main.tscn` (`WorldView/World/NpcDirector`, group `npc_director`). |

- **The first true row wins.** A row has no level path: the NPC is in the level that has the spot. No true row: the NPC is not in the world.
- Roger's rows (`data/npcs/roger/roger_d1.tres`). The hours, the dialogue and the titles are the same as his 3 copies had.

| Order | `spot_id` | Hours | Title of `Roger day1.dialogue` | Level |
| --- | --- | --- | --- | --- |
| 1 | `town_mayor_car` | 12 to 13 | `car` | `town_exterior` |
| 2 | `town_shelter_front` | 7 to 12 | `start` | `town_exterior` |
| 3 | `shelter_bed` | 14 to 7 | `start` | `roger_shelter_interior` |

- When a change applies (Staging Rule):
  - A level loads: at once, in each game state.
  - The NPC stays at its spot and only the row changes: the dialogue changes at once.
  - The NPC arrives in the loaded level: only when the camera does not show the spot (`Camera3D.is_position_in_frustum()`, for the feet and the head). The director checks again each second.
  - The NPC leaves or moves: at the next level load. Until then it stays, with its old dialogue.
  - The last three are checked only in `EXPLORATION`.
- **What changed for the player:** before, at 12:00 Roger vanished from the shelter front and appeared at the car at once, also in view. Now he stays in front of the shelter until the next level load. At the car he stays after 13:00, as before (`StayGate` did that).
- The levels: the nodes `Npcs/RogerCar`, `Npcs/RogerOutside` (town) and `Npcs/RogerModel` (shelter) and their 3 gates are removed. The nodes `Npcs/TownMayorCar`, `Npcs/TownShelterFront` and `Npcs/ShelterBed` are the spots, at the same positions. `StayGate` stays in the project, but no level uses it now.
- A comment at the top of `Roger day1.dialogue` still names `RogerOutside`. It changes in step 3, with the hour checks of that file.
- Not in this step: the fields `idle_animation` and `leaving_title` of the design (no code reads them yet), the walks, Neha, the Mayor and the PR agent (step 3), the debug panel (step 4). T07 in the README also names `display_name` and `portrait`: not made, no code reads them.
- `scenes/test/npc_spot_check/` is a check tool. It reads all `NpcData` files and all levels, and it fails if a `spot_id` of a row is in no level or on two spots, or if a row has an unknown event name. Run it after a change of the spots or of the rows (the command is in the README).
- The director gives a warning for: an `NpcData` with no id or no scene, an unknown event name, a row with no spot id or no dialogue, a scene whose root is not an `Npc`, and a `spot_id` on two spots of the loaded level.
- Tested headless (temporary scenes, removed): 42 checks. 12 for the spot, the resources and `Npc`. 19 for the director with small test levels (each rule above, fast level changes, wrong data). 10 with the real levels and Roger's data (08:00, 12:30, 13:30, 14:30, 18:00; never two nodes). 1 with the real main scene (a change to the town under the paint). The spot check found 3 problems before the spots were in the levels and 0 after. The project starts with no script error.
- One of three test runs printed engine errors at `level_loader.gd` (`load_threaded_get`: "Attempting to initialize the wrong RID"). The same errors were seen in the tests of D76. They are not from the director. Cause not known.
- **Check:** the owner of T07 must agree. This ends D26 for Roger and replaces the T07 text of the README.
- Found in the review and fixed (2026-12-09): if the MC is in the town when the clock passes 12:00, Roger stays in front of his shelter with the title `start`. The start of `Roger day1.dialogue` sent `start` to `car` from 12 to 13, so a click on him there started the car scene at the wrong place. broninx agreed to remove that line from `~ start`. Now he says the "busy" line there. The car spot uses the title `car` directly, so the car scene did not change. This is the only change in a dialogue file. Tested headless (a temporary scene, removed): 3 checks, of which 1 failed before the fix (`start` at 12:30, `car` at 12:30, `start` at 18:00).
- broninx tested it in the game (2026-12-09): Roger in the morning, at the car after a level load at 12:00, in the shelter in the evening, and the "busy" line at the shelter after 12:00. All work.

### D79. The dialogue folders: `characters/`, `places/`, `thoughts/`, `test/`
**Status:** In code (2026-12-09), on the branch `t07-npc-director`. Not in `main` yet. broninx asked for it. It changes `project.godot` (the translation list), 4 levels, the main scene, the 4 NPC scenes and the place of all the dialogue files: tell the writers (T18 to T21).
- Problem: `dialogue/` had 13 folders with two meanings (a character or a place), two folders for the Town Hall (`town hall/` and `town_hall/`), one folder `places/` next to the folders of the places, a file name with a space and a capital (`Roger day1.dialogue`), and `test_characters/test_characters/`. The README said "one folder for each character".

| Before | Now |
| --- | --- |
| `chris/`, `mayor/`, `neha/`, `pr_agent/`, `roger/` | `characters/<the same name>/` |
| `roger/Roger day1.dialogue` | `characters/roger/roger_day1.dialogue` |
| `home/`, `neon_padma/`, `roger_shelter/`, `town_hall/` | `places/<the same name>/` |
| `town hall/` (2 files) | `places/town_hall/` |
| `places/pub_door.dialogue` | `places/neon_padma/pub_door.dialogue` |
| `places/town_hall_door.dialogue` | `places/town_hall/town_hall_door.dialogue` |
| `thoughts/` | `thoughts/` (no change) |
| `test_characters/test_characters/`, `test_characters/test_objects/` | `test/characters/`, `test/objects/` |

- 43 of the 45 files moved. No dialogue text changed. Only the `import` paths in 5 dialogue files and 3 comments that name `roger_day1.dialogue` changed. Each file keeps its UID (its `.import` file moved with it, and Godot wrote the new path in it).
- **Rule:** where a new file goes. A talk with a person: `characters/<name>/`. An object, a door or a thought of one place: `places/<place>/`. A thought of the MC with no place: `thoughts/`. A test: `test/`. Names in lower case, with `_`, no spaces.
- **Rule:** a dialogue path is plain text in 96 places: the scenes and `.tres` files (also in `_unused/`), the `import` lines of the dialogue files, and `translations_pot_files` in `project.godot` (43 paths). Godot does not change plain text when a file moves outside the editor (as in D76).
- The older entries of this file use the old paths. Read them with the table above. They did not change, because they are history.
- After a pull with this change: close the scene tabs in Godot and reload the project. A branch with changes in a dialogue file: Git follows the move, but look at the result of the merge.
- **The old NPC scenes.** `scenes/characters/npcs/roger.tscn`, `neha.tscn`, `mayor.tscn` and `pr_agent.tscn` moved to `_unused/scenes/characters/npcs/`. They were the greybox test NPCs of November (a mannequin and a test dialogue), not the characters of the game. The levels use `scenes/characters/npcs/models/*_model.tscn`. Only `graphics_demo.gd` still loaded two of them: it now loads `mayor_model.tscn` and `neha_model.tscn`.
- Not done: the folder `models/` has whole NPCs, not only models, so the name is not correct. A rename changes 3 levels and Roger's data. It waits for step 3 of the NPC design, which opens those scenes.
- `oh-darling-temp-chatgpt/` stays. It is the temporary folder of the `gittydot` plugin (enabled in `project.godot`). The plugin makes it again when it shows a diff.
- Tested headless (a temporary scene, removed): 10 checks, of which 9 failed before the move. The 45 files load from the new paths, the old folders are gone, the translation list has 45 files that exist, the 10 scenes have the same 30 dialogue links as before, 5 dialogues with `import` lines open, the old NPC scenes are gone. A script that looks for each quoted `res://` path of the project gives the same result before and after (7 old results, see below). The project starts with no script error, the spot check gives 0 problems, and the graphics demo runs 900 frames with no error.
- **Check:** the writers must agree to the layout. It was not asked before the change.
- **Check:** `characters/mayor/mayor_day1_morning.dialogue` is used by no scene. The Mayor's scene uses `characters/chris/`. The writers decide if it stays.
- **Check:** `scenes/components/interactables/npc.tscn` (the greybox NPC prefab) is now used only by files in `_unused/`. The README section "Add an NPC" still describes it.
- **Check:** the path script found 7 paths that were wrong before this change and are not fixed: the 4 scenes in `art/portraits/` point to `res://art/portrait/` (no `s`), `journal.tscn` points to 2 shaders that are not there, and `audio_manager.gd` names the folder `res://audio/music/stems/`.
- broninx tested it in the game (2026-12-09): the dialogues open as before.

### D80. The `NpcDirector` places all 4 NPCs, and a row chooses the talk by the clock
**Status:** In code (2026-12-09), on the branch `t07-npc-director`. Not in `main` yet. broninx asked for it. It is step 3 of 4 of the design `docs/superpowers/specs/2026-12-08-npc-appearances-design.md` (step 2 is D78). It changes shared files: `main.tscn`, `pub_interior.tscn`, `town_hall_interior.tscn`, the 4 NPC scenes, and 3 dialogue files of the writers (titles and comments only). Tell the writers.
- Neha, the Mayor (`CHRIS`) and the PR agent (`PR_AGENT`) have an `NpcData` file. The pub and the Town Hall have `NpcSpot` markers (`pub_counter`, `hall_mayor_office`, `hall_pr_desk`) at the place of the instances that were there. No level has an NPC instance now, with one exception (see below).
- **Rule:** the row chooses by the clock, the title chooses by the story. The title `start` of `roger_day1`, `neha_day1` and `chris_d1` read the clock and jumped. It is gone. Each router has one title for each part of the day, with only the event and evidence checks, and a row names it.

| NPC | Spot | Hours | Title |
| --- | --- | --- | --- |
| Roger | `town_mayor_car` | 12 to 13 | `car` |
| Roger | `town_shelter_front` | 7 to 9 | `route_morning` |
| Roger | `town_shelter_front` | 9 to 12 | `busy` |
| Roger | `shelter_bed` | 17 to 22 | `route_evening` |
| Roger | `shelter_bed` | 14 to 7 | `busy` |
| Neha | `pub_counter` | 7 to 10 | `route_morning` |
| Neha | `pub_counter` | 17 to 2 | `route_evening` |
| Neha | `pub_counter` | all other hours | `closed` |
| The Mayor | `hall_mayor_office` | 7 to 12 | `route_morning` |
| The Mayor | `hall_mayor_office` | 12 to 14 | `lunch` |
| The Mayor | `hall_mayor_office` | 14 to 17 | `route_afternoon` |
| The Mayor | `hall_mayor_office` | all other hours | `evening` |
| The PR agent | `hall_pr_desk` | always | `start` |

- No dialogue text changed. `route_morning` and `route_evening` are new titles in Roger's and Neha's files (the Mayor's file had its titles already).
- *2026-12-09: D81 changed which row a staying NPC takes (the last row of its place, not its old row).*
- **Rule:** a clock check stays in a title when it chooses a line for an NPC that stayed after its hours. An NPC leaves only at a level load (D78), so its old title must work at each hour. `car` and `busy` (Roger) and `closed` (Neha) keep their checks. `busy` got 2 jumps (7 to 9 and 17 to 22): a Roger that stayed gives the same talk as the old `start` gave.
- **Rule:** the NPC scenes have no dialogue of their own. The director gives it. So a scene cannot name a title that is not there.
- **The Mayor at the archive desk.** The design said that he stays as he is. But he used the title `start` of the Mayor's router. Decision: the director gives the dialogue of an NPC also to each other `Npc` of the level that comes from the same scene (a "double"). The director does not make and does not move a double. After the cue, the Mayor is still 2 bodies until the level loads again, as before.
- Neha stays at the counter in each hour (the last row). The street door is closed outside her hours, so only an MC who stayed inside sees her then, as before. The TODO in her file stays.
- Tested headless (a temporary scene, removed), 15 checks, 12 failed before the change:
  - Before the change, the test wrote down the first line of each old `start` (and of `car`) for each hour and each story state: 1632 cases.
  - After the change, each NPC gives the same first line as before, also when it stays in a place after its hours: Roger 4416 cases, Neha 2304, the Mayor 27648 (4 events and 3 states of the `harvest_flyer` evidence).
  - In the real levels: each NPC is at the place of its old instance, with the correct title. The pub has 1 `Npc`, the Town Hall has 3 (with the hidden double). The title changes at once when the hour changes. The double has the Mayor's title. The director has no warnings.
  - The 3 routers have no title `start`. The 4 NPC scenes have an `Npc` root and no dialogue.
  - The spot check gives 0 problems. The project starts with no script error. The graphics demo runs 900 frames with no error.
  - In 1 of 2 runs the test printed the known engine errors of the threaded level load in headless mode (`level_loader.gd:228`, see D78). The checks passed in the 2 runs.
- **Check:** the writers must know the new rule before they add a talk: a row in the data file, not a clock check in `start`.
- **Check:** open point 6 of the design is not decided: Roger is outside from 9 to 12 with only the `busy` line. The writers decide.
- **Check:** the folder `scenes/characters/npcs/models/` keeps its name (D79). A rename was not asked.
- broninx tested it in the game (2026-12-09): Neha in the pub in the morning and in the evening, the Mayor and the PR agent in the Town Hall, the Mayor at the archive desk after the stack, Roger in his 3 places. All work.

### D81. `DialogueTrigger` uses `StoryCondition`, the debug panel shows the NPC rows, and a staying NPC takes the last row of its place
**Status:** In code (2026-12-09), on the branch `t15-trigger-debug-panel` (made from `broninx-experiments`, which has D77 to D80 since 2026-12-09). Not in `main` yet. broninx asked for it. It is step 4 of 4 of the design `docs/superpowers/specs/2026-12-08-npc-appearances-design.md`, with the `Door` part (added later on the same day). It changes `core/debug_panel/debug_panel.gd`, the lead's file.
- **`DialogueTrigger`.** It had its own copy of the rule code (hours, moods, events). Now it fills one `StoryCondition` from its fields at each check, as `ConditionGate` does (D77). The fields in the scenes did not change, so no level changed. New fields: `min_day`, `max_day`, `min_distortion`. A trigger can now be for one day only, which the day-2 thoughts need.
- A mood name that is not a mood gives one warning. A trigger that has only such names never starts, as before.
- **`Door` (added later, 2026-12-09).** First broninx decided to leave it. Then broninx asked for it. The door fills one `StoryCondition` from its fields, as the trigger does. `open_hours` keeps its name, so no level changed (the pub door and the Town Hall door). New fields: `min_day`, `max_day`, `required_events`, `blocked_events`. The Inspector group is now "Open When". A door that the story closes starts its closed dialogue, with the reason. A door has one closed dialogue: with more than one reason, the dialogue file chooses the text. The door has no mood and no Distortion field: no door needs them.
- **The debug panel.** A new label at the end shows one line for each NPC: `ROGER: here, town_shelter_front > busy (next: town_mayor_car > car)`. The words are `here`, `away`, `waits` and `no row`. The `NpcDirector` makes the text (`get_debug_lines()`). The panel finds the director in the group `npc_director` and only shows the text, so it holds no game logic. The lines refresh with the other text, on `EventManager.event_changed`, and each second with a `Timer`: an NPC arrives and a level loads with no manager signal.
- **A defect of D80, found and fixed here.** The rule of D78 was: an NPC that must leave stays until the next level load "with the dialogue of its old row". When the clock jumps over a row (a dialogue or the debug panel moves it from 08:00 to 12:30 in one step), the old row was `route_morning`, so Roger outside his shelter gave the first-meeting talk at 12:30. Before D80 he gave the "busy" line. The test of D80 moved the clock hour by hour, so it did not see this.
- **Rule (it replaces the one of D78):** an NPC that stays takes the dialogue of the LAST row of its place. So the last row of each place must have a title that works at each hour. For Roger these are `busy` (outside and inside the shelter) and `car`. `NpcData.get_last_appearance_at(spot_id)` gives the row.
- Tested headless (a temporary scene, removed), 12 checks:
  - 5 checks of the behaviour of a trigger before the change (hours, moods, events, `once_event`, the game state) pass before and after.
  - The 3 new fields: failed before, pass now.
  - The debug lines of the director and the label of the panel, in the real town at 08:00 and after a jump to 12:30.
  - Clock jumps: for each start hour, each end hour and each state of Roger's 3 events (4416 cases), Roger gives the same first line as the routers gave before D80 (the record of D80). With the old rule 584 cases were wrong. Now 0.
  - The project starts with no script error and the spot check gives 0 problems. In 1 of 2 runs the test printed the known engine errors of the threaded level load in headless mode (D78).
- `Door`, tested headless (a temporary scene, removed), 11 checks: 5 of the hours before the change (no rule, a range, a range across midnight, 2 ranges) pass before and after. 6 for the new fields failed before and pass now (the first day, the last day, a required event, a blocked event, hours and an event together, a click on a door that an event closes starts the closed dialogue).
- broninx tested the door in the game (2026-12-09), with a test rule on the shelter door (`Required Events` = `ROGER_D1_met`, not committed): the door is closed before the talk with Roger and it opens after the talk. The shelter door has no closed dialogue, so a click on the closed door does nothing, as for each door with no closed dialogue.
- broninx tested the door hours in the game (2026-12-09), after the door change: the Town Hall door (08:00 to 18:00) and the pub door (07:00 to 10:00, 17:00 to 02:00) open in their hours, and they show their closed dialogue out of their hours.
- broninx tested it in the game (2026-12-09): the NPC lines in the F1 panel, Roger at 12:30 after a clock jump (the `busy` line, and `next: town_mayor_car > car` in the panel), the thoughts of day 1 that a trigger starts. All work.

### D82. The Inspector shows event names, mood names and dialogue titles as dropdowns
**Status:** In code (2026-12-09), on the branch `t15-inspector-dropdowns` (made from `broninx-experiments`). Not in `main` yet. broninx asked for it.
- Problem: a level maker typed event names, mood names and dialogue titles by hand. One wrong letter gives a rule that is never true or an empty dialogue.
- **Decision:** the built-in `_validate_property()` gives the Inspector the hint `PROPERTY_HINT_ENUM` and the list of names. A new helper, `InspectorHints` (`scenes/components/inspector_hints/`), has the lists: the events of `data/events.json`, the 5 moods, the titles of a dialogue file. 18 fields in 9 scripts are dropdowns now (the table is in the README).
- Not chosen: an editor plugin of our own. It needs a new plugin in `project.godot` and more code.
- No field name, no field type and no scene changed. The game reads the same text as before.
- `_validate_property()` runs only in a `@tool` script. New `@tool` scripts: `StoryCondition`, `NpcAppearance`, `DialogueTrigger`, `Door`, `EventSwitch`. The 3 node scripts return at the start of `_ready()` in the editor. `MoodPreset` and the glass rain use `@export_enum` and are not `@tool`.
- A title list follows the dialogue field of the same object: that field has a setter that calls `notify_property_list_changed()` in the editor. `Locked Title` of a `ConditionGate` uses the file of its `Interaction`.
- A name that is not in the list stays. The dropdown shows its text with no item selected. The warnings for an unknown event did not change.
- Tested in Godot 4.7.2 with a temporary scene in the headless editor (removed). It makes an `EditorInspector` for each object and reads the items of each dropdown. 21 checks, 20 failed before the change: the 10 event fields have the 28 events, the 3 mood fields have the 5 moods, the 5 title fields have the titles of the file, a title with no file is a text box, the list follows a new file, a name that is not in the list stays.
- The 5 levels and `main.tscn` open in the headless editor with no error. The project starts with no script error and the spot check gives 0 problems.
- **A defect of the first version, found and fixed the same day.** After broninx saved `town_exterior.tscn`, each door and trigger had new lines such as `required_events = PackedStringArray()`. Cause: Godot 4.7.2 cannot read the default of a field that is written as `= PackedStringArray()` (the default that the editor sees is null). A script that is not `@tool` hides this. A `@tool` script has the real empty list, which is not equal to null, so the editor saves it. `ConditionGate` had the same fault since D77.
- **Rule (it extends D67):** an exported `PackedStringArray` has NO start value. `= []` loses the values in an export (D67). `= PackedStringArray()` saves each empty list from a `@tool` script. Changed: 10 fields in `StoryCondition`, `ConditionGate`, `DialogueTrigger`, `Door`.
- Tested with a second temporary scene in the headless editor (removed). It saves the 5 levels, `main.tscn` and 2 NPC data files again and compares the lines. Before the fix: 58 new lines. After: 0 new lines, and no list with values is lost. A test scene with the 3 forms shows: with no start value, a filled list stays after a new pack of the scene, also in a script that is not `@tool`; with `= []` it is lost (this is the fault of D67).
- The NPC data files have 2 old lines with an empty list in each condition. The editor removes them at the next save of the file. They have no effect.
- Not in this change: the sound names (`Door.open_sfx`) and the spot ids of the NPC rows.
- broninx saw it in the Inspector (2026-12-09): `Dialogue Title` of an object of the home (`Interactables/Bed`) is a dropdown.
- broninx saw it in the Inspector (2026-12-09): `Required Events` of a door shows the events of `data/events.json`, and `Moods` and `Once Event` of the trigger `StoryTriggers/FogFirstVisit` are dropdowns. The game after the change: broninx played it for the door hours of D81.
- **Check:** `interaction_component.gd` (used by all) and `art/vfx/glass_rain/glass_rain.gd` (art) changed. Tell their owners.

### D83. More checks against typing errors: 2 dropdowns, editor warnings, events in the debug panel, a type warning and the project check
**Status:** In code (2026-12-09), on the branch `t15-editor-checks` (made from `broninx-experiments`). Not in `main` yet. broninx asked for it after D82.
- Problem: D82 stopped the typing errors in some Inspector fields. Other places had no guard: the names that a writer types in a `.dialogue` file, a title that a writer renames later, a door that can be closed and says nothing, and code with no type. A test of a door or an NPC row needed the full talk that sets its event.
- **Decision 1, 2 more dropdowns (as D82).** `Open Sfx` of a `Door` shows the sound names (the keys of `SFX_PATHS`, read from the script of `AudioManager`). `Spot Id` of an NPC row shows the ids of the `NpcSpot` markers. `InspectorHints` reads them from the text of the level files, so a new spot is in the list after a save of its level.
- **Decision 2, yellow warnings** with the built-in `_get_configuration_warnings()`: a title that is not in the dialogue file (`InteractionComponent`, `DialogueTrigger`, `Door`, `ConditionGate`), an unknown event (`DialogueTrigger` and `Door`, as `ConditionGate` had), a door with a rule in "Open When" and no `Closed Dialogue`, a door with `Max Day` smaller than `Min Day`. The fields got setters that call `update_configuration_warnings()`. An NPC row is a resource and has no warning icon: the `NpcDirector` (at the start of the game) and the spot check report a row with a title that is not in its file.
- A title of an imported file (`car/start`) is correct. An empty title and a missing file give no title warning.
- **A defect found by the test:** `ConditionGate` read the event names one time for each editor session. A new event of `data/events.json` got the warning "Unknown event" until the editor restarted, while the dropdown of D82 showed it. Now the 3 nodes use `InspectorHints.get_unknown_events()`, which reads the file again when it changes.
- **Decision 3, the debug panel** (`core/debug_panel/debug_panel.gd`, the lead's file): one tick box for each event, in a scroll box, and a `+1 day` button. A tick calls `EventManager.set_event()`. The panel now listens to `EventManager.events_reloaded` too. It calls only the public API of the managers.
- **Decision 4, a Godot warning for code with no type:** `debug/gdscript/warnings/untyped_declaration` = Warn (1) in `project.godot` (the lead's file). The setting name was read from Godot 4.7.2, not guessed. Level "Warn", not "Error": the game still runs. `addons/` is excluded by Godot's default rule. Counted with one test run at the level "Error" (then set back): 2 places in the project, both in `scenes/ui/sub_uis/journal.gd` (lines 133 and 313, a lambda with no return type). Not fixed here: the file has an owner.
- **Decision 5, the project check** (`scenes/test/project_check/`): one headless command reads the 45 dialogue files, the scenes and the text files. It checks the event, sound, mood, emotion and evidence names of the dialogue files, each manager and function name in them, the titles that the scenes use, and each quoted `res://` path. It also runs the NPC spot check (`npc_spot_check.gd` now has `run()`, and its own command still works). It prints the speakers with no portrait as a note, not as a problem.
- The 7 wrong paths of D79 are in the list `KNOWN_PROBLEMS` of the tool. They print as `OLD PROBLEM` and they are not in the count, so the check is `0 problems` today and a new wrong path is a problem. Not chosen: to count them (the check would be red from the first day, and people stop reading a red check) and to hide them (the owners must still fix them).
- Not chosen for the speaker names: a problem for each speaker with no portrait. MC, the inner voices and Chris have no portrait, and this is correct or not decided.
- No field name, no field type and no scene changed. All the code is for the editor, a test tool or the debug build.
- Tested in Godot 4.7.2 with 3 temporary scenes (removed):
  - Headless editor, 22 checks, 12 failed before the change: the 2 dropdowns, each warning with a wrong value and with a correct value, a title with an alias, a door with no rule, a new event that is known at once, and no new warning in the 5 levels and `main.tscn`.
  - Debug panel in the game, 9 checks. Before the change the tick boxes and the button were not there (3 checks failed, the other 6 could not run). Now all pass: a tick sets and clears the event, an event that the game sets ticks the box, a reset clears it, `+1 day` gives day 2 at the same time.
  - Project check, 19 checks. Before the change the tool was not there, so no check could run. Now all pass: each kind of wrong name gives its problem with the file and the line, a comment line and a correct text give none, and the real project gives 0 problems and the 7 old ones.
- The save-again test of D82 on the 5 levels, `main.tscn`, `door.tscn` and `dialogue_trigger.tscn`: 0 new lines. The 5 levels open in the headless editor with no script error. The import gives 0 errors, the project starts with no script error, the spot check gives 0 problems.
- broninx saw it in Godot (2026-12-09): the new part of the F1 panel fits the screen; a door with `Open Hours` and no `Closed Dialogue` gets the yellow triangle and its text; `Open Sfx` of `Doors/PubDoor` and `Spot Id` of a row of `roger_d1.tres` are dropdowns; the script editor lists the 2 warnings of `journal.gd`.
- **Check:** after a pull, each person must reload the project (`project.godot` changed).
- **Check:** the owner of `journal.gd` gets 2 new yellow warnings. `interaction_component.gd` (used by all) changed again.
- Not in this change: the door destination as a marker, the group names in one place, and a GitHub action that runs the project check on each pull request.
- **4 of the 7 old wrong paths are fixed (2026-12-09), broninx asked for it.** The 4 scenes in `art/portraits/` (`portrait_major`, `portrait_neha`, `portrait_pragent`, `portrait_roger`) had a picture path in `res://art/portrait/` (no `s`) and a picture id that no file has, so they did not load. The pictures are in `art/portraits/images/`. Each scene now has that path and the id of the `.import` file of its picture (the same ids as the dialogue balloon uses). No other file uses these 4 scenes. Tested headless (a temporary scene, removed): the 4 scenes failed to load before, and now each one loads with its picture. `KNOWN_PROBLEMS` has 3 items now: the 2 shaders of `journal.tscn` and the folder name in `audio_manager.gd`. broninx saw it in Godot (2026-12-09): `portrait_roger.tscn` opens with no error and shows the portrait.
