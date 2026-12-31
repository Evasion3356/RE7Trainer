# RE7 Trainer

A trainer for Resident Evil 7 biohazard (the DirectX 12 version), as a single script for
[REFramework](https://github.com/praydog/REFramework). It has the cheats of the Cheat Engine table
`re7_DX12_v3.0.0_Full.CT`, plus ESP, an aimbot, adding items and hotkeys you can change.

## Install

1. Put REFramework's `dinput8.dll` for RE7 in the game folder.
2. Copy `reframework/autorun/re7_trainer.lua` to the same path in the game folder, or run `python deploy.py`.
3. Press Insert in the game.

## Pages

- **Player**: god mode, ignore hits, always guard, damage taken, heal, max health, Steroids and Stabilizer levels, move and game speed, camera shake, flashlight.
- **Combat**: ammo, unlimited items, recoil, spread, reload speed, aim assist, one-hit kills, damage dealt, enemy AI, the gun in hand.
- **ESP and aimbot**: also a triggerbot.
- **Teleport**: save, load, undo, and 86 places.
- **Items**: open the item box anywhere, add to the inventory or the item box, change stacks, inventory size.
- **World**: item vision, highlighted interactables, full map, locked doors, difficulty, play time, restarts.
- **DLC**: 21, Bedroom, Nightmare, Not a Hero, End of Zoe, Jack's 55th Birthday.
- **Hotkeys** and **Status**.

Default hotkeys (numpad): 1 god mode, 2 no reload, 3 unlimited items, 4 one-hit kills, 5 enemy AI off, 6 heal,
7 save position, 8 load position, 9 ESP, 0 aimbot, `.` triggerbot, `+` item vision, `-` freeze enemies, `*` undo teleport, `/` open item box.

Settings are saved in `reframework/data/re7_trainer.json`.
