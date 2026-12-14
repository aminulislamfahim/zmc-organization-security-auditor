function Invoke-PnpmAuditModule {
    param([string]$Repository,[string]$Organization,[string]$RepoPath,[string]$ReportDir,[switch]$ProductionOnly)
    $meta = Get-RepositoryMetadata -Path $RepoPath
    if (-not $meta.PnpmLockfiles.Count) { return [pscustomobject]@{ organization=$Organization; repository=$Repository; module='pnpm'; status='not_applicable'; generated_at=(Get-Date).ToUniversalTime().ToString('o'); findings=@(); message='No pnpm-lock.yaml found. No synthetic lockfile was generated.' } }
    $findings = [System.Collections.Generic.List[object]]::new(); $rawFiles = @(); $index=0; $failed=$false
    foreach ($lock in $meta.PnpmLockfiles) {
        $index++; $pnpmArgs = @('audit','--json'); if ($ProductionOnly) { $pnpmArgs += '--prod' }
        Push-Location $lock.DirectoryName
        try { $output = & pnpm @pnpmArgs 2>&1; $exit = $LASTEXITCODE }
        catch { $output = @($_.Exception.Message); $exit = 1 }
        finally { Pop-Location }
        $rawPath = Join-Path $ReportDir ("pnpm-audit-{0}.raw.json" -f $index)
        ($output | Out-String) | Set-Content -LiteralPath $rawPath -Encoding utf8
        $rawFiles += $rawPath
        $joined = ($output | Out-String).Trim()
        try { $obj = $joined | ConvertFrom-Json -ErrorAction Stop }
        catch { $failed=$true; continue }
        $advisories = @()
        if ($obj.advisories) { $advisories = @($obj.advisories.PSObject.Properties | ForEach-Object { $_.Value }) }
        elseif ($obj.vulnerabilities) { $advisories = @($obj.vulnerabilities.PSObject.Properties | ForEach-Object { $_.Value }) }
        foreach ($adv in $advisories) {
            $findings.Add([pscustomobject]@{ severity=$adv.severity; package=if($adv.module_name){$adv.module_name}else{$adv.name}; title=$adv.title; cves=@($adv.cves); ghsa=$adv.github_advisory_id; url=$adv.url; vulnerable_versions=$adv.vulnerable_versions; patched_versions=$adv.patched_versions; cvss=$adv.cvss; dependency_paths=@($adv.findings | ForEach-Object { $_.paths }); lockfile=$lock.FullName.Substring($RepoPath.Length).TrimStart('\','/') })
        }
        if ($exit -ne 0 -and $advisories.Count -eq 0 -and -not $obj.metadata) { $failed=$true }
    }
    return [pscustomobject]@{ organization=$Organization; repository=$Repository; module='pnpm'; status=if($failed){'failed'}else{'completed'}; generated_at=(Get-Date).ToUniversalTime().ToString('o'); lockfiles=@($meta.PnpmLockfiles | ForEach-Object { $_.FullName.Substring($RepoPath.Length).TrimStart('\','/') }); raw_files=$rawFiles; findings=@($findings) }
}
