<#
 HASH_RUST.ps1 - impronta (hash) del progetto RUST_PROJECT per controllare che la copia scaricata da GitHub (ufficio, San Giorno, ...)
 sia uguale all'originale che sta sul PC di casa (luogo CASA).
 Uso:
   Genera il manifest di questo PC:   powershell -File 95_HASH\HASH_RUST.ps1 -Azione Genera -Luogo CASA
   Verifica una copia (altro PC):     powershell -File 95_HASH\HASH_RUST.ps1 -Azione Verifica -Luogo UFFICIO
        (confronta con 95_HASH\HASH_RUST_CASA.txt, il manifest dell'originale arrivato con il pull; altro file: -Originale <file>)
 Il manifest (95_HASH\HASH_RUST_<LUOGO>.txt) contiene: testata, [REPOSITORY] con HEAD di ogni repository, [FILE] con SHA-256 di ogni file di codice.
 Perimetro file: .rs .toml .lock .md .ps1 .bat .py .csv .sql .gitignore .gitattributes, in tutto l'albero, ESCLUSI: .git, 98_TARGET, target, LOG, 20_LOG,
   SALVATAGGI, BACKUP_*, ACCESS, 95_HASH (i suoi file di uscita; gli script si, vedi sotto), i .mdb e i file generati (MAPPA_*.html).
   ESCLUSI anche i file IGNORATI DA GIT (decisione dell'utente, 2026-12-18): l'impronta contiene solo cio' che va su GitHub. Ogni file
   si chiede (git check-ignore) alla repository piu' interna che lo contiene; i file gia' tracciati restano sempre. Senza git: nessun filtro.
   Gli script di 95_HASH (*.ps1) sono nel perimetro; i file HASH_RUST_*.txt e CONFRONTO_RUST_*.txt no (sono l'uscita: non possono contenere se stessi).
 Fine riga: CRLF e LF sono equivalenti (si calcola l'hash senza i CR), cosi' git con autocrlf non da' falsi allarmi.
 HEAD: per ogni repository con .git si registra il commit; 95_HASH non e' registrata (il suo commit contiene il manifest stesso).
 Verifica: IDENTICO solo se tutti i file hanno lo stesso hash e gli HEAD in comune sono uguali. Uscita: 0 identico/generato, 1 differenze, 2 errore.
 Non modifica nulla fuori da 95_HASH. Log: LOG\HASH\HASH_<azione>_<data_ora>_LOG.txt e riga in LOG\NAVIGATORE_<LUOGO>_LOG.MD.
#>
param(
    [ValidateSet('Genera', 'Verifica')][string]$Azione = 'Genera',
    [string]$Luogo = 'CASA', [string]$Originale = '', [string]$Radice = ''
)
$ErrorActionPreference = 'Stop'
if (-not $Radice) { $Radice = Split-Path -Parent $PSScriptRoot }
$Luogo = $Luogo.Trim().ToUpper()
if ($Luogo -notmatch '^[A-Z0-9_]{2,20}$') { Write-Host "ERRORE: luogo non valido: $Luogo"; exit 2 }
$HashDir = Join-Path $Radice '95_HASH'
$LogDir = Join-Path $Radice 'LOG\HASH'; New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$Log = Join-Path $LogDir ("HASH_{0}_{1}_LOG.txt" -f $Azione, (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'))
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Log($m) { $l = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $m; Write-Host $l; Add-Content -Path $Log -Value $l -Encoding UTF8 }
function Chiudi($rc) {
    Log ('ESITO: ' + @('OK', 'DIFFERENZE', 'ERRORE')[$rc])
    $nl = Join-Path $Radice 'BAT\LUOGO_LOG.ps1'   # registro del luogo (CASA, UFFICIO, ...); una copia vecchia senza lo script usa il nome di prima
    $nav = if (Test-Path -LiteralPath $nl) { & $nl -Radice $Radice } else { Join-Path $Radice 'LOG\NAVIGATORE_LOG.txt' }
    Add-Content -Path $nav -Value ('{0} HASH_RUST azione={1} luogo={2} esito={3} log={4}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Azione, $Luogo, $rc, $Log) -Encoding UTF8
    exit $rc
}
$Estensioni = @('.rs', '.toml', '.lock', '.md', '.ps1', '.bat', '.py', '.csv', '.sql', '.gitignore', '.gitattributes')
$Escluse = '^(\.git|98_TARGET|target|LOG|20_LOG|SALVATAGGI|ACCESS|node_modules)$|^BACKUP_'

function Hash-File([string]$p) {   # SHA-256 senza i CR di CRLF
    $b = [IO.File]::ReadAllBytes($p)
    $ms = New-Object IO.MemoryStream
    for ($i = 0; $i -lt $b.Length; $i++) { if ($b[$i] -eq 13 -and ($i + 1) -lt $b.Length -and $b[$i + 1] -eq 10) { continue }; $ms.WriteByte($b[$i]) }
    $sha = [Security.Cryptography.SHA256]::Create(); $h = $sha.ComputeHash($ms.ToArray()); $sha.Dispose(); $ms.Dispose()
    return ([BitConverter]::ToString($h) -replace '-', '').ToLowerInvariant()
}
function Elenca-File([string]$dir, [string]$rel, $acc) {
    foreach ($e in Get-ChildItem -LiteralPath $dir -Force) {
        $r = if ($rel) { "$rel\$($e.Name)" } else { $e.Name }
        if ($e.PSIsContainer) {
            if ($e.Name -match $Escluse) { continue }
            if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            Elenca-File $e.FullName $r $acc
        } else {
            $ext = $e.Extension.ToLowerInvariant(); if ($e.Name -in @('.gitignore', '.gitattributes')) { $ext = $e.Name }
            if ($Estensioni -notcontains $ext) { continue }
            if ($e.Name -like 'MAPPA_*.html') { continue }
            if ($rel -eq '' -and $e.Name -eq 'README_APPUNTI_PERSONALI.md') { continue }   # personale: non e' su GitHub
            if ($rel -eq '95_HASH' -and $e.Name -match '^(HASH_RUST_|CONFRONTO_RUST_)') { continue }
            $acc.Add($r) | Out-Null
        }
    }
}
function Repository-Elenco {   # radice e ogni cartella con .git (macro, micro, servizio), senza entrare in cartelle escluse
    $res = New-Object System.Collections.Generic.List[object]
    $res.Add(@{ Nome = 'RUST_PROJECT'; Dir = $Radice; Rel = '.' })
    function Cerca([string]$d, [string]$rel) {
        foreach ($x in Get-ChildItem -LiteralPath $d -Directory -Force) {
            if ($x.Name -match $Escluse) { continue }
            $r = if ($rel) { "$rel\$($x.Name)" } else { $x.Name }
            if (Test-Path -LiteralPath (Join-Path $x.FullName '.git')) { $res.Add(@{ Nome = ('RUST_' + ($x.Name -replace '^(\d\d)_', '$1_')); Dir = $x.FullName; Rel = $r }) }
            if ($x.Name -match '^\d\d_') { Cerca $x.FullName $r }
        }
    }
    Cerca $Radice ''
    return $res
}
function Togli-Ignorati($elenco) {   # toglie dall'elenco i file che git ignora, ognuno chiesto alla repository piu' interna
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { return }
    $vecchio = $ErrorActionPreference; $ErrorActionPreference = 'Continue'   # lo stderr di git non e' un errore fatale
    $encVecchio = [Console]::OutputEncoding; $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $OutputEncoding = $utf8NoBom; [Console]::OutputEncoding = $utf8NoBom   # percorsi con accenti verso e da git
    # repository con .git, dalla piu' interna (percorso piu' lungo) alla radice
    $repo = @(Repository-Elenco | Where-Object { Test-Path -LiteralPath (Join-Path $_.Dir '.git') } | Sort-Object { if ($_.Rel -eq '.') { 0 } else { $_.Rel.Length } } -Descending)
    $gruppi = @{}
    foreach ($f in $elenco) {
        $r = $repo | Where-Object { $_.Rel -eq '.' -or $f.StartsWith($_.Rel + '\', [StringComparison]::OrdinalIgnoreCase) } | Select-Object -First 1
        if (-not $r) { continue }
        if (-not $gruppi.ContainsKey($r.Dir)) { $gruppi[$r.Dir] = New-Object System.Collections.Generic.List[object] }
        $dentro = if ($r.Rel -eq '.') { $f } else { $f.Substring($r.Rel.Length + 1) }
        $gruppi[$r.Dir].Add(@{ File = $f; Git = ($dentro -replace '\\', '/') })
    }
    $ignorati = New-Object System.Collections.Generic.HashSet[string]
    foreach ($dir in $gruppi.Keys) {
        $perGit = @{}; foreach ($x in $gruppi[$dir]) { $perGit[$x.Git] = $x.File }
        # -z: percorsi separati da NUL (PowerShell 5.1 aggiungerebbe un CR a ogni riga e git cercherebbe 'file\r')
        $ingresso = ([string]::Join([string][char]0, [string[]]@($perGit.Keys))) + [char]0
        $uscita = ($ingresso | & git -c core.quotepath=false -C $dir check-ignore --stdin -z 2>$null) -join ''
        foreach ($u in ($uscita -split [char]0)) { $k = $u.Trim(); if ($k -and $perGit.ContainsKey($k)) { [void]$ignorati.Add($perGit[$k]) } }
    }
    [Console]::OutputEncoding = $encVecchio; $ErrorActionPreference = $vecchio
    foreach ($i in $ignorati) { [void]$elenco.Remove($i); Log "    fuori dall'impronta (ignorato da git): $i" }
}
function Leggi-Manifest([string]$p) {
    $m = @{ File = @{}; Head = @{}; Luogo = ''; Totale = '' }; $sez = ''
    foreach ($l in [IO.File]::ReadAllLines($p, $utf8)) {
        if ($l -match '^# luogo: (.+)$') { $m.Luogo = $Matches[1] } elseif ($l -match '^# totale: (\S+)') { $m.Totale = $Matches[1] }
        if ($l -eq '[REPOSITORY]') { $sez = 'R'; continue } elseif ($l -eq '[FILE]') { $sez = 'F'; continue }
        if ($l -match '^#' -or $l.Trim() -eq '') { continue }
        if ($sez -eq 'F') { $p2 = $l -split '  ', 2; if ($p2.Count -eq 2) { $m.File[$p2[1]] = $p2[0] } }
        elseif ($sez -eq 'R') { $p2 = $l -split '  ', 2; if ($p2.Count -eq 2) { $m.Head[$p2[0]] = $p2[1] } }
    }
    return $m
}

try {
    Log "=============== HASH RUST: $Azione ($Luogo) ==============="
    if (-not (Test-Path -LiteralPath $HashDir)) { Log "ERRORE: cartella 95_HASH non trovata in $Radice"; Chiudi 2 }
    # ---- calcolo
    $elenco = New-Object System.Collections.Generic.List[string]
    Elenca-File $Radice '' $elenco; Togli-Ignorati $elenco
    $chiavi = [string[]]@($elenco); [Array]::Sort($chiavi, [StringComparer]::Ordinal)
    $mappa = @{}; foreach ($k in $chiavi) { $mappa[$k] = Hash-File (Join-Path $Radice $k) }
    $righeF = New-Object System.Collections.Generic.List[string]
    foreach ($k in $chiavi) { $righeF.Add("$($mappa[$k])  $k") }
    $corpoF = [string]::Join("`n", $righeF.ToArray())
    $sha = [Security.Cryptography.SHA256]::Create(); $totale = ([BitConverter]::ToString($sha.ComputeHash($utf8.GetBytes($corpoF))) -replace '-', '').ToLowerInvariant(); $sha.Dispose()
    $heads = New-Object System.Collections.Generic.List[string]; $headMap = @{}
    if (Get-Command git -ErrorAction SilentlyContinue) {
        $ErrorActionPreference = 'Continue'   # PowerShell 5.1: lo stderr di git con 'Stop' diventerebbe un errore fatale
        foreach ($r in (Repository-Elenco)) {
            if ($r.Rel -eq '95_HASH') { continue }
            if (-not (Test-Path -LiteralPath (Join-Path $r.Dir '.git'))) { continue }   # copia senza git: niente HEAD, restano i file
            $h = (& git -C $r.Dir rev-parse --short=12 HEAD 2>$null); if ($LASTEXITCODE -ne 0) { $h = 'nessun-commit' }
            $mod = @(& git -C $r.Dir status --porcelain 2>$null | Where-Object { $_ }).Count
            $heads.Add("$($r.Nome)  HEAD=$h MODIFICHE=$mod"); $headMap[$r.Nome] = "HEAD=$h MODIFICHE=$mod"
        }
    }
    $ErrorActionPreference = 'Stop'
    Log "file nel perimetro: $($chiavi.Count)   repository con .git: $($heads.Count)   totale: $totale"

    if ($Azione -eq 'Genera') {
        $t = @('# MANIFEST HASH RUST_PROJECT', "# luogo: $Luogo", "# pc: $env:COMPUTERNAME", "# data: $(Get-Date -Format 'yyyy-MM-dd HH:mm')", "# file: $($chiavi.Count)", "# totale: $totale", '# formato: <sha256 senza CR>  <percorso relativo alla radice>; [REPOSITORY]: nome  HEAD=<commit> MODIFICHE=<n>', '[REPOSITORY]') + $heads.ToArray() + @('[FILE]') + $righeF.ToArray()
        $out = Join-Path $HashDir "HASH_RUST_$Luogo.txt"
        [IO.File]::WriteAllText($out, ([string]::Join("`n", $t) + "`n"), $utf8)
        Log "manifest scritto: $out"
        $conMod = @($headMap.GetEnumerator() | Where-Object { $_.Value -notmatch 'MODIFICHE=0$' })
        if ($conMod.Count -gt 0) { Log ("AVVISO: repository con modifiche non salvate al momento dell'hash: " + (($conMod | ForEach-Object { $_.Key }) -join ', ')) }
        Chiudi 0
    }

    # ---- Verifica
    if (-not $Originale) { $Originale = Join-Path $HashDir 'HASH_RUST_CASA.txt' }
    if (-not (Test-Path -LiteralPath $Originale)) { Log "ERRORE: manifest dell'originale non trovato: $Originale (fare prima il pull di RUST_95_HASH)"; Chiudi 2 }
    if ($Luogo -eq 'CASA') { Log 'AVVISO: la verifica con luogo CASA confronta l''originale con se stesso: usare il luogo del PC ospite (es. UFFICIO)' }
    $O = Leggi-Manifest $Originale
    $soloQui = @($mappa.Keys | Where-Object { -not $O.File.ContainsKey($_) } | Sort-Object)
    $soloOr = @($O.File.Keys | Where-Object { -not $mappa.ContainsKey($_) } | Sort-Object)
    $div = @($mappa.Keys | Where-Object { $O.File.ContainsKey($_) -and $O.File[$_] -ne $mappa[$_] } | Sort-Object)
    $headDiv = @($headMap.Keys | Where-Object { $O.Head.ContainsKey($_) -and (($O.Head[$_] -replace ' MODIFICHE=.*$', '') -ne ($headMap[$_] -replace ' MODIFICHE=.*$', '')) } | Sort-Object)
    $headMan = @($headMap.Keys | Where-Object { -not $O.Head.ContainsKey($_) } | Sort-Object)
    $righe = @("CONFRONTO RUST_PROJECT  originale ($($O.Luogo), $Originale)  contro  questo PC ($Luogo)",
        "file originale: $($O.File.Count)   file qui: $($mappa.Count)   uguali: $($mappa.Count - $soloQui.Count - $div.Count)")
    foreach ($x in $div) { $righe += "  CONTENUTO DIVERSO : $x" }
    foreach ($x in $soloOr) { $righe += "  MANCA QUI         : $x" }
    foreach ($x in $soloQui) { $righe += "  IN PIU' QUI       : $x" }
    foreach ($x in $headDiv) { $righe += "  COMMIT DIVERSO    : $x  originale $($O.Head[$x])  qui $($headMap[$x])" }
    foreach ($x in $headMan) { $righe += "  repository non nell'originale (non confrontata): $x" }
    $ok = ($div.Count + $soloOr.Count + $soloQui.Count + $headDiv.Count) -eq 0
    $righe += $(if ($ok) { 'RISULTATO: IDENTICO. La copia coincide con l''originale.' } else { 'RISULTATO: DIVERSO. La copia NON coincide con l''originale.' })
    foreach ($r in $righe) { Log $r }
    [IO.File]::WriteAllText((Join-Path $HashDir "CONFRONTO_RUST_$Luogo.txt"), ([string]::Join("`n", $righe) + "`n"), $utf8)
    if ($ok) { Chiudi 0 } else { Chiudi 1 }
}
catch { Log ("ERRORE: " + $_.Exception.Message + ' (' + $_.InvocationInfo.ScriptLineNumber + ')'); Chiudi 2 }
