#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

<#
.SYNOPSIS
    Uploads a local folder, with all its subfolders and files, to a SharePoint document library.

.DESCRIPTION
    Recreates the local folder structure in the library (empty folders included), then uploads every file
    into the matching folder. Returns one object per uploaded file, so you can export a log.

    Without -Apply the script changes nothing: it lists the folders it would create and the files it would
    upload. With -Apply it uploads. A file with the same name in the target folder is overwritten.

    The script doesn't connect: run Connect-PnPOnline to the target site first.

    Module      : PnP.PowerShell 3.x, with your own Entra app registration
    Permissions : Edit (Member) access to the target library

.PARAMETER LocalPath
    The local folder to upload, for example C:\Projects\Contoso.
.PARAMETER Library
    The library's site-relative URL, for example "Shared Documents".
.PARAMETER TargetFolder
    Optional folder inside the library to upload into. Created if it doesn't exist.
.PARAMETER Apply
    Upload the files. Without it the script only shows what it would do.

.EXAMPLE
    # Plan only: nothing is uploaded
    Connect-PnPOnline -Url https://contoso.sharepoint.com/sites/projects -ClientId <app-id> -Interactive
    .\Copy-FolderToSharePoint.ps1 -LocalPath C:\Projects\Contoso -Library "Shared Documents" -TargetFolder "Contoso"

.EXAMPLE
    # Upload and keep a log
    .\Copy-FolderToSharePoint.ps1 -LocalPath C:\Projects\Contoso -Library "Shared Documents" -TargetFolder "Contoso" -Apply |
        Export-Csv C:\Reports\Uploaded.csv -NoTypeInformation -Encoding UTF8

.NOTES
    Author : Adnan Amin, MSTechTalk.com
    Post   : https://mstechtalk.com/four-ways-to-upload-folder-structure-and-files-to-sharepoint/
    Tested : 20 December 2026, PnP.PowerShell 3.5.0 on PowerShell 7.6.11
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$LocalPath,
    [Parameter(Mandatory)][string]$Library,
    [string]$TargetFolder = '',
    [switch]$Apply
)

if (-not (Get-PnPConnection -ErrorAction SilentlyContinue)) {
    throw 'Not connected. Run Connect-PnPOnline -Url <site URL> -ClientId <app-id> -Interactive first.'
}
if (-not $Apply) {
    Write-Host 'Plan only: nothing is uploaded. Add -Apply to upload.' -ForegroundColor Yellow
    $WhatIfPreference = $true
}

$rootItem = Get-Item -LiteralPath $LocalPath -ErrorAction Stop
$base = (($Library.Trim('/')) + '/' + ($TargetFolder.Trim('/'))).TrimEnd('/')

if ($PSCmdlet.ShouldProcess($base, 'Create folder')) {
    $null = Resolve-PnPFolder -SiteRelativePath $base
}

# Walk the tree folder by folder, building each target path from folder names,
# so short (8.3) or long local paths can't shift the SharePoint path.
$queue = [System.Collections.Generic.Queue[object]]::new()
$queue.Enqueue([PSCustomObject]@{ Dir = $rootItem; Target = $base })

while ($queue.Count -gt 0) {
    $current = $queue.Dequeue()

    # Files in this folder
    foreach ($item in Get-ChildItem -LiteralPath $current.Dir.FullName -File) {
        if ($PSCmdlet.ShouldProcess("$($current.Target)/$($item.Name)", 'Upload file')) {
            try {
                $file   = Add-PnPFile -Path $item.FullName -Folder $current.Target -ErrorAction Stop
                $status = 'Uploaded'
                $url    = $file.ServerRelativeUrl
            }
            catch {
                $status = "Failed: $($_.Exception.Message)"
                $url    = "$($current.Target)/$($item.Name)"
            }
            [PSCustomObject]@{
                LocalFile         = $item.FullName
                ServerRelativeUrl = $url
                SizeKB            = [math]::Round($item.Length / 1KB, 1)
                Status            = $status
            }
        }
    }

    # Subfolders: create them (empty ones too), then queue them
    foreach ($sub in Get-ChildItem -LiteralPath $current.Dir.FullName -Directory) {
        $target = "$($current.Target)/$($sub.Name)"
        if ($PSCmdlet.ShouldProcess($target, 'Create folder')) {
            $null = Resolve-PnPFolder -SiteRelativePath $target
        }
        $queue.Enqueue([PSCustomObject]@{ Dir = $sub; Target = $target })
    }
}
