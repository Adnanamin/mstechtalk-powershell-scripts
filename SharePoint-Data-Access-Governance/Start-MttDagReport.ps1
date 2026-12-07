#Requires -Version 5.1

function Start-MttDagReport {
    <#
    .SYNOPSIS
        Starts a SharePoint data access governance report, waits for it and returns its rows.
    .DESCRIPTION
        Wraps Start-, Get- and Export-SPODataAccessGovernanceInsight. It queues the report you name, checks
        it until it is finished, downloads the CSV and returns each row as an object.

        PermissionedUsers is a snapshot of every site with the number of users who can reach it. The first
        run takes up to five days whatever the tenant size, and it can be run again only every 30 days. The
        other reports cover activity in the last 28 days and usually finish within a day.

        The activity reports need audit data collection to be running. It pauses when no report has been
        generated for three months, even on a tenant with SharePoint Advanced Management. If it isn't running,
        the function stops with the command to start it (Start-SPOAuditDataCollectionForActivityInsights).
        Reports can be generated about 24 hours after collection starts.

        If the report isn't finished within -TimeoutMinutes, the function warns with the report ID and returns
        nothing. Run it again later with -UseExisting to download the finished report without starting a new one.

        The function only produces a report and changes nothing on your sites. It doesn't connect: sign in
        with Connect-SPOService first. It needs SharePoint Advanced Management (included when at least one user
        has a Microsoft Copilot licence).
    .PARAMETER ReportEntity
        Report to run: PermissionedUsers, EveryoneExceptExternalUsersAtSite,
        EveryoneExceptExternalUsersForItems, SharingLinks_Anyone, SharingLinks_PeopleInYourOrg or
        SharingLinks_Guests.
    .PARAMETER Workload
        SharePoint (default) or OneDriveForBusiness.
    .PARAMETER UseExisting
        Don't start a new report. Download the latest finished report of this type.
    .PARAMETER DownloadPath
        Folder for the downloaded CSV. Defaults to a new folder under the temp folder.
    .PARAMETER TimeoutMinutes
        How long to wait for the report. Defaults to 30.
    .PARAMETER PollSeconds
        Seconds between status checks. Defaults to 60.
    .EXAMPLE
        Start-MttDagReport -ReportEntity SharingLinks_Anyone

        Sites where Anyone links were created in the last 28 days.
    .EXAMPLE
        Start-MttDagReport -ReportEntity PermissionedUsers -TimeoutMinutes 1

        Queues the tenant-wide permission snapshot and returns straight away. Download it a few days later with -UseExisting.
    .EXAMPLE
        Start-MttDagReport -ReportEntity PermissionedUsers -UseExisting | Export-Csv .\SitePermissionSnapshot.csv -NoTypeInformation -Encoding UTF8

        Saves the latest finished permission snapshot as a CSV file.
    .OUTPUTS
        MSTechTalk.DagReportRow

        The columns Microsoft's report has for that report type, plus:
        ReportEntity  Report the row comes from
        ReportId      ID of the report
    .NOTES
        Author:      Adnan Amin (MSTechTalk.com)
        Module:      Microsoft.Online.SharePoint.PowerShell 16.0.25409 or later
        Requires:    SPO (the data access governance cmdlets are only in this module)
        Permissions: SharePoint Administrator
        Level:       Tenant
        Tested:      7-8 December 2026 on the author's demo tenant (PowerShell 7.6, SharePoint Online Management Shell 16.0.27814.12015): SharingLinks_Anyone, EveryoneExceptExternalUsersAtSite and PermissionedUsers, including -UseExisting
        No #Requires -Modules line: in PowerShell 7 that line would load the module without
        -UseWindowsPowerShell, so the function checks for it in begin instead.
    .LINK
        https://mstechtalk.com/sharepoint-oversharing-copilot-data-access-governance/
    #>
    [CmdletBinding()]
    [OutputType('MSTechTalk.DagReportRow')]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('PermissionedUsers', 'EveryoneExceptExternalUsersAtSite', 'EveryoneExceptExternalUsersForItems',
            'SharingLinks_Anyone', 'SharingLinks_PeopleInYourOrg', 'SharingLinks_Guests')]
        [string]$ReportEntity,

        [ValidateSet('SharePoint', 'OneDriveForBusiness')]
        [string]$Workload = 'SharePoint',

        [switch]$UseExisting,

        [string]$DownloadPath,

        [ValidateRange(1, 1440)]
        [int]$TimeoutMinutes = 30,

        [ValidateRange(10, 600)]
        [int]$PollSeconds = 60
    )

    begin {
        $connectHint = 'Connect-SPOService -Url https://<tenant>-admin.sharepoint.com'
        if (-not (Get-Command Start-SPODataAccessGovernanceInsight -ErrorAction SilentlyContinue)) {
            throw "Start-MttDagReport needs the SharePoint Online Management Shell 16.0.25409 or later. In PowerShell 7 run: Import-Module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell, then $connectHint"
        }
    }

    process {
        $reportId = $null

        if ($UseExisting) {
            try {
                $all = @(Get-SPODataAccessGovernanceInsight -ReportEntity $ReportEntity -ErrorAction Stop -Verbose:$false |
                    Where-Object { "$($_.Workload)" -eq $Workload } |
                    Sort-Object CreatedDateTime -Descending)
                $existing = @($all | Where-Object { "$($_.Status)" -eq 'Completed' })
            }
            catch {
                throw "Start-MttDagReport could not list the reports. Check the connection ($connectHint). $($_.Exception.Message)"
            }
            if (-not $existing) {
                Write-Warning "No finished $ReportEntity report for $Workload. Run the function without -UseExisting to start one."
                return
            }
            $reportId = "$($existing[0].ReportId)"
            # A newer report may still be running: say so, because the finished one can be weeks old
            if ($all[0].ReportId -ne $existing[0].ReportId) {
                Write-Warning "The newest $ReportEntity report ($($all[0].ReportId)) is still '$($all[0].Status)'. Returning the last finished report, created $($existing[0].CreatedDateTime)."
            }
        }
        else {
            $startParams = @{ ReportEntity = $ReportEntity; Workload = $Workload; ErrorAction = 'Stop' }
            if ($ReportEntity -eq 'PermissionedUsers') {
                $startParams.ReportType = 'Snapshot'
                $startParams.CountOfUsersMoreThan = 0
                $startParams.Name = "MttPermissionedUsers$Workload"
            }
            else {
                $startParams.ReportType = 'RecentActivity'
                # The Everyone except external users reports use their own parameter set, where -Name is mandatory
                if ($ReportEntity -like 'EveryoneExceptExternalUsers*') {
                    $startParams.Name = "Mtt$ReportEntity$Workload"
                }
            }

            try {
                $started = Start-SPODataAccessGovernanceInsight @startParams
                $reportId = "$($started.ReportId)"
            }
            catch {
                if ($_.Exception.Message -match 'audit data collection has not started') {
                    throw "Start-MttDagReport: audit data collection for $ReportEntity is not running (it pauses after three months without a report). Start it with Start-SPOAuditDataCollectionForActivityInsights -ReportEntity $($ReportEntity -replace '_', ''), check it with Get-SPOAuditDataCollectionStatusForActivityInsights, and run this report again after about 24 hours."
                }
                throw "Start-MttDagReport could not start the $ReportEntity report: $($_.Exception.Message)"
            }

            $deadline = (Get-Date).AddMinutes($TimeoutMinutes)
            $status = "$($started.Status)"
            while ($status -ne 'Completed' -and (Get-Date) -lt $deadline) {
                Write-Progress -Activity "Data access governance report: $ReportEntity" -Status "Status: $status. Report ID $reportId"
                Start-Sleep -Seconds $PollSeconds
                try {
                    $status = "$((Get-SPODataAccessGovernanceInsight -ReportID $reportId -ErrorAction Stop -Verbose:$false).Status)"
                }
                catch {
                    Write-Warning "Status check failed, trying again: $($_.Exception.Message)"
                }
            }
            Write-Progress -Activity "Data access governance report: $ReportEntity" -Completed

            if ($status -ne 'Completed') {
                Write-Warning "Report $reportId is still '$status' after $TimeoutMinutes minutes. Run later: Start-MttDagReport -ReportEntity $ReportEntity -Workload $Workload -UseExisting"
                return
            }
        }

        if (-not $DownloadPath) {
            $DownloadPath = Join-Path ([System.IO.Path]::GetTempPath()) "MttDagReport-$reportId"
        }
        if (-not (Test-Path -LiteralPath $DownloadPath)) {
            $null = New-Item -ItemType Directory -Path $DownloadPath -Force
        }

        try {
            $before = @(Get-ChildItem -LiteralPath $DownloadPath -Filter '*.csv' | ForEach-Object FullName)
            $null = Export-SPODataAccessGovernanceInsight -ReportID $reportId -DownloadPath $DownloadPath -ErrorAction Stop
            $csv = Get-ChildItem -LiteralPath $DownloadPath -Filter '*.csv' |
                Where-Object { $before -notcontains $_.FullName } |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if (-not $csv) {
                $csv = Get-ChildItem -LiteralPath $DownloadPath -Filter '*.csv' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            }
            if (-not $csv) {
                Write-Warning "Report $reportId was downloaded but no CSV file was found in $DownloadPath."
                return
            }
            Write-Verbose "Report file: $($csv.FullName)"

            foreach ($row in Import-Csv -LiteralPath $csv.FullName) {
                $row.PSObject.TypeNames.Insert(0, 'MSTechTalk.DagReportRow')
                $row | Add-Member -NotePropertyName ReportEntity -NotePropertyValue $ReportEntity -Force
                $row | Add-Member -NotePropertyName ReportId -NotePropertyValue $reportId -Force
                $row
            }
        }
        catch {
            Write-Warning "Could not download report ${reportId}: $($_.Exception.Message)"
        }
    }
}
