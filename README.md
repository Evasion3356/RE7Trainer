# Resident Evil 7 Trainer ESP and Aimbot

A trainer for Resident Evil 7 biohazard (the DirectX 12 version), running as a
[REFramework](https://github.com/praydog/REFramework) script. It has the cheats of the Cheat Engine table
`re7_DX12_v3.0.0_Full.CT`, plus ESP, an aimbot, adding items and hotkeys you can change.

**Requires the [latest nightly build of REFramework](https://github.com/praydog/REFramework-nightly/releases)**, which is not included in the download. Only the latest nightly is supported.
Minimum: **nightly 01481 (v1.5.9.1+759)**, the build this trainer was developed on. Older nightlies and the stable release (1.5.9.1) are not supported. REFramework shows its version in the title bar of its window.

## Install

1. Install the latest [nightly build of REFramework](https://github.com/praydog/REFramework-nightly/releases) for RE7 (`dinput8.dll` in the game folder, next to `re7.exe`).
2. Extract the release zip into the game folder, so the script ends up at `reframework/autorun/re7_trainer.lua`.
3. Start the game, load a save, press **Insert**. The trainer has its own window next to REFramework's.

Closed the window? Open **Script Generated UI → RE7 Trainer** in REFramework and turn on "Show the trainer window".

## Pages

- **Player**: god mode, ignore hits, always guard, damage taken, heal, max health, Steroids and Stabilizer levels, move and game speed, camera shake, flashlight.
- **Combat**: ammo, unlimited items, recoil, spread, reload speed, aim assist, one-hit kills, damage dealt, enemy AI, crosshair (type, look, size and color, or a custom one).
- **Weapons**: clip size, pellets and range of the gun in hand.
- **ESP and aimbot**: also traps in the ESP, silent aim (shots turn to the enemy, your view does not) and a triggerbot.
- **Teleport**: save, load, undo, and 86 places.
- **Items**: open the item box anywhere, add to the inventory or the item box, change stacks, inventory size.
- **World**: open the tape recorder (save menu) anywhere, skip the current cutscene, item vision, highlighted interactables, full map, locked doors, difficulty, play time, restarts.
- **DLC**: 21, Bedroom, Nightmare, Not a Hero, End of Zoe, Jack's 55th Birthday.
- **Hotkeys** and **Status**.

Default hotkeys (numpad): 1 god mode, 2 no reload, 3 unlimited items, 4 one-hit kills, 5 enemy AI off, 6 heal,
7 save position, 8 load position, 9 ESP, 0 aimbot, `.` triggerbot, `+` item vision, `-` freeze enemies, `*` undo teleport, `/` open item box.

## Languages

English, French, Italian, German, Spanish (Spain and Latin America), Brazilian Portuguese, Polish, Russian, Arabic, Thai, Japanese, Korean, Simplified Chinese (简体中文) and Traditional Chinese (繁體中文). The menu follows the game's text language; **Status → Language** picks another. The translations have not been checked by native speakers, so corrections are welcome: see `reframework/autorun/re7_trainer/lang/`.

If you chose your own font in REFramework, it must have the characters of your language. Arabic and Thai use fonts from this download, parts of [DejaVu Sans](https://dejavu-fonts.github.io) and [Noto Sans Thai](https://github.com/google/fonts/tree/main/ofl/notosansthai); their licenses are next to them.

Settings are saved in `reframework/data/re7_trainer.json`.

## Good to know

- **Back up your save.** Items, weapons, upgrades, max health and inventory size become permanent once the game saves.
- Not every option has been tried in play. If something doesn't work, look at the **Status** page.
- One-hit kills can get bosses stuck when they skip a phase.
- Opening locked doors, and adding key items, can break the story.
- Making the inventory smaller can lose items.
- Skipping runs a cutscene very fast behind a black screen, so the story still moves on. Some of its music may play on. Keep a save from before.
- Only teleport to an area the game has loaded, or you fall through the floor. Undo teleport brings you back.
- God mode does not stop scripted deaths, and unlimited items does not cover story keys unless you turn that on.
- The aimbot and triggerbot work while you aim a gun, unless you change that in the menu.
- The crosshair's rave mode flashes very fast. Leave it off if you are sensitive to flashing lights.
- With silent aim, a shot at a gas cylinder, bomb or crate goes where you aim. Walls still stop shots.
- Silent aim and the triggerbot together fire as soon as you aim with a visible enemy in the area.

## Development

```
pip install lupa capstone numpy
python tests/run_tests.py     # tests against a mock engine
python deploy.py              # copy the script into the game folder
python make_release.py        # build RE7Trainer.zip
```

See [AGENTS.md](AGENTS.md) for how it works and how to find things in the game's code.
