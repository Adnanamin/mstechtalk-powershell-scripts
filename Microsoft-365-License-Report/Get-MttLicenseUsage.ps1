#Requires -Version 7.4
#Requires -Modules Microsoft.Graph.Identity.DirectoryManagement

function Get-MttLicenseUsage {
    <#
    .SYNOPSIS
        Lists every Microsoft 365 license product in the tenant with purchased, assigned and unassigned counts.
    .DESCRIPTION
        Returns one row per product, so you can see before a renewal which licenses nobody is using. Free and
        trial products can show 10,000 licenses or more, so don't add up the Unassigned column.

        The function is read-only. It doesn't connect and doesn't export: sign in with Connect-MgGraph first,
        and pipe the result to Export-Csv.
    .PARAMETER SkuPartNumber
        Return only these products, for example SPE_E5. Wildcards allowed. Default: all products.
    .EXAMPLE
        Get-MttLicenseUsage

        All products in the tenant.
    .EXAMPLE
        Get-MttLicenseUsage | Export-Csv .\LicenseUsage.csv -NoTypeInformation -Encoding UTF8

        Saves the report as a CSV file.
    .EXAMPLE
        Get-MttLicenseUsage | Where-Object { $_.Purchased -gt 0 -and $_.Assigned -eq 0 }

        Products that nobody uses.
    .OUTPUTS
        MSTechTalk.LicenseUsage

        SkuPartNumber, CapabilityStatus, Purchased, Assigned, Unassigned, SkuId
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      Microsoft.Graph.Identity.DirectoryManagement 2.x
        Requires:    Graph (Connect-MgGraph -Scopes Organization.Read.All)
        Permissions: Delegated Organization.Read.All
        Level:       Tenant
        Tested:      30 December 2026
    .LINK
        https://mstechtalk.com/microsoft-365-license-report-powershell/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.LicenseUsage')]
    param(
        [string[]]$SkuPartNumber = '*'
    )

    begin {
        if (-not (Get-MgContext)) {
            throw 'Get-MttLicenseUsage needs a Microsoft Graph connection. Run: Connect-MgGraph -Scopes Organization.Read.All'
        }
    }

    end {
        Get-MgSubscribedSku -All -ErrorAction Stop | Sort-Object SkuPartNumber | ForEach-Object {
            $sku = $_
            if (-not ($SkuPartNumber | Where-Object { $sku.SkuPartNumber -like $_ })) { return }

            [PSCustomObject]@{
                PSTypeName       = 'MSTechTalk.LicenseUsage'
                SkuPartNumber    = $sku.SkuPartNumber
                CapabilityStatus = $sku.CapabilityStatus
                Purchased        = $sku.PrepaidUnits.Enabled
                Assigned         = $sku.ConsumedUnits
                Unassigned       = $sku.PrepaidUnits.Enabled - $sku.ConsumedUnits
                SkuId            = $sku.SkuId
            }
        }
    }
}
