# Nolvus Studio Data

`StudioDB.sqlite` is the editable database (open it in DBeaver Community or any SQLite tool).
`Data.lua` is what the addon reads (WoW addons cannot open SQLite). The Studio Writer loads this
addon on demand when it opens.

## After editing the database

1. Save your changes in DBeaver (commit).
2. Run `python export_lua.py` in this folder (Python 3; it uses only the standard library).
3. `/reload` in game.

## Tables

| table | what | key columns |
|---|---|---|
| `quests` | quests | `id`, `name`, `level`, `min_level`, `zone`, `quest_type`, `category`, `in_codex`, `in_icyveins`, `notes` |
| `npcs` | NPCs | `id`, `name`, `title`, `creature_type`, `classification`, `in_codex`, `in_icyveins`, `notes` |
| `items` | items | `id`, `name`, `icon_file_id`, `item_class`, `item_subclass`, `quality`, `item_level`, `required_level`, `in_codex`, `in_icyveins` |
| `icon_groups` | the icon picker's groups | `key`, `label`, `sort`, `item_classes` (comma list of `items.item_class`) |
| `icons` | icons you add to a group by hand | `group_key`, `icon` (file id like `134400` or file name like `INV_Misc_Bag_08`), `item_id`, `label` |
| `meta` | build date, sources, counts | `key`, `value` |

The export writes rows with a name only. In the picker each group shows one tile per icon
(`items.icon_file_id`) of its item classes, plus its rows in `icons`.

## Sources

- `in_codex = 1`: names from the Nolvus_Codex data addon that Nolvus Guides already ships.
- `in_icyveins = 1`: the Icy Veins WoW Forever database's public list pages (quests by category,
  items by type, NPCs by type), fetched 2026-11-09. Only facts were taken: ids, names, levels,
  zone, type and icon file ids. No text and no images were copied.
