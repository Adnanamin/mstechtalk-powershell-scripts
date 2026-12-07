#Requires -Version 5.1

function Get-MttSharingSetting {
    <#
    .SYNOPSIS
        Lists the tenant sharing settings that matter for SharePoint governance, with a recommended value for each.
    .DESCRIPTION
        Reads 14 sharing properties from Get-SPOTenant and returns one row per setting with the current value,
        the value recommended in the MSTechTalk SharePoint governance series and whether the tenant meets it.

        The recommended values are a starting point for an internal collaboration tenant, not a Microsoft
        baseline. Agree your own values, then compare with CurrentValue.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-SPOService first,
        and pipe the result to Export-Csv.

        In PowerShell 7, load the SharePoint Online Management Shell with
        Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell before you connect.
    .EXAMPLE
        Get-MttSharingSetting

        Lists every sharing setting with its current and recommended value.
    .EXAMPLE
        Get-MttSharingSetting | Where-Object { -not $_.MeetsRecommendation }

        Only the settings that are more open than recommended.
    .EXAMPLE
        Get-MttSharingSetting | Export-Csv .\SharingSettings.csv -NoTypeInformation -Encoding UTF8

        Saves the result as a CSV file.
    .OUTPUTS
        MSTechTalk.SharingSetting

        Setting              Name of the setting as the SharePoint admin center shows it
        TenantProperty       Get-SPOTenant property behind it
        CurrentValue         Value on the tenant now
        RecommendedValue     Value recommended in the governance series
        MeetsRecommendation  True when the current value is as strict as the recommendation
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      Microsoft.Online.SharePoint.PowerShell (SharePoint Online Management Shell)
        Requires:    SPO (these tenant settings are only exposed by Get-SPOTenant)
        Permissions: SharePoint Administrator
        Level:       Tenant
        Tested:      6 December 2026 on the author's demo tenant (PowerShell 7.6, SharePoint Online Management Shell 16.0.27814.12015)
        No #Requires -Modules line: in PowerShell 7 that line would load the module without
        -UseWindowsPowerShell, so the function checks for it in begin instead.
    .LINK
        https://mstechtalk.com/sharepoint-external-sharing-governance/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.SharingSetting')]
    param()

    begin {
        $connectHint = 'Connect-SPOService -Url https://<tenant>-admin.sharepoint.com'
        if (-not (Get-Command Get-SPOTenant -ErrorAction SilentlyContinue)) {
            throw "Get-MttSharingSetting needs the SharePoint Online Management Shell. In PowerShell 7 run: Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell, then $connectHint"
        }
    }

    process {
        try {
            $tenant = Get-SPOTenant -ErrorAction Stop -Verbose:$false
        }
        catch {
            throw "Get-MttSharingSetting needs a SharePoint Online Management Shell connection. Run: $connectHint"
        }

        # Sharing levels from strictest to most open
        $levels = 'Disabled', 'ExistingExternalUserSharingOnly', 'ExternalUserSharingOnly', 'ExternalUserAndGuestSharing'

        $map = @(
            @{ Setting = 'External sharing: SharePoint'; Property = 'SharingCapability'; Recommended = 'ExternalUserSharingOnly'
               Test = { param($v) $levels.IndexOf("$v") -le $levels.IndexOf('ExternalUserSharingOnly') } }
            @{ Setting = 'External sharing: OneDrive'; Property = 'OneDriveSharingCapability'; Recommended = 'ExternalUserSharingOnly'
               Test = { param($v) $levels.IndexOf("$v") -le $levels.IndexOf('ExternalUserSharingOnly') } }
            @{ Setting = 'Default link type'; Property = 'DefaultSharingLinkType'; Recommended = 'Direct'
               Test = { param($v) "$v" -eq 'Direct' } }
            @{ Setting = 'Default link permission'; Property = 'DefaultLinkPermission'; Recommended = 'View'
               Test = { param($v) "$v" -eq 'View' } }
            @{ Setting = 'Anyone links expire after (days)'; Property = 'RequireAnonymousLinksExpireInDays'; Recommended = '1 to 30'
               Test = { param($v) [int]$v -ge 1 -and [int]$v -le 30 } }
            @{ Setting = 'Anyone link permission: files'; Property = 'FileAnonymousLinkType'; Recommended = 'View'
               Test = { param($v) "$v" -eq 'View' } }
            @{ Setting = 'Anyone link permission: folders'; Property = 'FolderAnonymousLinkType'; Recommended = 'View'
               Test = { param($v) "$v" -eq 'View' } }
            @{ Setting = 'Guest access expires automatically'; Property = 'ExternalUserExpirationRequired'; Recommended = 'True'
               Test = { param($v) [bool]$v } }
            @{ Setting = 'Guest access expires after (days)'; Property = 'ExternalUserExpireInDays'; Recommended = '1 to 90'
               Test = { param($v) [int]$v -ge 1 -and [int]$v -le 90 } }
            @{ Setting = "Guests can't share items they don't own"; Property = 'PreventExternalUsersFromResharing'; Recommended = 'True'
               Test = { param($v) [bool]$v } }
            @{ Setting = 'Limit sharing by domain'; Property = 'SharingDomainRestrictionMode'; Recommended = 'AllowList or BlockList'
               Test = { param($v) "$v" -ne 'None' } }
            @{ Setting = 'Show "Everyone" in the people picker'; Property = 'ShowEveryoneClaim'; Recommended = 'False'
               Test = { param($v) -not [bool]$v } }
            @{ Setting = 'Show "All users" in the people picker'; Property = 'ShowAllUsersClaim'; Recommended = 'False'
               Test = { param($v) -not [bool]$v } }
            @{ Setting = 'Show "Everyone except external users" in the people picker'; Property = 'ShowEveryoneExceptExternalUsersClaim'; Recommended = 'False'
               Test = { param($v) -not [bool]$v } }
        )

        foreach ($m in $map) {
            if ($tenant.PSObject.Properties.Name -notcontains $m.Property) {
                Write-Warning "Skipped '$($m.Setting)': this module version has no $($m.Property) property."
                continue
            }
            $value = $tenant.($m.Property)
            $meets = $false
            try { $meets = [bool](& $m.Test $value) } catch { $meets = $false }

            [PSCustomObject]@{
                PSTypeName          = 'MSTechTalk.SharingSetting'
                Setting             = $m.Setting
                TenantProperty      = $m.Property
                CurrentValue        = "$value"
                RecommendedValue    = $m.Recommended
                MeetsRecommendation = $meets
            }
        }
    }
}
