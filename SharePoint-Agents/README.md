# SharePoint agents (.agent files)

Function for the MSTechTalk post [Find SharePoint .agent files before they stop working in March 2027](https://mstechtalk.com/find-sharepoint-agent-files/) by Adnan Amin.

Agents saved as .agent files in SharePoint and OneDrive stop responding after March 2027 ([MC1511052](https://mc.merill.net/message/MC1511052)), and Microsoft doesn't upgrade them automatically. `Get-MttSharePointAgentFile` lists every .agent file that search can find, so each one can get an owner and an upgrade path. It is a read-only report function for the planned **MSTechTalk.M365** module (see [CONVENTIONS.md](../CONVENTIONS.md)).

| Script | What it does | Changes anything? |
|---|---|---|
| `Get-MttSharePointAgentFile.ps1` | Report function: every .agent file found by a `FileType:agent` search, tenant-wide or in one site | No |

## Why FileType and not FileExtension

For a .agent file, search stores the Path as the list item's display form (`.../SiteAssets/Forms/DispForm.aspx?ID=28`), so `FileExtension` comes back as `aspx` and `FileExtension:agent` returns nothing. `FileType:agent` and `filename:*.agent` both find the files. The Agent Insights report in the SharePoint admin center only covers agents created in the last 1, 7, 14 or 28 days, so it can't replace an inventory.

## Requirements

| | |
|---|---|
| **Requires** | PnP |
| **Level** | Tenant, Site |
| **PowerShell** | 7.4 or later |
| **Module** | PnP.PowerShell 3.x |
| **Sign-in** | `Connect-PnPOnline` with your own Entra app registration |
| **Permissions** | Read access to the sites you want covered. Search is security trimmed, so files on sites the account can't open are not returned |

## How to run it

```powershell
Connect-PnPOnline -Url https://contoso.sharepoint.com -Interactive -ClientId $ClientId
. .\Get-MttSharePointAgentFile.ps1
Get-MttSharePointAgentFile | Export-Csv .\AgentFiles.csv -NoTypeInformation -Encoding UTF8
```

One site:

```powershell
Get-MttSharePointAgentFile -SiteUrl https://contoso.sharepoint.com/sites/Projects
```

## Parameters

| Parameter | Description |
|---|---|
| `-SiteUrl` (alias `Url`) | Optional. Limits the search to one site. Accepts pipeline input |

## Output columns

| Column | Description |
|---|---|
| `SiteTitle` | Title of the site that holds the agent |
| `SiteUrl` | Site URL |
| `AgentName` | Agent name (the file title) |
| `ItemUrl` | Properties page of the .agent file, where you find the owner and the sharing |
| `CreatedBy` | Author from search |
| `Created` | Created date |
| `Modified` | Last modified date |
| `DaysSinceModified` | Days since the last change. Old agents are candidates for deletion rather than upgrade |

## Notes

- Read-only. One search query per call (or per site when piped), paged with `-All`.
- Tested on 11 December 2026 on the MST demo tenant with PnP.PowerShell 3.5.0 on PowerShell 7.6: `FileExtension:agent` returned 0, `FileType:agent` returned 2, and the function returned both agents in about two seconds.
