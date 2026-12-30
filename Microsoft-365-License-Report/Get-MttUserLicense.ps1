#Requires -Version 7.4
#Requires -Modules Microsoft.Graph.Users, Microsoft.Graph.Identity.DirectoryManagement

function Get-MttUserLicense {
    <#
    .SYNOPSIS
        Lists the Microsoft 365 licenses of every user with the last successful sign-in.
    .DESCRIPTION
        Returns one row per user and license, so you can see who has which license, who hasn't signed in for a
        while and which licenses are on disabled accounts.

        Status is one of: Active, Inactive (no successful sign-in within -Days), No sign-in found, Account disabled.
        "No sign-in found" isn't proof that the account is unused: Microsoft records the last successful sign-in
        only from 1 December 2023, and the date can be up to 24 hours behind.

        When License shows an ID instead of a name, the product is no longer in the tenant, but the old assignment
        is still on the user.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-MgGraph first,
        and pipe the result to Export-Csv.
    .PARAMETER User
        One user, by user principal name. Default: all users.
    .PARAMETER Days
        A user with no successful sign-in in this number of days is reported as Inactive. Default: 90.
    .PARAMETER SkuPartNumber
        Return only these licenses, for example SPE_E5. Wildcards allowed. Default: all licenses.
    .EXAMPLE
        Get-MttUserLicense -User megan@contoso.com

        The licenses of one user.
    .EXAMPLE
        Get-MttUserLicense | Export-Csv .\UserLicenses.csv -NoTypeInformation -Encoding UTF8

        Saves the report for all users as a CSV file.
    .EXAMPLE
        Get-MttUserLicense -Days 60 | Where-Object Status -ne 'Active'

        Licensed users with no successful sign-in in the last 60 days, and disabled accounts.
    .OUTPUTS
        MSTechTalk.UserLicense

        UserPrincipalName, DisplayName, License, AssignedBy, AccountEnabled, LastSignIn, DaysInactive, Status, SkuId
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      Microsoft.Graph.Users and Microsoft.Graph.Identity.DirectoryManagement 2.x
        Requires:    Graph (Connect-MgGraph -Scopes User.Read.All, Organization.Read.All, AuditLog.Read.All)
        Permissions: Delegated User.Read.All, Organization.Read.All and AuditLog.Read.All. The last sign-in needs
                     Microsoft Entra ID P1 or P2
        Level:       Tenant, User
        Tested:      30 December 2026
    .LINK
        https://mstechtalk.com/microsoft-365-license-report-powershell/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.UserLicense')]
    param(
        [string]$User,

        [ValidateRange(1, 3650)]
        [int]$Days = 90,

        [string[]]$SkuPartNumber = '*'
    )

    begin {
        if (-not (Get-MgContext)) {
            throw 'Get-MttUserLicense needs a Microsoft Graph connection. Run: Connect-MgGraph -Scopes User.Read.All, Organization.Read.All, AuditLog.Read.All'
        }
    }

    end {
        # License names by ID
        $skuName = @{}
        Get-MgSubscribedSku -All -ErrorAction Stop | ForEach-Object { $skuName["$($_.SkuId)"] = $_.SkuPartNumber }

        $request = @{
            Property    = 'Id', 'DisplayName', 'UserPrincipalName', 'AccountEnabled', 'LicenseAssignmentStates', 'SignInActivity'
            ErrorAction = 'Stop'
        }
        if ($User) {
            $request.Filter = "userPrincipalName eq '$($User -replace "'", "''")'"
        }
        else {
            # 500 is the largest page size when SignInActivity is selected
            $request.All = $true
            $request.PageSize = 500
        }

        $now = [datetime]::UtcNow
        $found = 0
        Get-MgUser @request | ForEach-Object {
            $account = $_
            $found++
            try {
                $last = $account.SignInActivity.LastSuccessfulSignInDateTime
                $inactive = if ($last) { [int]($now - $last.ToUniversalTime()).TotalDays } else { $null }

                $status = if (-not $account.AccountEnabled) { 'Account disabled' }
                          elseif (-not $last)               { 'No sign-in found' }
                          elseif ($inactive -gt $Days)      { 'Inactive' }
                          else                              { 'Active' }

                # The same license can come directly and from a group, so group the assignments by license
                $account.LicenseAssignmentStates | Where-Object SkuId | Group-Object SkuId | ForEach-Object {
                    $skuId = $_.Name
                    $license = if ($skuName[$skuId]) { $skuName[$skuId] } else { $skuId }
                    if (-not ($SkuPartNumber | Where-Object { $license -like $_ })) { return }

                    $assignedBy = $_.Group | ForEach-Object { if ($_.AssignedByGroup) { 'Group' } else { 'Direct' } } | Sort-Object -Unique

                    [PSCustomObject]@{
                        PSTypeName        = 'MSTechTalk.UserLicense'
                        UserPrincipalName = $account.UserPrincipalName
                        DisplayName       = $account.DisplayName
                        License           = $license
                        AssignedBy        = $assignedBy -join ' + '
                        AccountEnabled    = $account.AccountEnabled
                        LastSignIn        = $last
                        DaysInactive      = $inactive
                        Status            = $status
                        SkuId             = $skuId
                    }
                }
            }
            catch {
                Write-Warning "Skipped $($account.UserPrincipalName): $($_.Exception.Message)"
            }
        }
        if ($User -and -not $found) { Write-Warning "User $User was not found." }
    }
}
