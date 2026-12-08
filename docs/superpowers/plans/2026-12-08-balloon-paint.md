# Painted Dialogue Balloon Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task (CLAUDE.md: no subagent skills unless the user asks).

**Goal:** Give the dialogue balloon a painted look and more motion. The shape, the text and the way it works do not change.

**Architecture:** Three small canvas shaders draw the paint: the panel background, a brush line, and a paint splash. `dialogue_balloon.gd` animates one value of each (`progress`) with the tweens that it already has (D69).

**Tech Stack:** Godot 4.7, typed GDScript, canvas_item shaders, Compatibility renderer.

**Spec:** Daniel chose in the chat (2026-12-08), from animated mockups: variant 1 ("Brushed in": three broad brush strokes paint the panel, a rough left edge that boils) with the CONTINUE and the gold line of variant 4 (a paint splash that pulses next to the word, a gold line on hover, a gold brush line under the log). "Keep the same shape and way it works as now. Do not change the dialogue. Make it cooler."

## Global Constraints

- The layout stays: panel at 64% to 100% of the width, portrait at its left edge, log, options, CONTINUE at the bottom centre.
- The text, the fonts, the option colours, the input, the sounds and the public behaviour of the balloon do not change.
- Colours: panel `(0.04, 0.04, 0.05)` at 0.93 alpha (as now), gold `#FAC775`, cream `#F1EFE8`.
- All paths are under `oh-darling/`. All new values are exports or shader uniforms.
- Shared files (T02, and the portrait of T05): `scenes/ui/dialogue_ui/dialogue_balloon.gd` and `.tscn`. Daniel said yes. Tell the owners.
- No commit until Daniel asks.

## Review Focus

- A click on the panel, on an option and on CONTINUE must work as before (the new nodes ignore the mouse).
- A dialogue cue hides and shows the balloon: the paint must come back.
- A second dialogue that opens during a close must still show.
- A window of another size (720p render, full screen): the rough edge must keep its size in pixels.
- The portrait must not be hidden by the paint.

---

### Task 1: The three shaders

**Files:** Create `scenes/ui/dialogue_ui/paint/balloon_paint.gdshader`, `paint_line.gdshader`, `paint_splash.gdshader`.

- [ ] `balloon_paint`: `progress` 0 to 1 paints three vertical strokes (down, up, down, staggered). Rough left edge with bristle tails, a boil of the edge (`boil_fps`), bristle lines in the paint, a light rim at the wet front, a few spatter dots, a thin gold line inside the edge. `edge` is the place of the panel edge in the rect (0.28), `rect_size` is the size in pixels.
- [ ] `paint_line`: a rough horizontal brush line. `progress` paints it from left to right.
- [ ] `paint_splash`: the splash of the move marker (D72) for the UI. It loops by itself with `TIME`.

### Task 2: The scene and the script

**Files:** Modify `scenes/ui/dialogue_ui/dialogue_balloon.tscn` and `dialogue_balloon.gd`. Test: `scenes/test/_tmp_balloon/` (temporary).

- [ ] Test first (headless): the nodes `PaintBackground`, `Divider`, `ContinueButton/Splash`, `ContinueButton/Underline` exist. After the start, the paint `progress` goes from 0 to 1 and the panel is opaque. CONTINUE shows after the first line. `mouse_entered` on CONTINUE paints the underline, `mouse_exited` removes it. CONTINUE gives the next line with 2 options. A choice ends the dialogue: the state is `EXPLORATION` and the balloon is freed.
- [ ] Scene: `Fade` becomes `PaintBackground` (a `ColorRect` from 50% to 100% with `balloon_paint`). The panel style is empty. New `Divider` between `Scroll` and `ContinueSlot`. `ContinueButton` has no box, and the children `Splash` and `Underline`.
- [ ] Script: `_set_open()` sets the paint `progress`, and fades the content in the second half. The divider paints at the end of the open. Hover on CONTINUE paints the underline. CONTINUE pops in. `open_time` 0.3 s, `close_time` 0.16 s, `slide_distance` 30 px.
- [ ] Run the test. Take pictures of a windowed run: half open, open with CONTINUE, hover.

### Task 3: Clean up and check

- [ ] Delete `scenes/test/_tmp_balloon/`. Run the import and the main scene headless. Add the entry D73 to `documents/decisions.md` and change the status of D69.
