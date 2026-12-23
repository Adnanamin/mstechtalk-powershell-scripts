<#
.SYNOPSIS
    Adds or removes a site collection admin on one or more
    SharePoint Online sites with Set-SPOUser.
.DESCRIPTION
    For each site, the script reads the current site collection
    admins, skips sites where nothing needs to change, and calls
    Set-SPOUser to add (or, with -Remove, take away) the user.
    It returns one row per site with the result and the admins
    after the change.

    Run it with -WhatIf first: it then only reports what it
    would change.

    Sign in with Connect-SPOService before you run it. You need
    the SharePoint Administrator role.
.PARAMETER SiteUrl
    One or more site addresses. Accepts pipeline input, for
    example from Get-SPOSite or Import-Csv.
.PARAMETER User
    Sign-in name (UPN) of the user to add or remove.
.PARAMETER Remove
    Removes the user as site collection admin instead.
.EXAMPLE
    .\Set-SiteCollectionAdmin.ps1 -User 'megan@contoso.com' `
        -SiteUrl 'https://contoso.sharepoint.com/sites/HR' -WhatIf
.EXAMPLE
    Import-Csv .\sites.csv |
        .\Set-SiteCollectionAdmin.ps1 -User 'megan@contoso.com'
.NOTES
    Author:      Adnan Amin (MSTechTalk.com)
    Module:      Microsoft.Online.SharePoint.PowerShell
    Requires:    SPO
    Permissions: SharePoint Administrator
    Level:       Site
    Tested:      22 December 2026 in my tenant
                 (PowerShell 7.6.11, SPO module 16.0.27814)
.LINK
    Set-SPOUser
#>
#Requires -Modules Microsoft.Online.SharePoint.PowerShell
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory, ValueFromPipeline,
        ValueFromPipelineByPropertyName)]
    [Alias('Url')]
    [string[]]$SiteUrl,

    [Parameter(Mandatory)]
    [string]$User,

    [switch]$Remove
)

begin {
    try { $null = Get-SPOTenant -ErrorAction Stop }
    catch { throw 'Not connected. Run Connect-SPOService first.' }

    $makeAdmin = -not $Remove
    $verb = if ($Remove) { 'Remove' } else { 'Add' }

    # Current site collection admins of a site, as login names
    function Get-SiteAdmin ([string]$Url) {
        Get-SPOUser -Site $Url -Limit All |
            Where-Object IsSiteAdmin |
            ForEach-Object { $_.LoginName }
    }
}

process {
    foreach ($url in $SiteUrl) {
        $row = [ordered]@{
            SiteUrl = $url; User = $User; Action = $verb
            Result = ''; AdminsAfter = ''
        }
        try {
            $admins = @(Get-SiteAdmin $url)
            $isAdmin = $admins -contains $User

            if ($isAdmin -eq $makeAdmin) {
                $row.Result = 'No change needed'
            }
            elseif ($PSCmdlet.ShouldProcess($url,
                    "$verb site collection admin $User")) {
                $null = Set-SPOUser -Site $url -LoginName $User `
                    -IsSiteCollectionAdmin $makeAdmin `
                    -ErrorAction Stop
                $row.Result = 'Done'
                $admins = @(Get-SiteAdmin $url)
            }
            else {
                $row.Result = 'WhatIf: would change'
            }
            $row.AdminsAfter = $admins -join '; '
        }
        catch {
            $row.Result = "Failed: $($_.Exception.Message)"
        }
        [pscustomobject]$row
    }
}
