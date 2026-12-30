# activar-auto.ps1 - deja vigilar.ps1 corriendo siempre (arranca oculto al iniciar sesion)
# Requiere haber corrido sincronizar.ps1 una vez (para que exista la carpeta fuente).
# Activar:     powershell -ExecutionPolicy Bypass -File .\activar-auto.ps1
# Desactivar:  powershell -ExecutionPolicy Bypass -File .\activar-auto.ps1 -Desactivar

param([switch]$Desactivar)

$src     = Join-Path $env:USERPROFILE ".bypp-agentes-sync"
$watcher = Join-Path $src "vigilar.ps1"
$lnk     = Join-Path ([Environment]::GetFolderPath("Startup")) "bypp-vigilar.lnk"
$psArgs  = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$watcher`""

# detener instancias que ya esten corriendo
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.CommandLine -like "*vigilar.ps1*" } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

if ($Desactivar) {
    if (Test-Path $lnk) { Remove-Item $lnk }
    Write-Host "Sincronizacion automatica desactivada."
    return
}

if (-not (Test-Path $watcher)) {
    Write-Host "No existe $watcher. Corre primero sincronizar.ps1."
    return
}

$sh = New-Object -ComObject WScript.Shell
$s = $sh.CreateShortcut($lnk)
$s.TargetPath  = "powershell.exe"
$s.Arguments   = $psArgs
$s.WindowStyle = 7   # minimizado
$s.Save()

Start-Process powershell.exe -ArgumentList $psArgs -WindowStyle Hidden
Write-Host "Listo: cada vez que guardes un .md o config.local.psd1 en $src se sincroniza solo."
Write-Host "Registro: $(Join-Path $src 'vigilar.log')"
