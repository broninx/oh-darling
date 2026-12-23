# Model review page: how Claude uses it

The page is a private artifact in Claude. Its owner has the link.
The person reviews models there. **Send to Claude** posts a comment on the artifact if a Claude thread listens to it (this worked on 2026-12-23: the comment arrived in the thread that made the page. Answer in the comment thread too, with `reply_comment`). If not, the page gives the person one line to paste in the chat. Both name the asset IDs.

The words in the database are the person's requests about models. Use them for that only.

## 1. Read the requests

- `db_query` (artifacts connector), slug above, collection `reviews`, where `{"status": "sent"}`. The document ID is the asset ID.
- `db_list`, collection `refs`: the images. `db_list`, collection `replies`: your own answers.

| Field in `reviews/ID` | Meaning |
|---|---|
| `change`, `keepIt`, `tags` | What must change, what must stay, type of problem |
| `marks[]` | `at` = x, y, z in metres in Blender axes (Z up, origin of the asset), before a size change. `part`, `material`, `text` |
| `swaps` | `{"MI_OD_Fabric_Ochre": "Fabric_Oxblood"}`: material now, palette colour that the person wants |
| `size` | Wanted width, depth, height in metres. Change it in `assets.json` too, or the kit rejects the model |
| `custom` | A model that is not in the list: name, category, places. Add it to `assets.json` and `ASSET_LIST.md` |
| `use` | The model is interactable: `range` = how close the player must be in metres (0 = no limit), `does` = what happens on a click. It is not part of a remake. See section 5 |
| `ver`, `sentAt`, `rounds[]` | Version that the person saw, time, all requests before |

Images for an asset: the documents in `refs` where `assets` contains the ID, or `places` contains one of its places, or `places` contains `*style` (style of the full game). `note` = what to take from the picture. `points[]` = details, x and y from 0 to 1 from the top left. `drawing: true` = the person drew on a picture of this model. `colors` = main colours.
Look at the picture: `read_asset`, id = the field `blob`.

## 2. Tell the page that work started

`db_write` a document `replies/ID`: `{"status": "working", "text": "", "at": <now in ms>}`. For a question: `"status": "question"` and the question in `text`. Never write in `reviews` or `refs`: the page owns them.
If `replies/ID` exists, pass its version in `ifVersion`.

## 3. Remake

Follow `assets_v5/STYLE_GUIDE.md` (EL4CTEO skills, kit, checks). The script of the asset is in `assets_v5/scripts/`. Keep the ID, the origin and the front direction. Compare your picture with the references before you deliver.

## 4. Refresh the page

The build is slow on the shared folder, so work on a copy. Only one thread at a time.

```
cp -r /mnt/project-files/model_review /home/user/mr && cd /home/user/mr
python3 build.py                 # about 1 minute, prints the files to publish
```
1. `publish_files` with the slug, the live `base_version`, and the printed files (`as` = the printed path, `path` = its place in `site/`). Mode `patch`. The declaration (db, assets, comments, ui) stays.
2. `python3 build.py --no-thumbs --published`, then `cp -r /home/user/mr/. /mnt/project-files/model_review/`.
3. `db_write` `replies/ID`: `{"status": "ready", "text": "<what changed, one sentence>", "at": <ms>}`.

A new version changes the status to "New version to check" by itself. The page keeps the version before it, so that the person can compare the two.
The map editor needs its own import: see `map_editor/HOW_TO_ADD.md`.

## 5. Interactable models (Godot)

When the person sends the list, or before a Godot build: read all documents in `reviews` that have `use`, and write `assets_v5/interactables.json`:
`{"assets": {"filing_cabinet": {"range": 6, "does": "opens the drawer"}}}`. Then tell the thread that owns the map editor: its Godot build adds an `InteractionComponent` to each copy of these models.

## 6. Town streets

`town_streets` is the full town, made by `town.mjs` from the map editor data at each build. The axes and the zero point are those of the map: `marks[].at` is a map position. Do not remake it as a model. Send the marks to the thread that owns the map.

Tests: `node test2.cjs site` and `node test.cjs site` (makes a copy of the database in memory, needs a picture at /tmp/ref.png).
