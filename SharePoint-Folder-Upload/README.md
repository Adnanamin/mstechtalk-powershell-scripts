# SharePoint folder upload

Script for the MSTechTalk post [Upload a folder structure to SharePoint: 4 ways (with PowerShell)](https://mstechtalk.com/four-ways-to-upload-folder-structure-and-files-to-sharepoint/) by Adnan Amin.

`Copy-FolderToSharePoint.ps1` uploads a local folder, with every subfolder and file, to a SharePoint document library. Empty folders come across too. It returns one row per file, so you can keep a log of what was uploaded.

| Script | What it does | Changes anything? |
|---|---|---|
| `Copy-FolderToSharePoint.ps1` | Recreates a local folder tree in a library and uploads its files | **Yes**, with `-Apply` |

> **Warning:** with `-Apply` the script creates folders and uploads files. A file with the same name in the target folder is overwritten. Run it without `-Apply` first to see the plan, and try it on a test folder before a real one. To undo, delete the target folder in the library (it goes to the site recycle bin).

## Requirements

| | |
|---|---|
| **Requires** | PnP |
| **Level** | Library |
| **PowerShell** | 7.4 or later |
| **Module** | PnP.PowerShell 3.x |
| **Sign-in** | `Connect-PnPOnline` with your own Entra app registration |
| **Permissions** | Edit (Member) access to the target library |

## How to run it

```powershell
Connect-PnPOnline -Url https://contoso.sharepoint.com/sites/projects -ClientId $ClientId -Interactive

# Plan only: lists the folders and files, uploads nothing
.\Copy-FolderToSharePoint.ps1 -LocalPath C:\Projects\Contoso -Library "Shared Documents" -TargetFolder "Contoso"

# Upload and keep a log
.\Copy-FolderToSharePoint.ps1 -LocalPath C:\Projects\Contoso -Library "Shared Documents" -TargetFolder "Contoso" -Apply |
    Export-Csv .\Uploaded.csv -NoTypeInformation -Encoding UTF8
```

## Parameters

| Parameter | Required | Description |
|---|---|---|
| `LocalPath` | Yes | The local folder to upload |
| `Library` | Yes | The library's site-relative URL, for example `Shared Documents` |
| `TargetFolder` | No | Folder inside the library to upload into; created if it doesn't exist |
| `Apply` | No | Upload. Without it nothing changes |

## Output columns

| Column | Meaning |
|---|---|
| `LocalFile` | Full local path of the file |
| `ServerRelativeUrl` | Where the file is in SharePoint |
| `SizeKB` | File size in KB |
| `Status` | `Uploaded`, or `Failed:` with the error |

## Notes

- Large uploads: Add-PnPFile uploads in chunks, but for a whole file share use Migration Manager instead.
- Created and modified dates are set to the upload time. Migration Manager and SPMT keep the original dates.

Tested 20 December 2026 with PnP.PowerShell 3.5.0 on PowerShell 7.6.11.
