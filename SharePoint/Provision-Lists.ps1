#Requires -Modules PnP.PowerShell
<#
.SYNOPSIS
    Creates all SharePoint lists required for the Asset Register Power App.

.DESCRIPTION
    This script provisions three SharePoint lists:
      - Assets           : Master register of all company assets
      - AssetAssignments : Log of all check-out / check-in events
      - Departments      : Lookup list for departments

.PARAMETER SiteUrl
    Full URL of the SharePoint site, e.g. https://contoso.sharepoint.com/sites/AssetRegister

.PARAMETER Credential
    Optional PSCredential. If omitted, PnP will prompt for interactive login.

.EXAMPLE
    .\Provision-Lists.ps1 -SiteUrl "https://contoso.sharepoint.com/sites/AssetRegister"
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$SiteUrl,

    [Parameter(Mandatory = $false)]
    [System.Management.Automation.PSCredential]$Credential
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ── Connect ────────────────────────────────────────────────────────────────────
Write-Host "`n[Asset Register] Connecting to SharePoint..." -ForegroundColor Cyan

if ($Credential) {
    Connect-PnPOnline -Url $SiteUrl -Credentials $Credential
} else {
    Connect-PnPOnline -Url $SiteUrl -Interactive
}

Write-Host "[Asset Register] Connected to: $SiteUrl" -ForegroundColor Green

# ── Helper: add column if it doesn't exist ─────────────────────────────────────
function Add-ColumnIfMissing {
    param(
        [string]$ListName,
        [string]$InternalName,
        [string]$DisplayName,
        [string]$Type,           # Text | Note | Number | Currency | DateTime | Choice | Boolean | User | Lookup
        [string[]]$Choices,
        [string]$LookupList,
        [string]$LookupField = "Title",
        [bool]$Required = $false,
        [string]$DefaultValue
    )

    $existing = Get-PnPField -List $ListName -Identity $InternalName -ErrorAction SilentlyContinue
    if ($existing) {
        Write-Host "  ↪ Column '$InternalName' already exists — skipping." -ForegroundColor DarkGray
        return
    }

    switch ($Type) {
        "Choice" {
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type Choice -Choices $Choices -AddToDefaultView | Out-Null
        }
        "Note" {
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type Note -AddToDefaultView | Out-Null
        }
        "DateTime" {
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type DateTime -AddToDefaultView | Out-Null
        }
        "Currency" {
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type Currency -AddToDefaultView | Out-Null
        }
        "Number" {
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type Number -AddToDefaultView | Out-Null
        }
        "Boolean" {
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type Boolean -AddToDefaultView | Out-Null
        }
        "User" {
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type User -AddToDefaultView | Out-Null
        }
        "Lookup" {
            $lookupListObj = Get-PnPList -Identity $LookupList
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type Lookup -AddToDefaultView | Out-Null
            $field = Get-PnPField -List $ListName -Identity $InternalName
            $field.LookupList  = $lookupListObj.Id.ToString()
            $field.LookupField = $LookupField
            $field.Update()
            Invoke-PnPQuery
        }
        default {
            Add-PnPField -List $ListName -InternalName $InternalName -DisplayName $DisplayName `
                -Type Text -AddToDefaultView | Out-Null
        }
    }

    if ($Required) {
        $field = Get-PnPField -List $ListName -Identity $InternalName
        $field.Required = $true
        $field.Update()
        Invoke-PnPQuery
    }

    Write-Host "  ✓ Added column: $DisplayName ($Type)" -ForegroundColor Green
}

# ══════════════════════════════════════════════════════════════════════════════
# LIST 1: Departments  (create first — Assets looks it up)
# ══════════════════════════════════════════════════════════════════════════════
Write-Host "`n[1/3] Provisioning 'Departments' list..." -ForegroundColor Yellow

$deptList = Get-PnPList -Identity "Departments" -ErrorAction SilentlyContinue
if (-not $deptList) {
    New-PnPList -Title "Departments" -Template GenericList -OnQuickLaunch | Out-Null
    Write-Host "  ✓ List 'Departments' created." -ForegroundColor Green
} else {
    Write-Host "  ↪ List 'Departments' already exists — adding missing columns." -ForegroundColor DarkGray
}

Add-ColumnIfMissing -ListName "Departments" -InternalName "DeptCode"  -DisplayName "Department Code" -Type "Text"
Add-ColumnIfMissing -ListName "Departments" -InternalName "Location"   -DisplayName "Location"        -Type "Text"
Add-ColumnIfMissing -ListName "Departments" -InternalName "DeptEmail"  -DisplayName "Department Email"-Type "Text"
Add-ColumnIfMissing -ListName "Departments" -InternalName "Manager"    -DisplayName "Manager"         -Type "User"

# Seed a few default departments
$defaultDepts = @("IT","Finance","HR","Operations","Sales","Marketing","Legal","Executive")
foreach ($dept in $defaultDepts) {
    $existing = Get-PnPListItem -List "Departments" -Query "<View><Query><Where><Eq><FieldRef Name='Title'/><Value Type='Text'>$dept</Value></Eq></Where></Query></View>"
    if (-not $existing) {
        Add-PnPListItem -List "Departments" -Values @{ Title = $dept } | Out-Null
        Write-Host "  ✓ Added department: $dept" -ForegroundColor Green
    }
}

# ══════════════════════════════════════════════════════════════════════════════
# LIST 2: Assets
# ══════════════════════════════════════════════════════════════════════════════
Write-Host "`n[2/3] Provisioning 'Assets' list..." -ForegroundColor Yellow

$assetsList = Get-PnPList -Identity "Assets" -ErrorAction SilentlyContinue
if (-not $assetsList) {
    New-PnPList -Title "Assets" -Template GenericList -OnQuickLaunch | Out-Null
    Write-Host "  ✓ List 'Assets' created." -ForegroundColor Green
} else {
    Write-Host "  ↪ List 'Assets' already exists — adding missing columns." -ForegroundColor DarkGray
}

# NOTE: 'Title' column (Asset Name) is already present on every SharePoint list.

Add-ColumnIfMissing -ListName "Assets" -InternalName "AssetID"         -DisplayName "Asset ID"               -Type "Text"     -Required $true
Add-ColumnIfMissing -ListName "Assets" -InternalName "Category"        -DisplayName "Category"               -Type "Choice"   -Choices @("Laptop","Desktop","Monitor","Phone","Tablet","Printer","Scanner","Camera","Vehicle","Furniture","Server","Networking","Other")
Add-ColumnIfMissing -ListName "Assets" -InternalName "Brand"           -DisplayName "Brand"                  -Type "Text"
Add-ColumnIfMissing -ListName "Assets" -InternalName "Model"           -DisplayName "Model"                  -Type "Text"
Add-ColumnIfMissing -ListName "Assets" -InternalName "SerialNumber"    -DisplayName "Serial Number"          -Type "Text"
Add-ColumnIfMissing -ListName "Assets" -InternalName "Status"          -DisplayName "Status"                 -Type "Choice"   -Choices @("Available","Checked Out","Under Repair","Retired","Lost") -Required $true
Add-ColumnIfMissing -ListName "Assets" -InternalName "CurrentLocation" -DisplayName "Current Location"       -Type "Text"
Add-ColumnIfMissing -ListName "Assets" -InternalName "Department"      -DisplayName "Department"             -Type "Text"
Add-ColumnIfMissing -ListName "Assets" -InternalName "AssignedToName"  -DisplayName "Assigned To (Name)"    -Type "Text"
Add-ColumnIfMissing -ListName "Assets" -InternalName "AssignedToEmail" -DisplayName "Assigned To (Email)"   -Type "Text"
Add-ColumnIfMissing -ListName "Assets" -InternalName "LastCheckOutDate"-DisplayName "Last Check-Out Date"   -Type "DateTime"
Add-ColumnIfMissing -ListName "Assets" -InternalName "PurchaseDate"    -DisplayName "Purchase Date"         -Type "DateTime"
Add-ColumnIfMissing -ListName "Assets" -InternalName "WarrantyExpiry"  -DisplayName "Warranty Expiry"       -Type "DateTime"
Add-ColumnIfMissing -ListName "Assets" -InternalName "PurchaseCost"    -DisplayName "Purchase Cost"         -Type "Currency"
Add-ColumnIfMissing -ListName "Assets" -InternalName "Notes"           -DisplayName "Notes"                 -Type "Note"

# Set default value for Status column
$statusField = Get-PnPField -List "Assets" -Identity "Status"
$statusField.DefaultValue = "Available"
$statusField.Update()
Invoke-PnPQuery
Write-Host "  ✓ Set default Status = Available" -ForegroundColor Green

# ══════════════════════════════════════════════════════════════════════════════
# LIST 3: AssetAssignments
# ══════════════════════════════════════════════════════════════════════════════
Write-Host "`n[3/3] Provisioning 'AssetAssignments' list..." -ForegroundColor Yellow

$assignList = Get-PnPList -Identity "AssetAssignments" -ErrorAction SilentlyContinue
if (-not $assignList) {
    New-PnPList -Title "AssetAssignments" -Template GenericList -OnQuickLaunch | Out-Null
    Write-Host "  ✓ List 'AssetAssignments' created." -ForegroundColor Green
} else {
    Write-Host "  ↪ List 'AssetAssignments' already exists — adding missing columns." -ForegroundColor DarkGray
}

# NOTE: 'Title' is set by the app to "AssetID - AssigneeName - Date".

Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "AssetTitle"          -DisplayName "Asset Name"               -Type "Text"
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "AssetID"             -DisplayName "Asset ID"                 -Type "Text"     -Required $true
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "AssignedToName"      -DisplayName "Assigned To (Name)"      -Type "Text"     -Required $true
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "AssignedToEmail"     -DisplayName "Assigned To (Email)"     -Type "Text"
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "AssignedBy"          -DisplayName "Assigned By"             -Type "Text"
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "Department"          -DisplayName "Department"              -Type "Text"
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "CheckOutDate"        -DisplayName "Check-Out Date"          -Type "DateTime" -Required $true
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "ExpectedReturnDate"  -DisplayName "Expected Return Date"    -Type "DateTime"
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "ActualReturnDate"    -DisplayName "Actual Return Date"      -Type "DateTime"
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "CheckOutLocation"    -DisplayName "Check-Out Location"      -Type "Text"
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "CheckInLocation"     -DisplayName "Check-In Location"       -Type "Text"
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "ConditionAtCheckout" -DisplayName "Condition at Check-Out"  -Type "Choice"   -Choices @("Excellent","Good","Fair","Poor","Damaged")
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "ConditionAtCheckin"  -DisplayName "Condition at Check-In"   -Type "Choice"   -Choices @("Excellent","Good","Fair","Poor","Damaged")
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "AssignmentStatus"    -DisplayName "Assignment Status"       -Type "Choice"   -Choices @("Active","Returned","Overdue") -Required $true
Add-ColumnIfMissing -ListName "AssetAssignments" -InternalName "Notes"               -DisplayName "Notes"                   -Type "Note"

# ── Done ───────────────────────────────────────────────────────────────────────
Write-Host "`n═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host " Asset Register SharePoint setup complete!" -ForegroundColor Green
Write-Host " Lists created at: $SiteUrl" -ForegroundColor Green
Write-Host "═══════════════════════════════════════════════════════════`n" -ForegroundColor Cyan
Write-Host " NEXT STEPS:" -ForegroundColor Yellow
Write-Host "  1. Go to make.powerapps.com and import AssetRegister.msapp" -ForegroundColor White
Write-Host "  2. When prompted, connect each data source to this SharePoint site" -ForegroundColor White
Write-Host "  3. Import your existing Excel data using Assets_Template.csv" -ForegroundColor White
Write-Host "  4. Publish and share the app with your team`n" -ForegroundColor White
