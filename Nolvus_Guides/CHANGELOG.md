# Nolvus Guides - Changelog

## 2.0.1 (Nov 2026)
- Renamed to Nolvus Guides: main folder `Nolvus_Guides`, the other folders `Nolvus_*` (the guide packs are `Nolvus_Pack_*`), slash
  commands `/nolvus` and `/ng`, new saved settings (it starts fresh). Delete the old `Warchiefs_War_Diary*` folders.
- The game's own windows by default: the WoW Forever style (Options > Appearance > Style also has Blizzard and Classic; the
  old dark look is "Nolvus Guides"). The main window and Options open and close with the game's own sounds.
- In the game's looks the main window and Options are a little wider (the sidebar fits the wordmark).
- The compass is back: a strip across the top of the screen with N, E, S, W, the guide's waypoint and the map's icons around
  you, each with its distance. Options > Guide > Arrow & routes > Compass (show, width, distance from the top, scale, field of
  view, range, hide in combat or instances, enlarge the centre icon, its name).
- The recorder is Nolvus Guides Recorder now (folder `Nolvus_Recorder`, `/ngrec` and `/nolvusrec`, saved settings NolvusRecorderDB).
- The Nolvus Guides logo: the addon's icon, the minimap button and the emblem in the windows, in its own colours.
- Folder names: every folder after the main one is `Nolvus_*` now (`Nolvus_Pack`, `Nolvus_Pack_Human`, `Nolvus_Codex`,
  `Nolvus_Nav`, `Nolvus_QuestDB`, `Nolvus_ItemDB`, `Nolvus_Recorder`), and the code names that started `Nolvus_Guides_`
  start `Nolvus_`. The main folder stays `Nolvus_Guides`; names and titles in the game are unchanged.
- The Studio Writer is back: in the main window, at the foot of the left rail (also `/nolvus studio`, and Options >
  Recorder). Write a guide in the Polestar guide format, by hand or from a recorded play session (its quests, kills,
  flights, hearths and marks become steps), then Check, Save & play (it is in the guide menu under Imported and comes
  back at every login), copy its text or share it as an import string. A cheat sheet tab lists the lines. The
  recorder itself is unchanged: the Studio Writer only reads what it wrote.
- The class quest and dungeon heads-up cards sit above the tracker's title bar instead of behind it.
- The main window is taller.
- The minimap button is just the logo now, with no dark circle behind it.
- Professions has its own button on the rail, under Rares: the profession guides, each in the sidebar. They are no
  longer in the Guides list (a search there still finds them).
- Events, a new rail button under Professions (also `/nolvus events`): Darkmoon Faire, Lunar Festival, Love is in the
  Air, Children's Week, Midsummer, Harvest Festival, Hallow's End, Winter Veil, the fishing contest, the Scourge
  Invasion and the Ahn'Qiraj War Effort, the ones the game's calendar has on today first. Each lists its quests for
  your side (done, open, or for a higher level). "Open the guide" builds a guide of the open ones, nearest first, each
  with its giver, objectives and turn-in placed from the game data, so the arrow and map pins lead to them.
- Needs: a full game restart (new addon folders).

## 2.0.0 (Nov 2026)
- A new start: Nolvus Guides is now built on Polestar 0.3.5 (a fork, under the GPL-3.0; see NOTICE.md).
  Polestar's guide window, tracker, hub, arrow and travel planner, 256 guides, Lookup, Dungeons, Talents and Rares come with it.
- Everything is renamed to Nolvus Guides, so it runs on its own and never clashes with Polestar if both are installed:
  folders `Nolvus_Guides*`, slash commands `/nolvus` and `/ng`, new saved settings (it starts fresh).
- `Links.lua`: type your Discord, bug report, repository and website links there; empty ones show "Not set yet".
- New logo (the Nolvus Guides book) and wordmark.
- The previous Nolvus Guides (1.9.9zo-forever) is kept in the backup zip `Nolvus_Guides_backup_2026-11-08.zip`.
- Needs: a full game restart (new addon folders).
