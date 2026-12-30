# sincronizar.ps1 - conecta la carpeta fuente ($src) con:
#   Claude Code, OpenCode (+ oh-my-opencode), Antigravity, GitHub Copilot y Codex
#   Que agentes se sincronizan: lista Agentes de config.local.psd1; sin ella, los que esten instalados.
# Uso: powershell -ExecutionPolicy Bypass -File .\sincronizar.ps1
# Si se corre desde otra carpeta, copia su contenido a la carpeta fuente (sobrescribe).
# Despues: edita SOLO archivos dentro de la carpeta fuente y vuelve a correrlo desde ahi.
# Reglas personales (opcional): RULES.local.md, se agrega despues de RULES.md.

$ErrorActionPreference = "Stop"
$userHome = $env:USERPROFILE
$src      = Join-Path $env:USERPROFILE ".bypp-agentes-sync"
$srcRef   = "~/" + (Split-Path $src -Leaf)   # la misma ruta, como se escribe en las reglas
$oldName  = "bypetterpotten"                 # nombre anterior: solo para reconocer y limpiar esa instalacion
$oldSkills = "memo", "memo-init", "memo-sync", "entorno"   # nombres anteriores de las skills (ahora bypp-*): solo para quitar sus enlaces
$stamp    = Get-Date -Format "yyyyMMdd-HHmmss"
$mark     = "<!-- GENERADO por sincronizar.ps1 desde"   # identifica los archivos generados
$utf8     = New-Object System.Text.UTF8Encoding $false   # UTF-8 sin BOM
$backups  = "$src-respaldos\$stamp"   # fuera de las carpetas de las herramientas

function Write-NoBom($path, $text) {
    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
    [System.IO.File]::WriteAllText($path, $text, $utf8)
}

function Get-BackupPath($path) {
    if ($path.StartsWith("$userHome\")) { $rel = $path.Substring($userHome.Length).TrimStart('\') }
    else { $rel = $path.Replace(':', '') }   # fuera del perfil (p. ej. CODEX_HOME en otra unidad)
    $dest = Join-Path $backups $rel
    New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
    return $dest
}

function Move-ToBackup($path) {
    $dest = Get-BackupPath $path
    Move-Item $path $dest -Force
    Write-Host "  Respaldo: $dest"
}

function Is-Link($path) {
    if (-not (Test-Path $path)) { return $false }
    $item = Get-Item $path -Force
    return ($item.LinkType -eq "Junction" -or $item.LinkType -eq "SymbolicLink")
}

function Remove-LinkOrBackup($path) {
    if (Test-Path $path) {
        if (Is-Link $path) { [System.IO.Directory]::Delete($path) }   # quita el enlace, no el destino
        else { Move-ToBackup $path }
    }
}

function Link-Dir($link, $target) {
    if (Is-Link $link) {
        $item = Get-Item $link -Force
        if ($item.Target -contains $target) { Write-Host "  OK (ya enlazado): $link"; return }
    }
    Remove-LinkOrBackup $link
    New-Item -ItemType Directory -Force -Path (Split-Path $link) | Out-Null
    try {
        New-Item -ItemType Junction -Path $link -Target $target | Out-Null
        Write-Host "  Enlazado: $link"
    } catch {
        Copy-Item $target $link -Recurse -Force
        Write-Host "  Copiado (no se pudo enlazar): $link -> vuelve a correr el script tras editar"
    }
}

function Remove-OldSkillLinks($dir) {
    # Quita los enlaces con los nombres anteriores, solo si apuntan a esta fuente o a la instalacion vieja.
    # Carpetas reales, enlaces ajenos y skills que sigan existiendo con ese nombre no se tocan.
    foreach ($n in $oldSkills) {
        $link = Join-Path $dir $n
        if (($skills.Name -contains $n) -or -not (Is-Link $link)) { continue }
        $target = [string](Get-Item $link -Force).Target
        if ($target -like "$src\*" -or $target -like "$userHome\.$oldName\*") {
            [System.IO.Directory]::Delete($link)   # quita el enlace, no el destino
            Write-Host "  Quitado enlace viejo: $link"
        }
    }
}

function Set-ClaudeAttribution($path) {
    # Mezcla SOLO la clave "attribution" en settings.json; conserva el resto.
    # Idempotente: si ya tiene esos valores no escribe ni respalda. JSON invalido -> se detiene sin tocar nada.
    $wanted = [ordered]@{ commit = ""; pr = ""; sessionUrl = $false }
    if (-not (Test-Path $path)) {
        Write-NoBom $path ((@{ attribution = $wanted } | ConvertTo-Json -Depth 5) + "`n")
        Write-Host "  Creado: $path"
        return
    }
    $raw = [System.IO.File]::ReadAllText($path)
    try { $settings = $raw | ConvertFrom-Json } catch { $settings = $null }
    if ($settings -isnot [System.Management.Automation.PSCustomObject]) {
        throw "settings.json no es JSON valido (o no es un objeto): $path. No se modifico nada; corrigelo y vuelve a correr el script."
    }
    $current = $settings.attribution
    $same = ($current -is [System.Management.Automation.PSCustomObject]) -and
            ($current.commit -is [string]) -and ($current.commit -eq "") -and
            ($current.pr -is [string]) -and ($current.pr -eq "") -and
            ($current.sessionUrl -is [bool]) -and (-not $current.sessionUrl)
    if ($same) { Write-Host "  OK (sin cambios): $path"; return }

    $dest = Get-BackupPath $path
    Copy-Item $path $dest -Force
    Write-Host "  Respaldo: $dest"
    if ($current -isnot [System.Management.Automation.PSCustomObject]) {
        $settings | Add-Member -NotePropertyName attribution -NotePropertyValue ([pscustomobject]@{}) -Force
        $current = $settings.attribution
    }
    foreach ($k in $wanted.Keys) { $current | Add-Member -NotePropertyName $k -NotePropertyValue $wanted[$k] -Force }
    Write-NoBom $path (($settings | ConvertTo-Json -Depth 100) + "`n")
    Write-Host "  Escrito: $path"
}

function Write-Managed($path, $text) {
    if (Test-Path $path) {
        $current = [System.IO.File]::ReadAllText($path)
        if ($current -eq $text) { Write-Host "  OK (sin cambios): $path"; return }
        $own = $current.Contains("GENERADO por sincronizar.ps1") -or
               $current.Contains("@$srcRef/RULES.md") -or
               $current.Contains("@~/.$oldName/RULES.md")
        if (-not $own) {
            $dest = Get-BackupPath $path
            Copy-Item $path $dest -Force
            Write-Host "  Respaldo: $dest"
        }
    }
    Write-NoBom $path $text
    Write-Host "  Escrito: $path"
}

# ---------------------------------------------------------------
# 1) Instalar/actualizar la fuente unica
if ($PSScriptRoot -ne $src) {
    Write-Host "Copiando fuente a $src ..."
    New-Item -ItemType Directory -Force -Path $src | Out-Null
    # sin .git: no mezclar el historial de dos copias del repo
    Get-ChildItem $PSScriptRoot -Force | Where-Object { $_.Name -ne ".git" } |
        ForEach-Object { Copy-Item $_.FullName $src -Recurse -Force }
}

$rulesText = [System.IO.File]::ReadAllText((Join-Path $src "RULES.md"))
$localPath = Join-Path $src "RULES.local.md"
$hasLocal  = Test-Path $localPath
if ($hasLocal) { $rulesText = $rulesText.TrimEnd() + "`n`n" + [System.IO.File]::ReadAllText($localPath) }
$header    = "$mark $srcRef/RULES.md (y RULES.local.md si existe). No edites aqui: edita la fuente y vuelve a correr el script. -->`n"
$generated = $header + $rulesText
$skills    = Get-ChildItem (Join-Path $src "skills") -Directory
$ruleFiles = Get-ChildItem (Join-Path $src "rules") -Filter *.md

# ---------------------------------------------------------------
# 2) Tabla de agentes. Para agregar uno nuevo basta con otra entrada:
#   Nombre     como se escribe en Agentes (config.local.psd1)
#   Carpeta    su carpeta en el perfil: si existe, el agente se considera instalado
#   Reglas     archivo de reglas globales
#   Formato    "copia" (RULES.md + RULES.local.md) o "import" (lineas @ruta, solo si el agente las expande)
#   Skills     carpeta de skills; varios agentes pueden compartirla
#   PorArchivo reglas por tipo de archivo; $null si no las soporta
#   FormatoPorArchivo  "enlace" (a rules/) o "instructions" (*.instructions.md con applyTo)
$codexDir = Join-Path $userHome ".codex"
if ($env:CODEX_HOME) { $codexDir = $env:CODEX_HOME }
$agentes = @(
    @{ Nombre = "Claude Code"
       Carpeta = Join-Path $userHome ".claude"
       Reglas  = Join-Path $userHome ".claude\CLAUDE.md";                  Formato = "import"
       Skills  = Join-Path $userHome ".claude\skills"
       PorArchivo = Join-Path $userHome ".claude\rules\bypp";              FormatoPorArchivo = "enlace" },
    @{ Nombre = "OpenCode"          # tambien oh-my-opencode; su AGENTS.md tiene prioridad sobre ~/.claude/CLAUDE.md
       Carpeta = Join-Path $userHome ".config\opencode"
       Reglas  = Join-Path $userHome ".config\opencode\AGENTS.md";         Formato = "copia"
       Skills  = Join-Path $userHome ".claude\skills"
       PorArchivo = $null },
    @{ Nombre = "Antigravity"
       Carpeta = Join-Path $userHome ".gemini"
       Reglas  = Join-Path $userHome ".gemini\GEMINI.md";                  Formato = "copia"
       Skills  = Join-Path $userHome ".gemini\config\skills"
       PorArchivo = $null },
    @{ Nombre = "Copilot"
       Carpeta = Join-Path $userHome ".copilot"
       Reglas  = Join-Path $userHome ".copilot\copilot-instructions.md";   Formato = "copia"
       Skills  = Join-Path $userHome ".claude\skills"
       PorArchivo = Join-Path $userHome ".copilot\instructions";           FormatoPorArchivo = "instructions" },
    @{ Nombre = "Codex"             # respeta CODEX_HOME; AGENTS.override.md es del usuario y no se toca
       Carpeta = $codexDir
       Reglas  = Join-Path $codexDir "AGENTS.md";                          Formato = "copia"
       Skills  = Join-Path $userHome ".agents\skills"
       PorArchivo = $null }
)

function Test-Installed($agent) {
    # Una carpeta que solo tiene "skills" pudo crearla este script para otro agente que la comparte: no cuenta.
    if (-not (Test-Path $agent.Carpeta)) { return $false }
    $names = @(Get-ChildItem $agent.Carpeta -Force | ForEach-Object { $_.Name })
    return -not ($names.Count -eq 1 -and $names[0] -eq "skills")
}

function Get-Stub([bool]$withLocal) {
    $t = "<!-- No edites aqui: las reglas viven en $srcRef/RULES.md -->`n@$srcRef/RULES.md`n"
    if ($withLocal) { $t += "@$srcRef/RULES.local.md`n" }
    return $t + "`nSi alguna linea con @ no se expandio, lee y sigue ese archivo.`n"
}

function Remove-Generated($path) {
    # Borra un archivo solo si lo genero este script; si no, lo deja como esta.
    if (-not (Test-Path $path -PathType Leaf)) { return }
    $current = [System.IO.File]::ReadAllText($path)
    if ($current.Contains($mark) -or $current -eq (Get-Stub $true) -or $current -eq (Get-Stub $false)) {
        Remove-Item $path -Force
        Write-Host "  Quitado: $path"
    } elseif ($current.Contains("@$srcRef/RULES.md")) {
        Write-Host "  Se deja (tiene cambios tuyos): $path. Quita a mano las lineas @$srcRef"
    }
}

function Remove-SourceLink($path) {
    # Quita un enlace solo si apunta a esta fuente.
    if ((Is-Link $path) -and ([string](Get-Item $path -Force).Target -like "$src\*")) {
        [System.IO.Directory]::Delete($path)   # quita el enlace, no el destino
        Write-Host "  Quitado enlace: $path"
    }
}

function Sync-FileRules($agent) {
    if (-not $agent.PorArchivo) { return }
    if ($agent.FormatoPorArchivo -eq "enlace") { Link-Dir $agent.PorArchivo (Join-Path $src "rules"); return }
    foreach ($r in $ruleFiles) {   # rules/*.md (paths:) -> *.instructions.md (applyTo:)
        $t = [System.IO.File]::ReadAllText($r.FullName)
        if ($t -match '(?s)^---\r?\n(.*?)\r?\n---\r?\n(.*)$') {
            $fm = $matches[1]; $body = $matches[2]
            $globs = [regex]::Matches($fm, '-\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
            $apply = $globs -join ","
            $out = "---`napplyTo: `"$apply`"`n---`n$mark $srcRef/rules/$($r.Name) -->`n$body"
            Write-Managed (Join-Path $agent.PorArchivo "bypp-$($r.BaseName).instructions.md") $out
        }
    }
}

function Remove-FileRules($agent) {
    if (-not $agent.PorArchivo) { return }
    if ($agent.FormatoPorArchivo -eq "enlace") { Remove-SourceLink $agent.PorArchivo; return }
    Get-ChildItem $agent.PorArchivo -Filter "bypp-*.instructions.md" -ErrorAction SilentlyContinue |
        ForEach-Object { Remove-Generated $_.FullName }
}

# ---------------------------------------------------------------
# 3) Opciones personales (config.local.psd1, opcional; ver config.local.example.psd1)
#    Va antes de conectar nada: si algo no es valido, el script se detiene sin haber tocado el perfil.
$config     = @{}
$configPath = Join-Path $src "config.local.psd1"
if (Test-Path $configPath) { $config = Import-PowerShellDataFile $configPath }
if ($config.ContainsKey("Agentes")) {
    $chosen  = @($config.Agentes)
    $unknown = @($chosen | Where-Object { @($agentes | ForEach-Object { $_.Nombre }) -notcontains $_ })
    if ($unknown.Count -gt 0) {
        throw "Agentes desconocidos en config.local.psd1: $($unknown -join ', '). Disponibles: $(($agentes | ForEach-Object { $_.Nombre }) -join ', '). No se modifico nada."
    }
    $active = @($agentes | Where-Object { $chosen -contains $_.Nombre })
} else {
    $active = @($agentes | Where-Object { Test-Installed $_ })
}
$activeNames = @($active | ForEach-Object { $_.Nombre })
$inactive    = @($agentes | Where-Object { $activeNames -notcontains $_.Nombre })
Write-Host "Agentes activos: $(if ($active.Count) { $activeNames -join ', ' } else { 'ninguno' })"

if ($config.QuitarAtribucionIA -eq $true -and $activeNames -contains "Claude Code") {
    Write-Host "`nClaude Code settings.json (attribution):"
    Set-ClaudeAttribution (Join-Path $userHome ".claude\settings.json")
}

# ---------------------------------------------------------------
# 4) Limpieza de instalaciones anteriores
$skillDirs = @($agentes | ForEach-Object { $_.Skills } | Select-Object -Unique)
foreach ($d in $skillDirs) { Remove-OldSkillLinks $d }
$oldRules = Join-Path $userHome ".claude\rules\$oldName"   # enlace con el nombre anterior: cargaria las reglas dos veces
if (Is-Link $oldRules) { [System.IO.Directory]::Delete($oldRules); Write-Host "  Quitado enlace viejo: $oldRules" }
if ($activeNames -contains "Claude Code") {
    foreach ($r in $ruleFiles) {   # copias sueltas de la primera version -> respaldo (evita duplicados)
        $old = Join-Path $userHome ".claude\rules\$($r.Name)"
        if ((Test-Path $old) -and -not (Is-Link $old)) { Move-ToBackup $old }
    }
}
Get-ChildItem (Join-Path $userHome ".copilot\instructions") -Filter "$oldName-*.instructions.md" -ErrorAction SilentlyContinue |
    ForEach-Object { Remove-Generated $_.FullName }

# ---------------------------------------------------------------
# 5) Agentes activos
$linkedDirs = @()
foreach ($a in $active) {
    Write-Host "`n$($a.Nombre):"
    if ($a.Formato -eq "import") { Write-Managed $a.Reglas (Get-Stub $hasLocal) }
    else { Write-Managed $a.Reglas $generated }
    if ($linkedDirs -contains $a.Skills) { Write-Host "  Skills compartidas: $($a.Skills)" }
    else {
        foreach ($s in $skills) { Link-Dir (Join-Path $a.Skills $s.Name) $s.FullName }
        $linkedDirs += $a.Skills
    }
    Sync-FileRules $a
}
if ($activeNames -contains "Codex" -and (Test-Path (Join-Path $codexDir "AGENTS.override.md"))) {
    Write-Host "  Aviso: existe AGENTS.override.md en $codexDir; Codex lo usa en lugar de AGENTS.md"
}

# ---------------------------------------------------------------
# 6) Agentes inactivos: quita solo lo que este script genero para ellos
if ($inactive.Count -gt 0) {
    Write-Host "`nInactivos: $(($inactive | ForEach-Object { $_.Nombre }) -join ', ')"
    foreach ($a in $inactive) { Remove-Generated $a.Reglas; Remove-FileRules $a }
    foreach ($d in $skillDirs) {
        if ($linkedDirs -contains $d) { continue }   # la sigue usando un agente activo
        foreach ($s in $skills) { Remove-SourceLink (Join-Path $d $s.Name) }
    }
}

Write-Host "`nListo. Fuente unica: $src"
Write-Host "Reinicia tu editor y tus agentes para que tomen los cambios."
