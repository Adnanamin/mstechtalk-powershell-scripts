<#
.SYNOPSIS
    Read-only check of why OneDrive Known Folder Move fails on this PC.
.DESCRIPTION
    Shows where Desktop, Documents and Pictures point, which OneDrive KFM
    policies are set, and files that block folder backup (long paths,
    invalid names, nested known folders). Changes nothing.
.NOTES
    Author:      Adnan Amin (MSTechTalk.com)
    PowerShell:  5.1 or 7.x on Windows 10/11
    Permissions: Run as the signed-in user (not elevated, not SYSTEM)
    Tested:      17 Dec 2026, Windows 11 (folders already in OneDrive)
.LINK
    https://mstechtalk.com/onedrive-known-folder-move-still-broken-heres-the-fix/
#>
[CmdletBinding()]
param(
    [int]$MaxFilesToList = 20
)

$shellKey  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
$policyKey = 'HKLM:\SOFTWARE\Policies\Microsoft\OneDrive'
$explorerPolicyKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer'

# 1. Where each known folder points
$folders = [ordered]@{ Desktop = 'Desktop'; Documents = 'Personal'; Pictures = 'My Pictures' }
$folderReport = foreach ($name in $folders.Keys) {
    $raw  = (Get-ItemProperty -Path $shellKey -Name $folders[$name] -ErrorAction SilentlyContinue).($folders[$name])
    $path = [Environment]::ExpandEnvironmentVariables([string]$raw)
    [PSCustomObject]@{
        Folder      = $name
        Path        = $path
        InOneDrive  = $path -like '*OneDrive*'
        NetworkPath = $path -like '\\*'
    }
}
Write-Output "`n== Known folder locations =="
$folderReport | Format-Table -AutoSize

# 2. OneDrive KFM policies
$policyNames = 'KFMSilentOptIn','KFMSilentOptInDesktop','KFMSilentOptInDocuments','KFMSilentOptInPictures',
               'KFMOptInWithWizard','KFMBlockOptIn','KFMBlockOptOut','SilentAccountConfig'
$policies = Get-ItemProperty -Path $policyKey -ErrorAction SilentlyContinue
Write-Output "== OneDrive KFM policies (HKLM) =="
foreach ($p in $policyNames) {
    $value = if ($policies -and $policies.PSObject.Properties[$p]) { $policies.$p } else { '(not set)' }
    '{0,-26} {1}' -f $p, $value
}
if ($policies -and $policies.PSObject.Properties['KFMBlockOptIn']) {
    Write-Warning 'KFMBlockOptIn is set. It blocks Known Folder Move (1) or moves folders back to the PC (2).'
}

# 3. "Prohibit User from manually redirecting Profile Folders"
$block = (Get-ItemProperty -Path $explorerPolicyKey -Name DisablePersonalDirChange -ErrorAction SilentlyContinue).DisablePersonalDirChange
if ($block -eq 1) {
    Write-Warning 'Prohibit User from manually redirecting Profile Folders is ENABLED. Known Folder Move fails with 0x80070005.'
}

# 4. Files that block folder backup (local folders only)
$badChars = '[\\:/*?<>"|]'
foreach ($f in ($folderReport | Where-Object { -not $_.InOneDrive -and -not $_.NetworkPath -and (Test-Path $_.Path) })) {
    $items = Get-ChildItem -Path $f.Path -Recurse -Force -ErrorAction SilentlyContinue
    $problems = foreach ($i in $items) {
        if ($i.FullName.Length -ge 260) { [PSCustomObject]@{ Issue = 'Path over 260 characters'; Item = $i.FullName } }
        elseif ($i.Name -match $badChars -or $i.Name.StartsWith(' ')) { [PSCustomObject]@{ Issue = 'Name not allowed'; Item = $i.FullName } }
        elseif ($i.PSIsContainer -and $i.Name -in 'Desktop','Documents','Pictures','OneDrive') { [PSCustomObject]@{ Issue = 'Nested known folder'; Item = $i.FullName } }
        elseif ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { [PSCustomObject]@{ Issue = 'Reparse point (junction or symlink)'; Item = $i.FullName } }
    }
    Write-Output "`n== Blocking items in $($f.Folder) ($(@($problems).Count) found) =="
    $problems | Select-Object -First $MaxFilesToList | Format-Table -AutoSize -Wrap
}
