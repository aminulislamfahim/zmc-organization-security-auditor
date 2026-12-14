function Get-OrganizationRepositories {
    param([Parameter(Mandatory)][string]$Organization)
    $raw = & gh repo list $Organization --limit 1000 --json name,nameWithOwner,url,isArchived,isPrivate,isFork,primaryLanguage,defaultBranchRef,updatedAt 2>&1
    if ($LASTEXITCODE -ne 0) { throw "GitHub repository inventory failed: $raw" }
    $items = @($raw | ConvertFrom-Json)
    return $items | ForEach-Object {
        [pscustomobject]@{
            name = $_.name; nameWithOwner = $_.nameWithOwner; url = $_.url
            isArchived = [bool]$_.isArchived; isPrivate = [bool]$_.isPrivate; isFork = [bool]$_.isFork
            visibility = if ($_.isPrivate) { 'private' } else { 'public' }
            language = if ($_.primaryLanguage.name) { $_.primaryLanguage.name } else { 'Unknown' }
            defaultBranch = if ($_.defaultBranchRef.name) { $_.defaultBranchRef.name } else { 'unknown' }
            updatedAt = $_.updatedAt
        }
    }
}
