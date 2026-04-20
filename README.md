# Asset Register — Power App + SharePoint

A tablet-sized Power Apps canvas app for logging where company assets are and who has them.

---

## What's included

| File / Folder | Purpose |
|---|---|
| `AssetRegister.msapp` | **Ready-to-import** Power App package |
| `PowerApp/Source/` | YAML source files (for PAC CLI / source control) |
| `build.py` | Rebuilds the `.msapp` from source (`python build.py`) |
| `SharePoint/Provision-Lists.ps1` | Creates all 3 SharePoint lists automatically |
| `SharePoint/Assets_Template.csv` | Sample data — map your Excel columns to these |
| `SharePoint/AssetAssignments_Template.csv` | Sample assignment log |
| `SharePoint/Departments_Template.csv` | Sample department list |

---

## Setup — step by step

### Step 1 — Create the SharePoint site (if needed)
Create a SharePoint site called **AssetRegister** (or use an existing site).

### Step 2 — Provision the lists

```powershell
# Install PnP module once
Install-Module PnP.PowerShell -Scope CurrentUser

# Run provisioning
.\SharePoint\Provision-Lists.ps1 -SiteUrl "https://YOURCOMPANY.sharepoint.com/sites/AssetRegister"
```

This creates three lists with all required columns:
- **Assets** — master register (name, ID, category, brand, model, serial, status, location…)
- **AssetAssignments** — checkout/checkin log
- **Departments** — lookup list (pre-seeded with IT, Finance, HR, Operations, Sales…)

### Step 3 — Import your existing Excel data

1. Map your Excel columns to the headers in `SharePoint/Assets_Template.csv`
2. In SharePoint → Assets list → click **Import** (or use Power Automate / Power Query)
3. Repeat for the AssetAssignments list if you have history to migrate

### Step 4 — Import the Power App

1. Go to [make.powerapps.com](https://make.powerapps.com)
2. **Apps → Import canvas app** → upload `AssetRegister.msapp`
3. When prompted to connect data sources, select **SharePoint** and point each connector at your site:
   - `Assets` → your Assets list
   - `AssetAssignments` → your AssetAssignments list
   - `Departments` → your Departments list
4. Click **Import**

### Step 5 — Publish and share

1. Open the imported app → **Publish**
2. **Share** with your team (or a security group)

---

## App screens

| Screen | Purpose |
|---|---|
| **Home** | Dashboard — total / available / checked-out counts + quick navigation |
| **All Assets** | Searchable, filterable gallery of every asset |
| **Asset Detail** | View, edit, or delete an asset; one-tap to check it out |
| **Check Out** | Select an available asset, assign to an employee, set dates & condition |
| **Check In** | View all active checkouts, select one, record return & condition |

## SharePoint columns — Assets list

| Column | Type | Notes |
|---|---|---|
| Title | Text | Asset display name |
| AssetID | Text | Unique ID (e.g. AST-2024-001) |
| Category | Choice | Laptop / Desktop / Phone / Tablet … |
| Brand | Text | |
| Model | Text | |
| SerialNumber | Text | |
| Status | Choice | Available / Checked Out / Under Repair / Retired / Lost |
| CurrentLocation | Text | Office, room, site |
| Department | Text | |
| AssignedToName | Text | Set automatically on check-out |
| AssignedToEmail | Text | Set automatically on check-out |
| LastCheckOutDate | DateTime | |
| PurchaseDate | DateTime | |
| WarrantyExpiry | DateTime | |
| PurchaseCost | Currency | |
| Notes | Multi-line text | |

## SharePoint columns — AssetAssignments list

| Column | Type |
|---|---|
| Title | Text (auto: "AssetID - Name - Date") |
| AssetTitle | Text |
| AssetID | Text |
| AssignedToName | Text |
| AssignedToEmail | Text |
| AssignedBy | Text |
| Department | Text |
| CheckOutDate | DateTime |
| ExpectedReturnDate | DateTime |
| ActualReturnDate | DateTime |
| CheckOutLocation | Text |
| CheckInLocation | Text |
| ConditionAtCheckout | Choice |
| ConditionAtCheckin | Choice |
| AssignmentStatus | Choice (Active / Returned / Overdue) |
| Notes | Multi-line text |

---

## Rebuilding the app from source

If you modify any YAML file in `PowerApp/Source/`, re-run the build script:

```bash
python build.py
```

Or use the **PAC CLI** (Power Platform CLI) for full validation:

```bash
pac canvas pack --msapp AssetRegister.msapp --sources PowerApp/Source
```

---

## Questions about the Excel files?

If your existing Excel files have different column names, share them and the column mapping in `DataSources.json` and the CSV templates can be updated to match exactly.
