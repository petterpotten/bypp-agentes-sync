# vigilar.ps1 - vigila la carpeta fuente y corre sincronizar.ps1 cada vez que cambia un .md o config.local.psd1
# Lo arranca activar-auto.ps1 al iniciar sesion (oculto). Registro: vigilar.log, en la misma carpeta

$src  = Join-Path $env:USERPROFILE ".bypp-agentes-sync"
$sync = Join-Path $src "sincronizar.ps1"
$log  = Join-Path $src "vigilar.log"

function Run-Sync {
    # proceso aparte: si sincronizar falla, el vigilante sigue vivo
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $sync 2>&1 | Out-String
    ("=== $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===`n" + $out) | Out-File $log -Encoding utf8
}

function Get-State {
    # ruta y fecha de los archivos que importan: si no cambia, no hay nada que sincronizar
    $files = @(Get-ChildItem $src -Recurse -File -Filter *.md -ErrorAction SilentlyContinue) +
             @(Get-ChildItem $src -File -Filter config.local.psd1 -ErrorAction SilentlyContinue)
    return ($files | ForEach-Object { "$($_.FullName)|$($_.LastWriteTimeUtc.Ticks)" }) -join "`n"
}

$last = Get-State
Run-Sync   # sincroniza al iniciar sesion

$w = New-Object System.IO.FileSystemWatcher $src, "*"
$w.IncludeSubdirectories = $true
$w.NotifyFilter = [System.IO.NotifyFilters]'LastWrite, FileName'

while ($true) {
    # despierta con cualquier cambio, o cada minuto por si se perdio un aviso
    [void]$w.WaitForChanged([System.IO.WatcherChangeTypes]::All, 60000)
    $now = Get-State
    if ($now -eq $last) { continue }
    # los editores guardan en varios pasos: espera a que se calme
    do { $prev = $now; Start-Sleep -Milliseconds 1500; $now = Get-State } while ($now -ne $prev)
    $last = $now
    Run-Sync
}
