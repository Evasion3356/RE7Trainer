"""Prints types from build/sdk.txt:  python tools/show.py app.GameManager [app.Inventory ...]"""
import re
import sys
from pathlib import Path

text = (Path(__file__).resolve().parent.parent / "build" / "sdk.txt").read_text(encoding="utf-8")
for name in sys.argv[1:]:
    found = re.search(rf"^T {re.escape(name)} :.*?(?=^\n?T |\Z)", text, re.M | re.S)
    print(found[0].rstrip() if found else f"No type {name}")
