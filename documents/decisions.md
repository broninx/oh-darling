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
- **A release build ignores all input for now.** `GameManager` calls `new_game()` only in a debug build. A release build stays in `MAIN_MENU`, and world input works only in `EXPLORATION` (D07). The main menu (T02) fixes this. Until then, use a debug build.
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

### D33. Mood visuals: screen filters AND MoodPresets
**Status:** In code (2026-12-03). This replaces D16 and answers Q3.
- Both systems stay. Each one has a different job:

| System | Job | Values |
| --- | --- | --- |
| `art/shaders/mood_filter.tscn` | The 2D look: brush strokes (`painterly.gdshader`) and a colour pass. | `art/shaders/moods/<mood>_painterly.tres` and `<mood>_tint.tres` |
| `art/shaders/environment_controller.tscn` | The 3D weather: fog, rain, lightning. | `data/moods/<mood>.tres` (`MoodPreset`) |
| `art/shaders/painted_backdrop/` | The dark painted canvas in the void (on again since 2026-12-04, with a ragged edge of brush strokes that is fixed in the world, see D41). The wash under the strokes of the whole screen was removed on 2026-12-04. | `palettes` and `strengths` in the node |
| `art/shaders/distortion_filter.tscn` | The Distortion effects. Empty since 2026-12-03: the glass rain of storm was removed (it looked bad). Its files stay in `art/vfx/glass_rain/`. | - |

- The mood materials are `.tres` files (D08), so a designer can tune a mood without opening the shared scene `mood_filter.tscn`.
- `clear` is the calm centre (warm light, near the shader defaults). `overcast` is grey, cool and flat, with a light 3D haze.
- 2026-12-04, mood tuning (Franco asked for it): `overcast` and `fog` were too hard to read. Now `overcast` is about 60% as clear as `clear`, and `fog` about 40%: less 3D fog (`data/moods/`), less `flatten` and more contrast in the tints, less `soften` and `paint_over` in the strokes. `bright` was too harsh (tint saturation 3.0, brightness 1.5, glow 0.7). It now has the stroke values of `storm`, a little weaker, with its own warm colours and a soft tint (1.3, 1.12, 0.3). Its backdrop strength is 0.55. `storm` and `clear` did not change. A second pass the same day made `bright` calmer again (tint 1.15, 1.06, 0.2) and gave `overcast` and `fog` more visibility. The values are in the mood files. Then Franco set new values for `clear` (`underpaint_smear` 0, `edge_respect` 1.0, `paint_over` 0.137, `smear_cross_edges` 0.776, `impasto` 0.067, `boil_fps` 1.0). They are the reference. The other moods follow: the values that are off or at the maximum in `clear` are the same in all moods (`underpaint_smear` 0, `follow_edges` 0, `edge_respect` 1.0, `fine_strokes` 1.0, `smear_cross_edges` 0.776), and `impasto` and `paint_over` went up by the same step. Kept on purpose: the moving swirl and `angle_jitter` of `bright` and `storm` (their style), and `boil_fps` 0 in `overcast` and `fog` (still air, and the paint bake needs it, D41). With `boil_fps` 1.0, `clear` is not baked any more.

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

### D41. Baked paint tiles (test)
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
**Status:** Check
- Deadline: 2026-12-06. The prototype is day 1 of the story, playable from start to end. It is the vertical slice (T16).
- The full game is one in-game week, about 2 to 6 hours. (The example in D12 says 10 days. The number of days is not final.)
- Places: home, Town Hall, Neon Padma, Roger's shelter, and the streets with a part of the town outside.
- Reason: the time goes into dialogues and story. The professors said that good dialogue is our main effort.
- Rule: make a system only if the game uses it 3 or more times. Otherwise, use an `if` in the `.dialogue` file or a `ConditionGate`.
- The README has a "Prototype" column in the task list.

### D24. One town scene, no level loading
**Status:** Check
- All places are in `scenes/world/town.tscn`. Each place is a sub-scene with its own file, so each person edits only their place. Only the T08 owner edits `town.tscn`.
- Open map: the player walks between the places. There are no doors (Q8, chosen on 2026-11-25).
- Reason: level loading needs a `Main` scene, spawn points, a new game state, and the level in the save. The prototype does not need this.
- After the prototype, if the town is too big for 60 FPS, the doors can load a scene. A door then changes only the way it moves the player.

### D25. No save in the prototype
**Status:** Check
- The prototype does not save or load. The main menu has no Continue button.
- The code of `SaveManager` stays. Only `on_choice_made()` saves. The dialogue balloon must not call it in the prototype.
- In a debug build, `GameManager.new_game()` deletes the save file. This is not a problem, because the prototype does not save.
- T14 and Q2 wait until after the prototype.

### D26. No NPC schedules in the prototype
**Status:** Check
- Put each NPC where it is on day 1. If an NPC moves during the day, put one instance in each place. A `ConditionGate` with hours shows the correct one.
- T07 (`NpcData`, `ScheduleEntry`, `ScheduleComponent`, `go_to_spot()`) waits until after the prototype. D14 stays for later.

---

## 8. Open questions

| # | Question | Where it matters |
| --- | --- | --- |
| Q1 | `StoryFlags` (T15) does not exist. `ConditionGate` looks for `/root/StoryFlags` and ignores flags if it is missing. Write the half-page proposal. The lead approves it, because it adds an autoload. | T15, T14, `ConditionGate` |
| Q2 | Autosave: after each choice, or at the end of a dialogue? What does "Continue" do after a quit in the middle of a dialogue? (D19) | T14, T02 |
| Q3 | Answered on 2026-12-03: both (D33). | T05, T10 |
| Q4 | The GDD says exploration uses "point-and-click mouse and keyboard". The player uses WASD only. Change the GDD or the player. | GDD, T03 |
| Q5 | Above mental state 0.75, nothing new happens (the "Echo zone"). What should happen? | T11 |
| Q6 | Answered on 2026-11-26: no sprint. The player walks, and jogs while Shift is held (D30). `SPRINT_SPEED` was replaced by `JOG_SPEED`. | T03 |
| Q7 | The GDD sections "Technical specification" and "Design History" are empty. Fill them from D15 and this file. | GDD |
| Q8 | Answered on 2026-11-25: open map, no doors (D24). | T08 |
| Q9 | Does the prototype need these tasks, and how much of them: T04, T05, T10, T11, T12, T13, T15, T17? They are "Ask" in the README. | Prototype |
| Q10 | In day 1, the player asks Roger OR Neha about a name, and the afternoon dialogue changes. This needs one fact that more than one dialogue reads. Use a Dialogue Manager variable, or a small `StoryFlags` (T15)? | T15, T02, dialogues |
