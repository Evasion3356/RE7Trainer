# RE7Trainer

One REFramework Lua script, `reframework/autorun/re7_trainer.lua`, for the DX12 version of RE7 (`re7.exe`, type
database version 70). It is a sibling of RE8Trainer: the menu toolkit, aimbot math and most rules come from there.
Confirmed in the game by the user on 2026-12-31: silent aim, the crosshair options and the trap ESP. The rest is only known to be
tested against the mock engine and the game's own type data.

## Commands

    python tools/re7sdk.py dump <re7.exe> build/sdk.txt       # all types, once per game update
    python tools/show.py app.PlayerCamera                     # print types from the dump
    python tools/re7sdk.py dis|calls <re7.exe> Type::method   # disassemble, list callers
    python tests/run_tests.py --sdk build/sdk.txt --exe <re7.exe>
    python deploy.py                                          # then Reset Scripts in REFramework

## Rules

- UI and hotkeys run on the render thread. They change `cfg` or `queue()` work. Everything that calls the game runs
  from `UpdateBehavior`. The UI draws from the `view` snapshot.
- A post hook must return a value: nil makes the game see 0. State from pre to post goes in `thread.get_hook_storage()`.
- `obj:call()` and `get_field()` with a wrong name are silently nil. The `--sdk` check finds those.
- Never call a method with a `ref` parameter: it corrupts the engine. `Inventory.addItem` has one, so items are added
  with `ItemBoxData.addItem`.
- Do not hook methods that share their code (`DamageController.canSubHealth` shares it with thousands) or that were
  compiled into their callers (`canDamage`, `adjustHealth`, `expendBullet`). The `--exe` check finds both.
- An error with "(...)" comes from the engine. Do not repeat the call.
- Anything changed in the engine is put back: `keep()`/`release()` for fields, the rest in `on_script_reset`.
- imgui colour slots below 33 only. Close everything through `ui.scope`.

## Translations

- Texts are English in the script and looked up by that text in `re7_trainer/lang/<code>.lua`, which are all loaded at the start: older REFramework finds them only then. The
  `ui.*` widgets look up by themselves. Texts with values need `tr("Clip: %d / %d", a, b)`, whole sentences only. A plain imgui widget needs `lang.label(...)`.
- After adding or changing a text, change it in every language file. The tests list missing and outdated ones, wrong placeholders and characters without a glyph;
  `--unseen` lists translations the tests never show. Names of things are the game's own words (from its message files), so look new ones up there.
- Arabic and Thai have their own fonts in `reframework/fonts`, as REFramework's has neither. The Arabic one is the same as in RE4Trainer; the Thai one is made by
  `tools/make_fonts.py`, with extra glyphs for the places of the marks, which `lang.visual_thai` picks. Thai has no spaces: U+200B in its texts marks where a line may end.
- The tests use zh_tw as an empty language that notes what is looked up, so there the labels are English.
- Not tried in the game. The user accepted it untested on 2027-01-01, as RE8Trainer's, made the same way, worked in play. The tests pass, and all pages were drawn with the real fonts. No speaker has read the texts.

## How the game works

- Offsets in the dump start at the class's own fields. In a disassembly, add 0x50 for behaviors, 0x10 for plain objects.
- Player: `ObjectManager.getPlayer()`; its `PlayerStatus` component has fields for everything else.
  Not a Hero uses `CH8*` classes, End of Zoe `CH9*`. Their overrides need hooks of their own.
- Damage: `addDamageCore` calls `HealthInfo.set_health` for the hit, then again if the target must not die.
- Enemies: there is no list to read, so `AI.ThinkBase.updateThinkOff`, which runs every frame for each, collects them.
- Doors: `DoorPush.setInteract` tests `IsLocked`. The hook clears it only during that call, so saves do not change.
- Items: `Item.ItemCategoryType.KeyItem` (4) is the type check, like `ItemCategory.KeyItemHash` in RE8. Locks work before
  the item is taken (`InventoryItemSelect.selectedProcess`), so keeping keys blocks nothing, it only fills the bag.
  The full item list is `ItemManager._ItemSettings`; the enum `app.ItemID` lacks tapes and many keys.
- Upgrades: Steroids = `Stimulant` (`PlayerDamageController.StimulantLevel`), Stabilizer = `Depressant`
  (`PlayerMotionController.DepressantLevel`). Both are in `PlayerSaveDataClass`; not `PlayerGrowthManager`.
- Adding to the inventory: `AddItemListData.addItem2Inventory`, as `Inventory.addItem` has ref parameters. It adds one stack
  at most per entry and passes over weapons and key items (max stack 1) already owned, item box included.
  Two of one weapon break moving between inventory and item box, so the trainer never makes a second: it moves the boxed one.
- Item box: `MenuManager.openItemBoxMenu(0, 1.0)`, as `app.fsm.OpenMenuItemBox.start`. Guarded by `isCanOpenInventoryScreen`.
- Save menu: `MenuManager.openSaveMenu(2)`, as `InteractSendFsm.saveExec`; `CH8OpenSaveMenu(2)` in Not a Hero, `openCH9SaveMenu(1)` in
  End of Zoe. The menus pause the game themselves. `SaveDataManager.isHardModeSubTape` takes the Madhouse tape while saving, not the save point.
  The user confirmed the button in play on 2026-12-31, without saying in which modes.
  Loading such a save puts you where you saved, not at the last tape recorder.
- Cutscenes: `VideoControl.update` stops a playing movie once `IsMovieCancel` is set, which its skip prompt does. Scenes in the engine have no skip:
  their animation tracks set flags and start events, so the trainer raises the scene's `TimeScale`. `SequenceController` reads the tracks with
  `SequenceGetMode` 1: from the last frame to this one, so big steps should not miss them. The user confirmed skipping
  at 50x behind a black screen, with the sound stopped, in play on 2026-12-31. Sounds ignore the time scale. `WwiseManager.stopAll` with an object stops only what plays on it, so
  sounds and music of a scene that play on an object which takes no part in it go on.
- End of Zoe: gauntlets are `CH9_WP000`, `CH9_WP001` and `CH9_WP006` (both hands). `CH9GauntletChargeGauge.ChargeLevel` decides the punch when it is let go.
  Its voice is a `MessageTrack` in the wind-up animation (`pl9000_Gauntlet*_Attack-*-Charge_Start`, in `re_dlc_stm_530611.pak`): "Charging" on frames 36
  (both hands: 43) to 181, then "Charge complete". `SequenceController.requestMessage` gets it every frame. Jumping to a frame inside a message starts it again.
  The held pose (`*-Charge_Loop`) shakes the arm in the unchanged game. Its clip has no keys, so the trainer stops it with `TreeLayer.set_Speed(0)`.
  One arm animation plays on several layers at once (`app.PlayerDefine.Layer`): move or stop all of them, or the arm jitters.
- 21 trump cards: an inventory item named after `CardGameItem.ItemType` plus an entry in `CardGameManager.PlayerHandItemList`.
  `addPlayerHandItem` also opens the explanation menu that the FSM waits for, so the trainer adds both parts itself.
  `addItem2Inventory` silently skips an item whose prefab is not loaded (`set_Standby`, then `get_Ready`).
  Some cards, such as `BetUp_21`, have item data but no prefab file (`get_Exist` false); the list leaves them out.
- 21: `CardGameMaster.setResult` adds base bet + `calcPlayerBetAdd` to `PlayerStatus.TortureLvNow` (fingers, shocks or saw).
  `setTorture` does nothing when that did not change. The opponent decides in `thinkBankerTakeCardPhase`.
- Bedroom food: `BedRoomManager.addDamageCount` lowers the health and counts meals. The death scene starts from
  `CurrentDamageCount >= MaxDamageCount - 1` *before* the last meal, inlined in `BedRoomPlayerDeadBefore`.
- Enemy names: from what the em#### classes do. Not yet compared with the game.
- Item vision ("Megusuri"): `MegusuriTime` counts up to `MegusuriMaxTime`.
- Ray hits: `Collidable.get_GameObject` only reads a stored pointer (+0x40), so after the object is destroyed it can lead nowhere, and
  REFramework raises "sol_lua_push: ... is not a managed object". `hit_object` skips such hits. Reported for RE8Trainer, not reproduced in play.
- Shots: `PlayerGun.shoot` takes `PlayerCamera.get_shootRay` (starts at the camera) to `WeaponGun.shoot`, or for blasters (bullet types 11 to 14)
  to `PlayerGunAfterJointFixed`, which starts it near the muzzle. Both end in `fireBullet(ray, isAim)`, which adds the spread.
  Silent aim gives that a changed copy of the ray. What reacts to being shot has an `app.Collision.HitController`.
- Crosshair: `ReticleGUI.findWeaponTypeData` picks one of `_WeaponTypeDatas` by the gun's `WeaponTypeDef`; `notifyHold`, `notifyCasualHold`
  and `notifyFiring` play its looks. To set up an open one again, call `setWeaponItemID` and then the look. Do not clear `WeaponID`
  in `PlayerReticleController` as in RE8: `openReticle` returns nil for an open one, and the controller then loses it.
  The option's color is an animation, `applyReticleColor`; the trainer sets white and multiplies with `ColorScale`.
- Traps: no manager lists them, so `traps.search` uses `Scene.findComponents(System.Type)`. `app.Oilcan` is both the oil can and the
  crate that explodes (`OilcanType` 1, FakeBox). `CH8InfraredTrap.WireState` 0 is a laser not seen without night vision, not one that is off.
  The user confirmed the trap ESP in play on 2026-12-31, without saying which kinds of trap.
- The script is close to Lua's limit of 200 locals. Put new things in tables, such as `crosshair` and `silent`.
- Camera: `lateUpdate` adds `AdditionalHorizontal/VerticalRotation` (degrees) to the view and clears them. Negative is up.

## Releasing

The public name, on Nexus and in the README, is "Resident Evil 7 Trainer ESP and Aimbot". The repo, zip, script and
menu keep the short name RE7Trainer / RE7 Trainer. The pipeline is the one of RE8Trainer.

1. Put the version and date in `CHANGELOG.md` (`## X.Y.Z — YYYY-MM-DD`, newest first). Keep `nexus_description.bbcode`
   (the Nexus page text) in step with the README. The workflow puts it on the page; between releases, run `python tools/nexus_description.py`.
2. Run the tests with `--sdk` and `--exe`; GitHub can only run the mock ones.
3. Commit, then push a tag named exactly the version (`git tag X.Y.Z && git push origin X.Y.Z`).
4. `.github/workflows/release.yml` runs the tests, publishes a GitHub release with `RE7Trainer-X.Y.Z.zip` and the
   changelog section, then uploads to Nexus. It skips Nexus when that already shows the version.

Nexus page: https://www.nexusmods.com/residentevil7/mods/404 (game id 3111). Its ids are in the workflow. The Nexus step
needs the `NEXUS_API_KEY` repo secret. 1.0.0 was uploaded by hand. To redo a release, use "Run workflow" with the tag, and
tick "nexus" only if it should upload again.
