[CmdletBinding()]
param(
    [string]$Organization,
    [string]$OutputDirectory = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'zmc-full-audit'),
    [switch]$CheckOnly,
    [switch]$PnpmProductionOnly
)
$ErrorActionPreference='Stop'
function Export-ZmcModuleCsv {
    param([object]$Report,[string]$Path)
    $base = [ordered]@{
        organization = $Report.organization
        repository = $Report.repository
        module = $Report.module
        status = $Report.status
        generated_at = $Report.generated_at
        finding_count = @($Report.findings).Count
        severity = ''
        title = ''
        package = ''
        file = ''
        rule_id = ''
        commit = ''
        evidence = ''
        recommendation = ''
        advisory_url = ''
        additional_details = ''
        message = $Report.message
    }
    $rows = @()
    $findings = @($Report.findings)
    if ($findings.Count -eq 0) {
        $row = [ordered]@{}; foreach($key in $base.Keys){$row[$key]=$base[$key]}
        $metadata = [ordered]@{}
        foreach($prop in $Report.PSObject.Properties){if($prop.Name -notin @('organization','repository','module','status','generated_at','findings','finding_count','message','raw_file','raw_files')){$metadata[$prop.Name]=$prop.Value}}
        if($metadata.Count){$row.additional_details=($metadata|ConvertTo-Json -Depth 12 -Compress)}
        $rows += [pscustomobject]$row
    } else {
        foreach($finding in $findings){
            $row = [ordered]@{}; foreach($key in $base.Keys){$row[$key]=$base[$key]}
            $extra = [ordered]@{}
            foreach($prop in $finding.PSObject.Properties){
                if($row.Contains($prop.Name)){$row[$prop.Name]=if($null -eq $prop.Value){''}elseif($prop.Value -is [string] -or $prop.Value -is [ValueType]){$prop.Value}else{$prop.Value|ConvertTo-Json -Depth 10 -Compress}}
                else{$extra[$prop.Name]=$prop.Value}
            }
            if($extra.Count){$row.additional_details=($extra|ConvertTo-Json -Depth 10 -Compress)}
            $rows += [pscustomobject]$row
        }
    }
    $rows | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding utf8
}
$ProjectRoot=Split-Path -Parent $PSScriptRoot
$moduleFiles=@(
 'src/Organization/Get-OrganizationRepos.ps1',
 'src/Repository/Select-Repositories.ps1','src/Repository/Get-RepositoryMetadata.ps1',
 'src/Auditors/Invoke-PnpmAudit.ps1','src/Auditors/Invoke-GitleaksAudit.ps1','src/Auditors/Invoke-NodeAudit.ps1','src/Auditors/Invoke-NextJsAudit.ps1',
 'src/Reporting/Export-Reports.ps1'
)
foreach($file in $moduleFiles){. (Join-Path $ProjectRoot $file)}
function Test-CommandAvailable([string]$Name){return [bool](Get-Command $Name -ErrorAction SilentlyContinue)}
$required=@('gh','git');$optional=@('pnpm','gitleaks','node')
Write-Host 'ZMC Organization Security Auditor - preflight' -ForegroundColor Cyan
$missing=@($required|Where-Object{-not(Test-CommandAvailable $_)})
foreach($tool in $required+$optional){$state=if(Test-CommandAvailable $tool){'available'}else{'missing'};Write-Host ("{0,-12} {1}" -f $tool,$state)}
if($missing.Count){throw "Required tools missing: $($missing -join ', '). Install them and rerun."}
if($CheckOnly){Write-Host 'Preflight complete.' -ForegroundColor Green;return}
if(-not(Test-CommandAvailable 'gitleaks')){Write-Warning 'Gitleaks is not installed; repositories selecting that module will be marked failed.'}
if(-not(Test-CommandAvailable 'pnpm')){Write-Warning 'pnpm is not installed; repositories selecting that module will be marked failed.'}
if(-not $Organization){$Organization=Read-Host 'GitHub organization name'}
if([string]::IsNullOrWhiteSpace($Organization)){throw 'Organization is required.'}
$auth=& gh auth status 2>&1;if($LASTEXITCODE -ne 0){throw 'GitHub CLI is not authenticated. Run gh auth login.'}
New-Item -ItemType Directory -Force -Path $OutputDirectory|Out-Null
$inventory=Get-OrganizationRepositories -Organization $Organization
$inventory|ConvertTo-Json -Depth 8|Set-Content (Join-Path $OutputDirectory 'organization-inventory.json') -Encoding utf8
$selected=Select-OrganizationRepositories -Repositories $inventory
$modulesAvailable=@('pnpm','gitleaks','nodejs','nextjs');$plan=[System.Collections.Generic.List[object]]::new()
foreach($repo in $selected){
    Write-Host "`nConfigure: $($repo.nameWithOwner)" -ForegroundColor Cyan
    Write-Host 'Available audits: 1=pnpm  2=Gitleaks  3=Node.js  4=Next.js  A=all  N=none'
    $choice=Read-Host 'Choose module numbers separated by commas (example 1,2,3)'
    $chosen=@();if($choice.Trim().ToLowerInvariant() -eq 'a'){$chosen=$modulesAvailable}elseif($choice.Trim().ToLowerInvariant() -ne 'n'){$map=@{'1'='pnpm';'2'='gitleaks';'3'='nodejs';'4'='nextjs'};$chosen=@($choice -split ','|ForEach-Object{$k=$_.Trim();if($map.ContainsKey($k)){$map[$k]}}|Select-Object -Unique)}
    if($chosen.Count){$plan.Add([pscustomobject]@{repository=$repo;modules=$chosen})}
}
if($plan.Count -eq 0){throw 'No audit modules were selected.'}
$planDoc=[pscustomobject]@{organization=$Organization;generated_at=(Get-Date).ToUniversalTime().ToString('o');repositories=@($plan|ForEach-Object{[pscustomobject]@{name_with_owner=$_.repository.nameWithOwner;archived=$_.repository.isArchived;modules=$_.modules}})}
$planDoc|ConvertTo-Json -Depth 10|Set-Content (Join-Path $OutputDirectory 'selected-audit-plan.json') -Encoding utf8
Write-Host "`nAudit plan:" -ForegroundColor Yellow;$planDoc.repositories|Format-Table -AutoSize|Out-Host
$confirm=Read-Host 'Proceed with this audit plan? [y/N]';if($confirm -notmatch '^(y|yes)$'){Write-Host 'Cancelled. Plan saved.';return}
$repoResults=[System.Collections.Generic.List[object]]::new();$workspace=Join-Path $OutputDirectory 'workspace';New-Item -ItemType Directory -Force -Path $workspace|Out-Null
foreach($entry in $plan){
    $repo=$entry.repository;$safeName=($repo.nameWithOwner -replace '[^A-Za-z0-9._-]','_');$repoPath=Join-Path $workspace $safeName;$repoOut=Join-Path (Join-Path $OutputDirectory 'repositories') $safeName;New-Item -ItemType Directory -Force -Path $repoOut|Out-Null
    Write-Host "`n=== $($repo.nameWithOwner) ===" -ForegroundColor Cyan
    try{
        if(-not(Test-Path (Join-Path $repoPath '.git'))){& gh repo clone $repo.nameWithOwner $repoPath 2>&1|Out-Host;if($LASTEXITCODE -ne 0){throw 'Repository clone failed.'}}
        else{& git -C $repoPath fetch --all --tags --prune 2>&1|Out-Host;if($LASTEXITCODE -ne 0){Write-Warning 'Git fetch returned a non-zero exit code; continuing with local checkout.'}}
    }catch{$repoResults.Add([pscustomobject]@{repository=$repo.nameWithOwner;modules=@([pscustomobject]@{module='repository';status='failed';generated_at=(Get-Date).ToUniversalTime().ToString('o');findings=@();message=$_.Exception.Message})});continue}
    $moduleResults=[System.Collections.Generic.List[object]]::new()
    foreach($module in $entry.modules){
        $moduleDir=Join-Path $repoOut $module;New-Item -ItemType Directory -Force -Path $moduleDir|Out-Null
        Write-Host "Running $module ..." -ForegroundColor Green
        try{
            switch($module){
                'pnpm' {if(-not(Test-CommandAvailable 'pnpm')){throw 'pnpm executable not found.'};$result=Invoke-PnpmAuditModule -Repository $repo.nameWithOwner -Organization $Organization -RepoPath $repoPath -ReportDir $moduleDir -ProductionOnly:$PnpmProductionOnly}
                'gitleaks' {if(-not(Test-CommandAvailable 'gitleaks')){throw 'gitleaks executable not found.'};$result=Invoke-GitleaksAuditModule -Repository $repo.nameWithOwner -Organization $Organization -RepoPath $repoPath -ReportDir $moduleDir -ConfigPath (Join-Path $ProjectRoot 'config/gitleaks.toml')}
                'nodejs' {$result=Invoke-NodeAuditModule -Repository $repo.nameWithOwner -Organization $Organization -RepoPath $repoPath}
                'nextjs' {$result=Invoke-NextJsAuditModule -Repository $repo.nameWithOwner -Organization $Organization -RepoPath $repoPath}
            }
        }catch{$result=[pscustomobject]@{organization=$Organization;repository=$repo.nameWithOwner;module=$module;status='failed';generated_at=(Get-Date).ToUniversalTime().ToString('o');findings=@();message=$_.Exception.Message}}
        $result|ConvertTo-Json -Depth 15|Set-Content (Join-Path $moduleDir 'report.json') -Encoding utf8
        Export-ZmcModuleCsv -Report $result -Path (Join-Path $moduleDir 'report.csv')
        $moduleResults.Add($result)
    }
    $repoSummary=[pscustomobject]@{organization=$Organization;repository=$repo.nameWithOwner;archived=$repo.isArchived;visibility=$repo.visibility;language=$repo.language;default_branch=$repo.defaultBranch;generated_at=(Get-Date).ToUniversalTime().ToString('o');modules=@($moduleResults)}
    $repoSummary|ConvertTo-Json -Depth 15|Set-Content (Join-Path $repoOut 'summary.json') -Encoding utf8
    $repoSummary.modules | Select-Object @{n='organization';e={$Organization}}, @{n='repository';e={$repo.nameWithOwner}}, module,status,@{n='finding_count';e={@($_.findings).Count}},generated_at,message | Export-Csv (Join-Path $repoOut 'summary.csv') -NoTypeInformation -Encoding utf8
    $repoResults.Add($repoSummary)
}
Export-ZmcReports -Organization $Organization -RepositoryResults @($repoResults) -OutputRoot $OutputDirectory
Write-Host "`nAUDIT RUN FINISHED" -ForegroundColor Cyan
Write-Host "Output: $OutputDirectory"
Write-Host "Consolidated HTML: $(Join-Path $OutputDirectory 'consolidated/security-audit-report.html')"
