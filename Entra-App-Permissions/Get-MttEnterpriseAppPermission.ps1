#Requires -Version 7.4
#Requires -Modules Microsoft.Graph.Applications

function Get-MttEnterpriseAppPermission {
    <#
    .SYNOPSIS
        Lists the application and delegated permissions granted to enterprise apps in the tenant.
    .DESCRIPTION
        Read-only. Returns one row per granted permission for each enterprise app (service principal),
        with a flag for permissions on a watch list (mail, files, sites, Teams messages). Use it before
        connecting an AI tool such as Gemini Enterprise, or to find old apps that still hold broad access.
        Microsoft first-party apps are skipped unless -IncludeMicrosoftApps is used.
    .PARAMETER DisplayName
        Filter on the app's display name. Wildcards allowed. Default: all apps.
    .PARAMETER WatchList
        Permissions to flag in the OnWatchList column. Default covers mail, files, sites and Teams messages.
    .PARAMETER IncludeMicrosoftApps
        Include Microsoft first-party service principals (slow on large tenants).
    .EXAMPLE
        Get-MttEnterpriseAppPermission -DisplayName '*Gemini*'
    .EXAMPLE
        Get-MttEnterpriseAppPermission | Where-Object OnWatchList | Export-Csv .\AppPermissions.csv -NoTypeInformation -Encoding UTF8
    .OUTPUTS
        MSTechTalk.EnterpriseAppPermission
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      Microsoft.Graph.Applications 2.x
        Requires:    Graph
        Permissions: Application.Read.All, Directory.Read.All (delegated)
        Level:       Tenant
        Tested:      10 December 2026 on the MST demo tenant: 33 apps, 335 permission rows in 17 seconds
                     (Microsoft.Graph.Applications 2.42.0, PowerShell 7.6.10)
    .LINK
        https://mstechtalk.com/gemini-enterprise-microsoft-365-permissions/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.EnterpriseAppPermission')]
    param(
        [string]$DisplayName = '*',

        [string[]]$WatchList = @(
            'Mail.Read', 'Mail.ReadWrite', 'Mail.Send', 'Calendars.ReadWrite', 'MailboxSettings.ReadWrite',
            'Sites.FullControl.All', 'Sites.ReadWrite.All', 'Sites.Manage.All', 'Sites.Selected',
            'Files.ReadWrite.All', 'AllSites.FullControl', 'AllSites.Write',
            'ChannelMessage.Send', 'ChatMessage.Send'
        ),

        [switch]$IncludeMicrosoftApps
    )

    begin {
        if (-not (Get-MgContext)) {
            throw 'Get-MttEnterpriseAppPermission needs a Microsoft Graph connection. Run: Connect-MgGraph -Scopes Application.Read.All, Directory.Read.All'
        }
        # Microsoft first-party apps are owned by this tenant ID
        $microsoftTenantId = 'f8cdef31-a31e-4b4a-93e4-5f571e91255a'
        $resourceCache = @{}
    }

    process {
        $servicePrincipals = Get-MgServicePrincipal -All -Filter "servicePrincipalType eq 'Application'" -Property Id, AppId, DisplayName, AppOwnerOrganizationId -ErrorAction Stop |
            Where-Object { $_.DisplayName -like $DisplayName }

        if (-not $IncludeMicrosoftApps) {
            $servicePrincipals = @($servicePrincipals | Where-Object { $_.AppOwnerOrganizationId -ne $microsoftTenantId })
        }

        $i = 0
        foreach ($sp in $servicePrincipals) {
            $i++
            Write-Progress -Activity 'Reading enterprise app permissions' -Status $sp.DisplayName -PercentComplete ($i / [math]::Max($servicePrincipals.Count, 1) * 100)
            try {
                # Application permissions (app role assignments)
                foreach ($assignment in Get-MgServicePrincipalAppRoleAssignment -ServicePrincipalId $sp.Id -All -ErrorAction Stop) {
                    if (-not $resourceCache.ContainsKey($assignment.ResourceId)) {
                        $resourceCache[$assignment.ResourceId] = Get-MgServicePrincipal -ServicePrincipalId $assignment.ResourceId -Property Id, DisplayName, AppRoles -ErrorAction Stop
                    }
                    $resource = $resourceCache[$assignment.ResourceId]
                    $roleName = ($resource.AppRoles | Where-Object { $_.Id -eq $assignment.AppRoleId }).Value

                    [PSCustomObject]@{
                        PSTypeName     = 'MSTechTalk.EnterpriseAppPermission'
                        AppDisplayName = $sp.DisplayName
                        AppId          = $sp.AppId
                        PermissionType = 'Application'
                        Resource       = $resource.DisplayName
                        Permission     = $roleName
                        ConsentType    = 'Admin (application)'
                        OnWatchList    = $WatchList -contains $roleName
                    }
                }

                # Delegated permissions (OAuth2 permission grants)
                foreach ($grant in Get-MgServicePrincipalOauth2PermissionGrant -ServicePrincipalId $sp.Id -All -ErrorAction Stop) {
                    if (-not $resourceCache.ContainsKey($grant.ResourceId)) {
                        $resourceCache[$grant.ResourceId] = Get-MgServicePrincipal -ServicePrincipalId $grant.ResourceId -Property Id, DisplayName, AppRoles -ErrorAction Stop
                    }
                    foreach ($scope in ($grant.Scope -split ' ' | Where-Object { $_ })) {
                        [PSCustomObject]@{
                            PSTypeName     = 'MSTechTalk.EnterpriseAppPermission'
                            AppDisplayName = $sp.DisplayName
                            AppId          = $sp.AppId
                            PermissionType = 'Delegated'
                            Resource       = $resourceCache[$grant.ResourceId].DisplayName
                            Permission     = $scope
                            ConsentType    = if ($grant.ConsentType -eq 'AllPrincipals') { 'All users (admin)' } else { 'Single user' }
                            OnWatchList    = $WatchList -contains $scope
                        }
                    }
                }
            }
            catch {
                Write-Warning "Skipped $($sp.DisplayName): $($_.Exception.Message)"
            }
        }
        Write-Progress -Activity 'Reading enterprise app permissions' -Completed
    }
}
