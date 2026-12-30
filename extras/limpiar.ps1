# limpiar.ps1 - mueve a respaldo carpetas de herramientas que ya no usas (llena antes la lista $candidatos)
# NO borra nada: todo queda en <carpeta fuente>-respaldos\limpieza-<fecha>
# Antes de correrlo: desinstala esas herramientas y cierra los programas que las usen.
# Uso: powershell -ExecutionPolicy Bypass -File .\extras\limpiar.ps1

$userHome = $env:USERPROFILE
$src      = Join-Path $env:USERPROFILE ".bypp-agentes-sync"
$dest     = "$src-respaldos\limpieza-" + (Get-Date -Format "yyyyMMdd-HHmmss")

# Llena la lista con las carpetas que quieras revisar, una por linea (separadas por coma). Ejemplo:
#   @{ Ruta = (Join-Path $userHome ".herramienta");   Que = "Herramienta (config y sesiones)" },
#   @{ Ruta = (Join-Path $env:APPDATA "Herramienta"); Que = "Herramienta (datos que deja el desinstalador)" }
# El script pregunta antes de mover cada una.
$candidatos = @(
)

foreach ($c in $candidatos) {
    if (-not (Test-Path $c.Ruta)) { continue }
    $files = @(Get-ChildItem $c.Ruta -Recurse -Force -File -ErrorAction SilentlyContinue)
    $mb = 0
    if ($files.Count -gt 0) { $mb = [math]::Round((($files | Measure-Object Length -Sum).Sum / 1MB), 1) }
    $r = Read-Host "Mover $($c.Ruta)  [$($c.Que), $mb MB] a respaldo? (s/n)"
    if ($r -eq "s") {
        New-Item -ItemType Directory -Force -Path $dest | Out-Null
        try {
            Move-Item $c.Ruta (Join-Path $dest (Split-Path $c.Ruta -Leaf)) -Force -ErrorAction Stop
            Write-Host "  Movido."
        } catch {
            Write-Host "  NO se movio: $($_.Exception.Message)"
            $name = (Split-Path $c.Ruta -Leaf).TrimStart('.')
            $procs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "*$name*" }
            if ($procs) { Write-Host "  Procesos que la pueden tener abierta: $(($procs | Select-Object -ExpandProperty Name -Unique) -join ', ')" }
            Write-Host "  Cierra VS Code y esos procesos, y vuelve a correr el script."
        }
    }
}

if (Test-Path $dest) {
    Write-Host "`nRespaldo en: $dest"
    Write-Host "Usa todo normal unos dias; si nada falla, borra esa carpeta."
} else {
    Write-Host "`nNo se movio nada."
}
