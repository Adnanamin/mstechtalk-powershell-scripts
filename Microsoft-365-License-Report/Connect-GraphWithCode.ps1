<#
.SYNOPSIS
    Signs in to Microsoft Graph PowerShell with a browser code, without the Windows account window.
.DESCRIPTION
    Use it when Connect-MgGraph stops with "User canceled authentication", or when -UseDeviceCode signs in
    but the next command fails with "Object reference not set to an instance of an object".
    The token stays in memory and works for about one hour.
.PARAMETER Tenant
    Tenant to sign in to, for example contoso.onmicrosoft.com.
.PARAMETER Scope
    Delegated Microsoft Graph permissions to ask for, for example User.Read.All.
.EXAMPLE
    ./Connect-GraphWithCode.ps1 -Tenant 'contoso.onmicrosoft.com' -Scope 'User.Read.All', 'Organization.Read.All', 'AuditLog.Read.All'
.NOTES
    Author:      Adnan Amin (MSTechTalk.com)
    Module:      Microsoft.Graph.Authentication 2.x, PowerShell 7
    Permissions: The scopes you pass (delegated)
    Tested:      30 December 2026
.LINK
    https://mstechtalk.com/microsoft-365-license-report-powershell/
#>
#Requires -Version 7.4
#Requires -Modules Microsoft.Graph.Authentication

[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Tenant,
    [Parameter(Mandatory)][string[]]$Scope
)
$ErrorActionPreference = 'Stop'

$client = '14d82eec-204b-4c2f-b7e8-296a70dab67e'   # Microsoft Graph Command Line Tools (Microsoft's own app)
$base   = "https://login.microsoftonline.com/$Tenant/oauth2/v2.0"
$full   = ($Scope | ForEach-Object { "https://graph.microsoft.com/$_" }) -join ' '
$code   = Invoke-RestMethod -Method Post -Uri "$base/devicecode" -Body @{ client_id = $client; scope = $full }
Write-Host 'Open this link in a browser and sign in with your admin account:' -ForegroundColor Yellow
Write-Host "  $($code.verification_uri)" -ForegroundColor Cyan
Write-Host "Enter this code: $($code.user_code)" -ForegroundColor Cyan
Write-Host "Waiting for the sign-in, up to $([math]::Floor($code.expires_in / 60)) minutes..."
$wait = [int]$code.interval
$end  = (Get-Date).AddSeconds($code.expires_in)
while ((Get-Date) -lt $end) {
    Start-Sleep -Seconds $wait
    $answer = Invoke-RestMethod -Method Post -Uri "$base/token" -SkipHttpErrorCheck -Body @{
        grant_type = 'urn:ietf:params:oauth:grant-type:device_code'; client_id = $client; device_code = $code.device_code }
    if ($answer.access_token) {
        Connect-MgGraph -AccessToken (ConvertTo-SecureString $answer.access_token -AsPlainText -Force) -NoWelcome
        return
    }
    if ($answer.error -eq 'slow_down') { $wait += 5; continue }
    if ($answer.error -ne 'authorization_pending') { throw "Sign-in failed: $($answer.error). $(($answer.error_description -split "`r?`n")[0])" }
}
throw 'The code ran out before the sign-in was finished. Run the script again.'
