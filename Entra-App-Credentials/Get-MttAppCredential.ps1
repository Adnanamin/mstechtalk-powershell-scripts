#Requires -Version 7.4
#Requires -Modules Microsoft.Graph.Authentication

function Get-MttAppCredential {
    <#
    .SYNOPSIS
        Lists the client secrets and certificates on Entra apps, with expiry date, owners and last use.
    .DESCRIPTION
        Read-only. Returns one row per credential, from app registrations and from enterprise apps
        (service principals). Use it to find apps that still sign in with a client secret, secrets that
        are about to expire, and secrets nobody has used. The secret value is never readable, and the
        function doesn't return the hint (first characters) either.
        Managed identities are not included, because Azure manages their credentials.
    .PARAMETER DisplayName
        Filter on the app's display name. Wildcards allowed. Default: all apps.
    .PARAMETER WarningDays
        A credential that ends within this number of days gets the status "Expires soon". Default: 30.
    .PARAMETER IncludeLastUsed
        Adds the last sign-in date of each credential. Uses a Microsoft Graph beta report and needs the
        AuditLog.Read.All scope. If the report can't be read, the function warns and continues without it.
    .EXAMPLE
        Get-MttAppCredential -DisplayName '*Migration*'
    .EXAMPLE
        Get-MttAppCredential -IncludeLastUsed | Where-Object CredentialType -eq 'Client secret' | Export-Csv .\AppSecrets.csv -NoTypeInformation -Encoding UTF8
    .OUTPUTS
        MSTechTalk.AppCredential
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      Microsoft.Graph.Authentication 2.x
        Requires:    Graph
        Permissions: Application.Read.All (delegated), plus AuditLog.Read.All for -IncludeLastUsed
        Level:       Tenant
        Tested:      2 January 2027 (18 credentials on 12 apps in 4.2 seconds)
    .LINK
        https://mstechtalk.com/entra-app-client-secrets-report/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.AppCredential')]
    param(
        [string]$DisplayName = '*',

        [ValidateRange(0, 730)]
        [int]$WarningDays = 30,

        [switch]$IncludeLastUsed
    )

    begin {
        if (-not (Get-MgContext)) {
            throw 'Get-MttAppCredential needs a Microsoft Graph connection. Run: Connect-MgGraph -Scopes Application.Read.All, AuditLog.Read.All'
        }

        function Get-GraphPage([string]$Uri) {
            while ($Uri) {
                $page = Invoke-MgGraphRequest -Method GET -Uri $Uri -OutputType PSObject -ErrorAction Stop
                $page.value
                $Uri = $page.'@odata.nextLink'
            }
        }

        function New-CredentialRow($App, [string]$Source, $Owners, $Credential, [string]$Type) {
            $end    = if ($Credential.endDateTime) { ([datetime]$Credential.endDateTime).ToUniversalTime() }
            $start  = if ($Credential.startDateTime) { ([datetime]$Credential.startDateTime).ToUniversalTime() }
            $days   = if ($end) { [int][math]::Floor(($end - $now).TotalDays) }
            $status = if (-not $end) { 'No end date' } elseif ($end -le $now) { 'Expired' } elseif ($days -le $WarningDays) { 'Expires soon' } else { 'Valid' }
            [PSCustomObject]@{
                PSTypeName     = 'MSTechTalk.AppCredential'
                AppDisplayName = $App.displayName
                AppId          = $App.appId
                Source         = $Source
                CredentialType = $Type
                CredentialName = $Credential.displayName
                StartDate      = $start
                EndDate        = $end
                DaysLeft       = $days
                LifetimeDays   = if ($start -and $end) { [int][math]::Round(($end - $start).TotalDays) }
                Status         = $status
                LastUsed       = $lastUsed["$($Credential.keyId)"]
                OwnerCount     = if ($null -ne $Owners) { @($Owners).Count }
                Owners         = if ($null -ne $Owners) { @($Owners.displayName) -join '; ' }
                KeyId          = $Credential.keyId
            }
        }

        # Microsoft first-party apps are owned by this tenant ID
        $microsoftTenantId = 'f8cdef31-a31e-4b4a-93e4-5f571e91255a'
        $now      = (Get-Date).ToUniversalTime()
        $lastUsed = @{}
    }

    process {
        if ($IncludeLastUsed) {
            try {
                Write-Progress -Activity 'Reading app credentials' -Status 'Last use of each credential (beta report)'
                foreach ($item in Get-GraphPage 'https://graph.microsoft.com/beta/reports/appCredentialSignInActivities') {
                    $used = $item.signInActivity.lastSignInDateTime
                    if (-not $used) { continue }
                    $used = ([datetime]$used).ToUniversalTime()
                    # One credential can have a row per resource, so keep the newest date
                    if (-not $lastUsed[$item.keyId] -or $used -gt $lastUsed[$item.keyId]) { $lastUsed[$item.keyId] = $used }
                }
            }
            catch {
                Write-Warning "The last used dates can't be read: $($_.Exception.Message)"
            }
        }

        # 1. App registrations
        Write-Progress -Activity 'Reading app credentials' -Status 'App registrations'
        $uri = 'https://graph.microsoft.com/v1.0/applications?$top=100&$select=id,appId,displayName,passwordCredentials,keyCredentials&$expand=owners($select=id,displayName)'
        foreach ($app in Get-GraphPage $uri) {
            if ($app.displayName -notlike $DisplayName) { continue }
            foreach ($secret in $app.passwordCredentials) { New-CredentialRow $app 'App registration' @($app.owners) $secret 'Client secret' }
            foreach ($key in $app.keyCredentials) { New-CredentialRow $app 'App registration' @($app.owners) $key 'Certificate' }
        }

        # 2. Enterprise apps. These credentials are not shown under App registrations
        Write-Progress -Activity 'Reading app credentials' -Status 'Enterprise apps'
        $uri = 'https://graph.microsoft.com/v1.0/servicePrincipals?$top=100&$filter=servicePrincipalType eq ''Application''&$select=id,appId,displayName,appOwnerOrganizationId,passwordCredentials,keyCredentials'
        foreach ($sp in Get-GraphPage $uri) {
            if ($sp.displayName -notlike $DisplayName -or $sp.appOwnerOrganizationId -eq $microsoftTenantId) { continue }
            # A SAML signing certificate is stored as two keys (Sign and Verify) plus a password with the same key ID
            $signKeys = @($sp.keyCredentials | Where-Object usage -eq 'Sign')
            foreach ($secret in $sp.passwordCredentials) {
                if ($secret.keyId -in $signKeys.keyId) { continue }
                New-CredentialRow $sp 'Enterprise app' $null $secret 'Client secret'
            }
            foreach ($key in $sp.keyCredentials) {
                if ($key.usage -eq 'Sign') { New-CredentialRow $sp 'Enterprise app' $null $key 'SAML signing certificate' }
                elseif (-not $key.customKeyIdentifier -or $key.customKeyIdentifier -notin $signKeys.customKeyIdentifier) {
                    New-CredentialRow $sp 'Enterprise app' $null $key 'Certificate'
                }
            }
        }
        Write-Progress -Activity 'Reading app credentials' -Completed
    }
}
