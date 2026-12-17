# OneDrive Known Folder Move check

Script for the MSTechTalk post [OneDrive Known Folder Move not working? How to fix it](https://mstechtalk.com/onedrive-known-folder-move-still-broken-heres-the-fix/) by Adnan Amin.

`Test-OneDriveKfmReadiness.ps1` checks one Windows PC and shows why Known Folder Move (folder backup) fails. It only reads; it changes nothing on the PC. It is a standalone diagnostic for a local PC, so it isn't a module function (see [CONVENTIONS.md](../CONVENTIONS.md)).

| Script | What it does | Changes anything? |
|---|---|---|
| `Test-OneDriveKfmReadiness.ps1` | Shows where Desktop, Documents and Pictures point, which OneDrive KFM policies are set, and files that block folder backup | No |
| `Run-KfmCheck.cmd` | Double-click launcher: runs the script and saves the output to `kfm-check-result.txt` | No |

## What it checks

1. **Known folder locations:** where Desktop, Documents and Pictures point, whether that is inside OneDrive, and whether it is a network path (old Windows Folder Redirection).
2. **OneDrive KFM policies** in `HKLM\SOFTWARE\Policies\Microsoft\OneDrive`: `KFMSilentOptIn`, `KFMSilentOptInDesktop`, `KFMSilentOptInDocuments`, `KFMSilentOptInPictures`, `KFMOptInWithWizard`, `KFMBlockOptIn`, `KFMBlockOptOut` and `SilentAccountConfig`. It warns when `KFMBlockOptIn` is set.
3. **"Prohibit User from manually redirecting Profile Folders"** (`DisablePersonalDirChange`). When it is enabled, folder backup fails with error 0x80070005.
4. **Blocking items** in folders that haven't moved yet: paths of 260 characters or more, names OneDrive doesn't allow, nested known folders and reparse points (junctions or symlinks).

## Prerequisites

- Windows 10 or 11, Windows PowerShell 5.1 or PowerShell 7.
- No module and no sign-in.
- Run it as the signed-in user, not elevated and not as SYSTEM, because it reads that user's folders.

## How to run

Double-click `Run-KfmCheck.cmd`, or run it in PowerShell:

```powershell
.\Test-OneDriveKfmReadiness.ps1
.\Test-OneDriveKfmReadiness.ps1 -MaxFilesToList 50   # list more blocking items per folder
```

| Parameter | Description |
|---|---|
| `-MaxFilesToList` | Most blocking items to list for each folder. Default `20`. |

## Reading the output

- All three folders show `InOneDrive True`: Known Folder Move has worked on this PC.
- `NetworkPath True`: the folder is still redirected to a file share. Move the content and turn off the Folder Redirection GPO before you enable KFM (order in the blog post).
- A warning about the redirect policy: set it to Not configured, then try again.
- Blocking items: fix or move them, then open OneDrive **Settings > Sync and backup > Manage backup**.

The output shows the user's folder paths and your tenant ID. Blur them before you share a screenshot.

Tested: 17 December 2026 on Windows 11.
