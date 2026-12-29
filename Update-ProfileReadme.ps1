param (
    [switch]$ForcePush
)

$RepoPath = "C:\Users\navee\Desktop\github"
Set-Location -Path $RepoPath

# 1. Sync with remote
git pull --rebase --autostash origin main
if ($LASTEXITCODE -ne 0) {
    Write-Error "Git pull failed. Resolve conflicts manually."
    exit 1
}

# 2. Fetch your 5 most recently updated public repos from GitHub API
$UriBuilder = [System.UriBuilder]::new()
$UriBuilder.Scheme = "https"
$UriBuilder.Host = "api." + "github" + ".com"
$UriBuilder.Path = "users/NaveenKumarReddy21/repos"
$UriBuilder.Query = "sort=updated&per_page=5"
$ReposUri = $UriBuilder.Uri.AbsoluteUri
$Repos = try {
    Invoke-RestMethod -Uri $ReposUri -Headers @{ "User-Agent" = "PowerShell" } -TimeoutSec 10
} catch { @() }

$RepoListMarkdown = if ($Repos.Count -gt 0) {
    ($Repos | Where-Object { $_.name -ne "NaveenKumarReddy21" } | Select-Object -First 4 | ForEach-Object {
        $Desc = if ($_.description) { $_.description } else { "Active repository" }
        "- **[$($_.name)]($($_.html_url))** - $Desc"
    }) -join "`n"
} else {
    "- *Unable to fetch recent repositories right now.*"
}

$CurrentDate = (Get-Date).ToString("dd MMM yyyy, hh:mm tt 'IST'")

# 3. Read template as UTF-8 and write README.md as UTF-8 (no BOM)
$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$Content = [System.IO.File]::ReadAllText("$RepoPath\README.template.md", $Utf8NoBom)
$Content = $Content -replace "{{RECENT_REPOS}}", $RepoListMarkdown
$Content = $Content -replace "{{LAST_UPDATED}}", $CurrentDate

[System.IO.File]::WriteAllText("$RepoPath\README.md", $Content, $Utf8NoBom)

# 4. Commit and push only if README.md actually changed
$GitStatus = git status --porcelain README.md
if ([string]::IsNullOrWhiteSpace($GitStatus) -and -not $ForcePush) {
    Write-Host "No changes detected in README.md. Skipping commit." -ForegroundColor Yellow
    exit 0
}

git add README.md README.template.md Update-ProfileReadme.ps1
git commit -m "chore: update profile README ($((Get-Date).ToString('yyyy-MM-dd')))"
git push origin main
Write-Host "Profile README updated successfully!" -ForegroundColor Green