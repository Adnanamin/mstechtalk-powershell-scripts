# SharePoint library size

`Get-MttLibrarySize` shows the size of every document library on a SharePoint Online site: total size (current files plus version history), file count and last modified date. These are the same numbers as the Storage Metrics page. Read-only.

```powershell
Connect-PnPOnline -Url https://contoso.sharepoint.com/sites/Projects -Interactive -ClientId <your app id>
. .\Get-MttLibrarySize.ps1
Get-MttLibrarySize -SiteUrl https://contoso.sharepoint.com/sites/Projects | Sort-Object TotalSizeMB -Descending
```

Blog post: [Check the size of a SharePoint document library](https://mstechtalk.com/sharepoint-storage-matrics-check-size-document-library/)
