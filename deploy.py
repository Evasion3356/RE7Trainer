"""Copies the trainer into the game folder. Then use Reset Scripts in REFramework.

    python deploy.py [game folder]

Uses the RE7_DIR environment variable, then the path below, if no folder is given.
"""
import os
import shutil
import sys
from pathlib import Path

DEFAULT = r"E:\SteamLibrary\steamapps\common\RESIDENT EVIL 7 biohazard"
ROOT = Path(__file__).resolve().parent
SCRIPT = Path("reframework", "autorun", "re7_trainer.lua")

game = Path(sys.argv[1] if len(sys.argv) > 1 else os.environ.get("RE7_DIR", DEFAULT))
if not (game / "re7.exe").exists():
    sys.exit(f"re7.exe not found in {game}")
if not (game / "dinput8.dll").exists():
    sys.exit(f"REFramework (dinput8.dll) is not installed in {game}")
(game / SCRIPT).parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(ROOT / SCRIPT, game / SCRIPT)
shutil.copytree(ROOT / SCRIPT.with_suffix(""), game / SCRIPT.with_suffix(""), dirs_exist_ok=True)  # translations
shutil.copytree(ROOT / "reframework/fonts", game / "reframework/fonts", dirs_exist_ok=True)  # for Arabic and Thai
print(f"Deployed to {game / SCRIPT}")
