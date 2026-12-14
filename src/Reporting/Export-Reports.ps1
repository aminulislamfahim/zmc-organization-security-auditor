function Export-ZmcReports {
    param([string]$Organization,[object[]]$RepositoryResults,[string]$OutputRoot)
    $consolidated=Join-Path $OutputRoot 'consolidated';New-Item -ItemType Directory -Force -Path $consolidated|Out-Null
    $all=@();foreach($r in $RepositoryResults){foreach($m in $r.modules){foreach($f in @($m.findings)){if($null -ne $f){$all += [pscustomobject]@{organization=$Organization;repository=$r.repository;module=$m.module;status=$m.status;severity=$f.severity;title=$f.title;package=$f.package;file=$f.file;rule_id=$f.rule_id;commit=$f.commit;evidence=$f.evidence;recommendation=$f.recommendation;advisory_url=$f.url}}}}}
    $all | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $consolidated 'all-findings.json') -Encoding utf8
    $all | Export-Csv (Join-Path $consolidated 'all-findings.csv') -NoTypeInformation -Encoding utf8
    foreach($module in @('pnpm','gitleaks','nodejs','nextjs')){
        $subset=@($all|Where-Object{$_.module -eq $module});$subset|ConvertTo-Json -Depth 12|Set-Content (Join-Path $consolidated "combined-$module-audit.json") -Encoding utf8
        if($module -eq 'gitleaks' -or $module -eq 'pnpm' -or $module -eq 'nodejs' -or $module -eq 'nextjs'){$subset|Export-Csv (Join-Path $consolidated "combined-$module-audit.csv") -NoTypeInformation -Encoding utf8}
    }
    $summary=[pscustomobject]@{organization=$Organization;generated_at=(Get-Date).ToUniversalTime().ToString('o');repositories_scanned=$RepositoryResults.Count;module_results=@($RepositoryResults|ForEach-Object{$_.modules}|ForEach-Object{[pscustomobject]@{repository=$_.repository;module=$_.module;status=$_.status;finding_count=@($_.findings).Count}});total_findings=$all.Count;findings_by_module=@($all|Group-Object module|ForEach-Object{[pscustomobject]@{module=$_.Name;count=$_.Count}})}
    $summary|ConvertTo-Json -Depth 12|Set-Content (Join-Path $consolidated 'organization-summary.json') -Encoding utf8
    $rows=foreach($r in $RepositoryResults){foreach($m in $r.modules){[pscustomobject]@{Repository=$r.repository;Module=$m.module;Status=$m.status;Findings=@($m.findings).Count;GeneratedAt=$m.generated_at}}};$rows|Export-Csv (Join-Path $consolidated 'module-status.csv') -NoTypeInformation -Encoding utf8
    $htmlRows=($rows|ForEach-Object{"<tr><td>$([System.Net.WebUtility]::HtmlEncode($_.Repository))</td><td>$($_.Module)</td><td>$($_.Status)</td><td>$($_.Findings)</td></tr>"}) -join "`n"
    $html="<!doctype html><html><head><meta charset='utf-8'><title>ZMC Security Audit</title><style>body{font-family:Arial,sans-serif;margin:32px;color:#222}table{border-collapse:collapse;width:100%}th,td{border:1px solid #bbb;padding:8px;text-align:left}th{background:#eee}</style></head><body><h1>Organization Security Audit</h1><p>Organization: $([System.Net.WebUtility]::HtmlEncode($Organization))</p><p>Generated: $($summary.generated_at)</p><h2>Module execution status</h2><table><tr><th>Repository</th><th>Module</th><th>Status</th><th>Findings</th></tr>$htmlRows</table><p>Total normalized findings: $($all.Count)</p></body></html>"
    Set-Content (Join-Path $consolidated 'security-audit-report.html') $html -Encoding utf8
}
