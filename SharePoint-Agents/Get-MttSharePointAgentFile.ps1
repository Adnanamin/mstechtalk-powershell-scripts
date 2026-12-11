#Requires -Version 7.4
#Requires -Modules PnP.PowerShell

function Get-MttSharePointAgentFile {
    <#
    .SYNOPSIS
        Lists SharePoint and OneDrive agent files (.agent) found by search.
    .DESCRIPTION
        Runs a SharePoint search for FileType:agent across the tenant, or inside one
        site, and returns one object per agent file. Use it to build an inventory
        before .agent files stop working after March 2027.
        FileExtension returns "aspx" for .agent files, so the search uses FileType.
        Search is security trimmed: only files the signed-in account can open are returned.
    .PARAMETER SiteUrl
        Optional. Limits the search to one site. Accepts pipeline input.
    .EXAMPLE
        Get-MttSharePointAgentFile -SiteUrl https://contoso.sharepoint.com/sites/Projects
    .EXAMPLE
        Get-MttSharePointAgentFile | Export-Csv .\AgentFiles.csv -NoTypeInformation -Encoding UTF8
    .OUTPUTS
        MSTechTalk.SharePointAgentFile
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      PnP.PowerShell 3.x
        Requires:    PnP
        Permissions: Read access to the sites searched; your own Entra app registration for Connect-PnPOnline
        Level:       Tenant, Site
        Tested:      11 December 2026 on the MST demo tenant (PnP.PowerShell 3.5.0, PowerShell 7.6)
    .LINK
        https://mstechtalk.com/find-sharepoint-agent-files/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.SharePointAgentFile')]
    param(
        [Parameter(ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Url')]
        [string]$SiteUrl
    )

    begin {
        try { $null = Get-PnPConnection -ErrorAction Stop }
        catch {
            throw 'Get-MttSharePointAgentFile needs a PnP PowerShell connection. Run: Connect-PnPOnline -Url https://contoso.sharepoint.com -Interactive -ClientId <your app id>'
        }
    }
    process {
        $query = 'FileType:agent'
        if ($SiteUrl) { $query += " Path:`"$($SiteUrl.TrimEnd('/'))`"" }

        try {
            $rows = Submit-PnPSearchQuery -Query $query -All -TrimDuplicates:$false `
                -SelectProperties 'Title', 'Path', 'SiteTitle', 'SPSiteURL', 'Author', 'Created', 'LastModifiedTime' `
                -RelevantResults -ErrorAction Stop
        }
        catch {
            Write-Warning "Search failed for '$query': $($_.Exception.Message)"
            return
        }

        foreach ($row in $rows) {
            $modified = [datetime]$row.LastModifiedTime
            [PSCustomObject]@{
                PSTypeName        = 'MSTechTalk.SharePointAgentFile'
                SiteTitle         = $row.SiteTitle
                SiteUrl           = $row.SPSiteURL
                AgentName         = $row.Title
                ItemUrl           = $row.Path
                CreatedBy         = $row.Author
                Created           = [datetime]$row.Created
                Modified          = $modified
                DaysSinceModified = [int]((Get-Date) - $modified).TotalDays
            }
        }
    }
}
