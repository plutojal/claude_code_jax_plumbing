#!/usr/bin/env python3
"""
Asset Register Power App — build script

Produces two files:
  AssetRegister.msapp         open directly in Power Apps Studio (File → Open)
  AssetRegister_Import.zip    import via make.powerapps.com → Apps → Import canvas app

Usage:
    python build.py
"""

import json
import sys
import uuid
import zipfile
from datetime import datetime, timezone
from pathlib import Path

SOURCE_DIR  = Path(__file__).parent / "PowerApp" / "Source"
MSAPP_FILE  = Path(__file__).parent / "AssetRegister.msapp"
PKG_FILE    = Path(__file__).parent / "AssetRegister_Import.zip"

RESOURCE_ID = "assetregisterapp"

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


def build_msapp():
    """Zip source files into an .msapp (for opening in Power Apps Studio)."""
    print(f"Building {MSAPP_FILE.name} ...")
    with zipfile.ZipFile(MSAPP_FILE, "w", zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(SOURCE_DIR.rglob("*")):
            if path.is_file():
                arcname = path.relative_to(SOURCE_DIR)
                zf.write(path, arcname)
                print(f"  + {arcname}")
    print(f"  ✓  {MSAPP_FILE.name}  ({MSAPP_FILE.stat().st_size // 1024} KB)\n")


def build_import_package():
    """
    Wrap the .msapp in the Power Apps package format that
    'Import canvas app' at make.powerapps.com expects.

    Structure:
        manifest.json
        assetregisterapp/
            AssetRegister.msapp
    """
    print(f"Building {PKG_FILE.name} ...")

    manifest = {
        "schema": "1.0",
        "details": {
            "displayName": "Asset Register",
            "description": "Asset Register - Track and manage company assets",
            "createdTime": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.000Z"),
            "packageTelemetryId": str(uuid.uuid4()),
        },
        "resources": {
            RESOURCE_ID: {
                "type": "Microsoft.PowerApps/apps",
                "id": RESOURCE_ID,
                "name": "AssetRegister",
                "kind": "CanvasApp",
                "resourceType": "Microsoft.PowerApps/apps",
                "creationType": "New",
                "details": {
                    "displayName": "Asset Register",
                    "description": "Asset Register - Track and manage company assets",
                },
                "rawUri": f"{RESOURCE_ID}/AssetRegister.msapp",
            }
        },
    }

    with zipfile.ZipFile(PKG_FILE, "w", zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("manifest.json", json.dumps(manifest, indent=2))
        zf.write(MSAPP_FILE, f"{RESOURCE_ID}/AssetRegister.msapp")
        print(f"  + manifest.json")
        print(f"  + {RESOURCE_ID}/AssetRegister.msapp")

    print(f"  ✓  {PKG_FILE.name}  ({PKG_FILE.stat().st_size // 1024} KB)\n")


def main():
    validate_source()
    build_msapp()
    build_import_package()

    print("=" * 62)
    print("  BUILD COMPLETE")
    print("=" * 62)
    print()
    print("  OPTION A — Import at make.powerapps.com (recommended):")
    print("    Apps → Import canvas app → upload AssetRegister_Import.zip")
    print()
    print("  OPTION B — Open directly in Power Apps Studio:")
    print("    Create → Open → Browse files → select AssetRegister.msapp")
    print()
    print("  Run SharePoint/Provision-Lists.ps1 BEFORE importing!")
    print()


if __name__ == "__main__":
    main()
