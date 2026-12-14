function Select-OrganizationRepositories {
    param([Parameter(Mandatory)][object[]]$Repositories)
    if (-not $Repositories -or $Repositories.Count -eq 0) { throw 'No repositories were returned for this organization.' }
    Write-Host "`nRepository inventory: $($Repositories.Count) repositories" -ForegroundColor Cyan
    $archiveChoice = Read-Host 'Archive scope: [A]ctive only, ar[C]hived only, [B]oth (default B)'
    switch ($archiveChoice.ToLowerInvariant()) {
        'a' { $scope = @($Repositories | Where-Object { -not $_.isArchived }) }
        'c' { $scope = @($Repositories | Where-Object { $_.isArchived }) }
        default { $scope = @($Repositories) }
    }
    Write-Host 'Selection: [1] all in scope  [2] filter  [3] hand-pick'
    $mode = Read-Host 'Choose 1, 2 or 3 (default 1)'
    if ($mode -eq '2') {
        $term = Read-Host 'Filter by name, language, visibility or archive status (text)'
        $scope = @($scope | Where-Object { ($_.nameWithOwner,$_.language,$_.visibility,([string]$_.isArchived)) -join ' ' -match [regex]::Escape($term) })
    } elseif ($mode -eq '3') {
        for ($i=0; $i -lt $scope.Count; $i++) { '{0,3}. {1} | {2} | {3} | archived={4}' -f ($i+1),$scope[$i].nameWithOwner,$scope[$i].language,$scope[$i].visibility,$scope[$i].isArchived | Write-Host }
        $raw = Read-Host 'Enter repository numbers separated by commas'
        $indices = @($raw -split ',' | ForEach-Object { if ($_ -match '^\s*\d+\s*$') { [int]$_.Trim()-1 } })
        $scope = @($indices | Where-Object { $_ -ge 0 -and $_ -lt $scope.Count } | Select-Object -Unique | ForEach-Object { $scope[$_] })
    }
    if (-not $scope -or $scope.Count -eq 0) { throw 'Repository selection is empty.' }
    return $scope
}
