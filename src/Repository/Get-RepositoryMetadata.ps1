function Get-RepositoryMetadata {
    param([Parameter(Mandatory)][string]$Path)
    $packages = @(Get-ChildItem -LiteralPath $Path -Filter package.json -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '[\\/]node_modules[\\/]' })
    $locks = @(Get-ChildItem -LiteralPath $Path -Filter pnpm-lock.yaml -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '[\\/]node_modules[\\/]' })
    $nextConfigs = @(Get-ChildItem -LiteralPath $Path -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^next\.config\.(js|mjs|cjs|ts)$' -and $_.FullName -notmatch '[\\/]node_modules[\\/]' })
    [pscustomobject]@{ PackageFiles=$packages; PnpmLockfiles=$locks; NextConfigs=$nextConfigs }
}
