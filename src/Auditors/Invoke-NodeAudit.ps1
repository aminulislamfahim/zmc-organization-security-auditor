function Invoke-NodeAuditModule {
    param([string]$Repository,[string]$Organization,[string]$RepoPath)
    $items=[System.Collections.Generic.List[object]]::new()
    $files = @(Get-ChildItem -LiteralPath $RepoPath -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '[\\/]node_modules[\\/]' -and ($_.Name -in @('.nvmrc','.node-version','package.json') -or $_.Name -eq 'Dockerfile') })
    foreach($f in $files) {
        if($f.Name -eq 'package.json') { try { $p=Get-Content $f.FullName -Raw | ConvertFrom-Json; if($p.engines.node){$items.Add([pscustomobject]@{file=$f.FullName.Substring($RepoPath.Length).TrimStart('\','/'); type='engines.node'; value=$p.engines.node})}; if($p.packageManager){$items.Add([pscustomobject]@{file=$f.FullName.Substring($RepoPath.Length).TrimStart('\','/'); type='packageManager'; value=$p.packageManager})} } catch {} }
        elseif($f.Name -eq 'Dockerfile') { $lines=Select-String -LiteralPath $f.FullName -Pattern '^\s*FROM\s+(?:--platform=\S+\s+)?node:(\S+)' ; foreach($line in $lines){$items.Add([pscustomobject]@{file=$f.FullName.Substring($RepoPath.Length).TrimStart('\','/');type='docker-node-image';value=$line.Matches[0].Groups[1].Value})} }
        else { $value=(Get-Content $f.FullName -Raw).Trim(); if($value){$items.Add([pscustomobject]@{file=$f.FullName.Substring($RepoPath.Length).TrimStart('\','/');type='node-version-file';value=$value})} }
    }
    $findings=@(); foreach($item in $items){ if($item.value -match '^(8|10|12|14|16)(\.|$|\s|-)'){$findings += [pscustomobject]@{severity='review_required';title='Potentially outdated Node.js major version';evidence=$item.value;file=$item.file;recommendation='Verify this Node.js release against the official release schedule and plan an upgrade to a supported LTS line.'}} }
    return [pscustomobject]@{organization=$Organization;repository=$Repository;module='nodejs';status='completed';generated_at=(Get-Date).ToUniversalTime().ToString('o');detected_declarations=@($items);findings=@($findings)}
}
