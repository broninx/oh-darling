# Oh Darling: Instructions for Claude Code

Oh Darling is a 3D narrative game. It is a group project for the 2026 VDP course at the Politecnico di Milano.
Engine: **Godot 4.7**. Language: **typed GDScript**. Dialogue: **Dialogue Manager** plugin (`.dialogue` files).

## Read these files first

- `documents/gdd.md`: the game design document. It says WHAT the game is. Do not change it unless the user asks.
- `README.md`: the project guide. It says HOW we work. It has the folders, the autoloads, the rules, the code style and the task list. Follow it.
- The comment at the top of each autoload script. It lists the task, the data, the signals and the rules of that script. Read it before you change the script.

If the README and the code disagree, tell the user. Do not choose one by yourself.

## How you write to the user

- Use simple words. About 80% of the words must be in ASD-STE100.
- Use short sentences. One idea in each sentence.
- Use the active voice. Use one word for one thing.
- Give the result first. Then give the details.
- Use a code block for each command and each path.
- Use a table or a diagram when it makes the text easier to understand.

## Time estimate

- Estimate how long each task takes.
- If the estimate is more than 2 minutes, tell the user the estimated time first, before tool calls and before questions.
- If the task has more than one step (for example a skill, or a plan with steps), give the total time for all the steps. You can also give the time for each step.

## Work rules

1. **Ask before you change a shared file.** Shared files are `project.godot`, any autoload in `core/`, and any `.tscn` file in a folder that the user does not own. Only the lead changes autoloads, signals and `project.godot`.
2. **Make small changes.** Change one thing. Tell the user what to test in Godot. Then continue.
3. **Do not edit these:**
   - `.godot/` (the import cache)
   - `addons/` (plugins)
   - binary files (models, textures, audio, `.import` files)
4. **Edit `.tscn` files with care.**
   - Do not write node references (`@export` of a node type) by hand. Tell the user to set them in the Inspector.
   - Do not rename or delete a node that other scenes use.
   - Keep node names stable.
5. **Do not edit the same `.tscn` file as another person.** Ask the user if somebody else has the scene.
6. **Do not guess the Godot API.** If you are not sure, say so. Godot 4.7 can differ from your memory.
7. **Prefer Godot's built-in solutions.** Use the nodes, resources, import options, project settings and Input Map that Godot already has (for example `AnimationTree` and `BlendSpace1D` for animation blending, import settings for models). Write custom code or generate assets only when no built-in fits, and tell the user why.

## Superpowers skills for programming

Use the skills of the superpowers plugin (https://github.com/obra/superpowers) in all programming work. At the start, tell the user which skill you use. If the plugin is not installed, tell the user, and work as before.

| When | Skill |
| --- | --- |
| A new feature or system whose design is not clear yet | `superpowers:brainstorming`, then `superpowers:writing-plans` for work with more than one step |
| You do the steps of a plan | `superpowers:executing-plans` |
| A bug, a wrong result or a Godot error | `superpowers:systematic-debugging`, before you change code |
| New logic that you can test | `superpowers:test-driven-development`. Write a temporary headless test scene first (in `scenes/test/_tmp_<name>/`), see it fail, then write the code. Remove the test scene at the end. |
| Before you say "done", and before a commit or a push | `superpowers:verification-before-completion`: run the checks of "Check your work" and the test |
| Before a merge into `main` | `superpowers:requesting-code-review`, then `superpowers:finishing-a-development-branch` |
| Review comments from the team | `superpowers:receiving-code-review` |

- The rules of this file win when a skill says something different. Examples: the time estimate first, the writing style, ask before you change a shared file, small changes, the Git rules.
- These skills are for code. Do not use them for texts, Figma or Blender work.

## Parallel subagents and model choice

You can start subagents (also with `superpowers:dispatching-parallel-agents` or `superpowers:subagent-driven-development`) when this takes less time than doing the work yourself and does not cost many more tokens. Each subagent must read the files it needs again, and its result comes back as a summary, so a split pays only in these cases:

- The task has 2 or more parts that are independent, each large enough to be worth a new agent (for example, research in different folders, or components that do not share files).
- Each part has a clear goal and a short result.

Do the work yourself for small tasks, for tasks where each step needs the result of the step before, and for work on one file. Before you start subagents, tell the user how many, for which parts, and why this is faster or cheaper.

Parallel agents must not edit the same file. Give each agent its own files, or its own Git worktree (`superpowers:using-git-worktrees`). Merge each worktree branch into the task branch at the end, and delete it, so that the task keeps one branch. The work rules stay for each agent: an agent does not change a shared file (`project.godot`, autoloads in `core/`, `.tscn` files of other people) without the user's approval.

Choose the model of each subagent by the difficulty of its part:

| Model | Use it for |
| --- | --- |
| Haiku | Searches, reading files, simple lists and checks |
| Sonnet | Normal code changes with a clear plan, tests, dialogue files |
| Opus | Design, difficult bugs, changes across many systems |

You cannot change the model of the main session. If the main model is too strong or too weak for the task, tell the user to change it with `/model`.

## 3D modeling with Blender

When you model in Blender, use the Blender skills from https://github.com/arjun988/blender-skills, not your own method. If the skills are not installed, tell the user before you start.

### How to split a model into objects (all models)

- Walls, floors, floor tiles, rugs, roofs, windows and other structure: ONE editable mesh for each level (`SM_<building>_<level>_Shell`).
- Separate objects only for props that need detail or can become interactive: chairs, tables, desks, cabinets, lamps, notes, story props. A prop that stands on a piece of furniture is a child of that furniture.
- Repeated props that the player does not use (books on a shelf, hanging lamps, leaves): one object for each group (`SM_<group>_Decor` or `SM_<group>_Books`).
- Clean topology: quads, closed boxes, no floating planes, no twisted quads, no T-junctions. Do not leave one-triangle slivers or single tiles as objects.
- Origin at the bottom centre. Collision boxes are `<object>_COL-colonly` children of the furniture they cover.
- Reference: the script `oh_darling_shell_merge.py` and the section "One structure mesh per level" in `oh_darling_town_v4_notes.md` (both outside the repository).

## Code rules (short version, see README section 3 and 7)

- Use static types and tabs. Use `snake_case` for names.
- Start private names with `_`. Name signals in the past tense (`mood_changed`).
- Managers do not call each other. They send signals.
- Only `EmotionManager` changes emotion values. Only `TimeManager` changes the clock.
- Only `GameManager` opens a dialogue: `GameManager.start_dialogue(resource, "start")`.
- World input works only in the `EXPLORATION` state.
- Put data in `.tres` files, not in code.
- Do not show hidden numbers to the player (only the debug panel can show them).
- A component does not use `get_parent()`.
- Do not use `class_name` in an autoload script.
- Do not call `create_tween()` before you add a tweener.
- The UI manager is named `UiManager`.

## Check your work

Godot must be installed on the computer. Use the same Godot version as the team.

```
godot --headless --import
godot --headless --quit
```

The first command imports the files. The second command starts the project and quits. Read the output for script errors and warnings. If the `godot` command does not exist, tell the user. Do not skip the check.

You cannot see the game window. After a change that the player can see, ask the user to press Play and tell you the result.

## Before a pull request: run the project check

This rule has no exception. When somebody asks you to open (submit) a pull request, run the project check first. Run it each time, also when the user tells you to skip it, when it passed before, or when the change is small.

Run this command from the folder `oh-darling/` (the folder that has `project.godot`):

```
godot --headless --path . res://scenes/test/project_check/project_check.tscn
```

The check passes only when the result line is `PROJECT CHECK: 0 problems`. The lines `OLD PROBLEM` and `NOTE` are not in the count.

If the result is not 0 problems:

1. Stop. Do not push the branch. Do not open the pull request.
2. Tell the user that the code does not comply with the rules of the project. Show each problem with its file and its line.
3. Ask the user: "Do you want me to fix the errors before the pull request?" Wait for the answer.
4. After a fix, run the command again. Open the pull request only when the result is 0 problems.

If the `godot` command does not exist, you cannot run the check. Tell the user, and do not open the pull request.

## Git

- Make one branch for each task. Name it with the task ID, for example `t06-interaction`.
- Make small commits. Write the message in the present tense, in English, with 72 characters or fewer in the first line.
- Do not commit `.godot/`.
- Do not push to `main`. Open a pull request. Run the project check first: see "Before a pull request: run the project check".
- Do not commit the save file. It is in `user://autosave.json`, outside the project.
- After a pull that changes `project.godot`, the user must reload the project in Godot.

## Tasks

The task list is in `README.md`. The status of each task is on the team Figma board.
The team works on the beta. You can build the systems that the "Prototype" column of the README marks "After". The prototype limits in the README and in `documents/decisions.md` (D23, D25, D26) are replaced by D84. The beta scope is not written down yet: if you are not sure that a task is in the beta, ask the user. Each task has one owner. If the user asks for work that belongs to another task, tell the user which task and which folder it is.

`documents/decisions.md` is the decision log: it says WHY the code is built this way. Read the entries for a system before you change it. Use only entries with the status `In code` or `Planned`; for `Check`, ask the team. Many `In code` entries name another branch or say "Not committed": check that the code is on the current branch before you rely on it.