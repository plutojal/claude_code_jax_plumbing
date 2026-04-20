#!/usr/bin/env python3
"""
Asset Register Power App — build script
Creates AssetRegister.msapp by zipping the Source/ folder contents.

Usage:
    python build.py

Output:
    AssetRegister.msapp   (importable into Power Apps Studio)
"""

import os
import sys
import zipfile
from pathlib import Path

SOURCE_DIR = Path(__file__).parent / "PowerApp" / "Source"
OUTPUT_FILE = Path(__file__).parent / "AssetRegister.msapp"

REQUIRED_FILES = [
    "Header.json",
    "Properties.json",
    "ComponentsMetadata.json",
    "Entropy.json",
    "Themes.json",
    "DataSources.json",
    "PublishInfo.json",
    "App.fx.yaml",
]

REQUIRED_SCREENS = [
    "HomeScreen.fx.yaml",
    "AssetsScreen.fx.yaml",
    "AssetDetailScreen.fx.yaml",
    "CheckOutScreen.fx.yaml",
    "CheckInScreen.fx.yaml",
]


def validate_source():
    errors = []
    for f in REQUIRED_FILES:
        if not (SOURCE_DIR / f).exists():
            errors.append(f"Missing: PowerApp/Source/{f}")
    for s in REQUIRED_SCREENS:
        if not (SOURCE_DIR / "Screens" / s).exists():
            errors.append(f"Missing: PowerApp/Source/Screens/{s}")
    if errors:
        print("ERROR — missing source files:")
        for e in errors:
            print(f"  {e}")
        sys.exit(1)


def build():
    validate_source()

    print(f"Building {OUTPUT_FILE.name}...")

    with zipfile.ZipFile(OUTPUT_FILE, "w", zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(SOURCE_DIR.rglob("*")):
            if path.is_file():
                arcname = path.relative_to(SOURCE_DIR)
                zf.write(path, arcname)
                print(f"  + {arcname}")

    size_kb = OUTPUT_FILE.stat().st_size // 1024
    print(f"\n✓  Created: {OUTPUT_FILE}  ({size_kb} KB)")
    print()
    print("NEXT STEPS:")
    print("  1. Run SharePoint/Provision-Lists.ps1 to create the SharePoint lists")
    print("  2. Go to https://make.powerapps.com → Apps → Import canvas app")
    print("  3. Upload AssetRegister.msapp")
    print("  4. When prompted, connect the 3 data sources to your SharePoint site:")
    print("       - Assets")
    print("       - AssetAssignments")
    print("       - Departments")
    print("  5. Import your existing Excel data using the CSV templates")
    print("  6. Publish and share with your team")


if __name__ == "__main__":
    build()
