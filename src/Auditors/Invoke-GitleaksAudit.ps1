function Invoke-GitleaksAuditModule {
    param([string]$Repository,[string]$Organization,[string]$RepoPath,[string]$ReportDir,[string]$ConfigPath)
    $rawPath = Join-Path $ReportDir 'raw-gitleaks.json'
    $args = @('git',$RepoPath,'--report-format','json','--report-path',$rawPath,'--no-banner')
    if (Test-Path $ConfigPath) { $args += @('--config',$ConfigPath) }
    & gitleaks @args 2>&1 | Out-Null; $exit=$LASTEXITCODE
    $raw=@(); if (Test-Path $rawPath) { try { $raw=@(Get-Content -LiteralPath $rawPath -Raw | ConvertFrom-Json -ErrorAction Stop) } catch { $raw=@() } }
    $findings = @($raw | ForEach-Object { [pscustomobject]@{ repository=$Repository; module='gitleaks'; rule_id=$_.RuleID; description=$_.Description; file=$_.File; commit=$_.Commit; start_line=$_.StartLine; end_line=$_.EndLine; author=$_.Author; date=$_.Date; fingerprint=$_.Fingerprint; redacted=$true; severity='review_required'; secret='[REDACTED]'; match='[REDACTED]' } })
    return [pscustomobject]@{ organization=$Organization; repository=$Repository; module='gitleaks'; status=if($exit -le 1){'completed'}else{'failed'}; generated_at=(Get-Date).ToUniversalTime().ToString('o'); finding_count=$findings.Count; raw_file=$rawPath; findings=$findings; message=if($exit -eq 1){'Gitleaks reported findings; inspect restricted raw report.'}elseif($exit -gt 1){'Gitleaks execution error; inspect logs.'}else{'No findings reported.'} }
}
