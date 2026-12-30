# sincronizar.ps1 - conecta la carpeta fuente ($src) con:
#   Claude Code, OpenCode (+ oh-my-opencode), Antigravity y GitHub Copilot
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
$utf8     = New-Object System.Text.UTF8Encoding $false   # UTF-8 sin BOM
$backups  = "$src-respaldos\$stamp"   # fuera de las carpetas de las herramientas

function Write-NoBom($path, $text) {
    New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
    [System.IO.File]::WriteAllText($path, $text, $utf8)
}

function Get-BackupPath($path) {
    $rel  = $path.Substring($userHome.Length).TrimStart('\')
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
$header    = "<!-- GENERADO por sincronizar.ps1 desde $srcRef/RULES.md (y RULES.local.md si existe). No edites aqui: edita la fuente y vuelve a correr el script. -->`n"
$generated = $header + $rulesText
$skills    = Get-ChildItem (Join-Path $src "skills") -Directory
$ruleFiles = Get-ChildItem (Join-Path $src "rules") -Filter *.md

# ---------------------------------------------------------------
# 1b) Opciones personales (config.local.psd1, opcional; ver config.local.example.psd1)
#     Va antes que todo lo demas: si un archivo no es valido, el script se detiene sin haber conectado nada.
$config     = @{}
$configPath = Join-Path $src "config.local.psd1"
if (Test-Path $configPath) { $config = Import-PowerShellDataFile $configPath }
if ($config.QuitarAtribucionIA -eq $true) {
    Write-Host "`nClaude Code settings.json (attribution):"
    Set-ClaudeAttribution (Join-Path $userHome ".claude\settings.json")
}

# ---------------------------------------------------------------
# 2) Claude Code  (~/.claude)  - import en vivo
#    Las skills de ~/.claude/skills tambien las leen OpenCode, oh-my-opencode y Copilot.
Write-Host "`nClaude Code (skills compartidas con OpenCode y Copilot):"
$claudeDir  = Join-Path $userHome ".claude"
$claudeStub = "<!-- No edites aqui: las reglas viven en $srcRef/RULES.md -->`n@$srcRef/RULES.md`n"
if ($hasLocal) { $claudeStub += "@$srcRef/RULES.local.md`n" }
$claudeStub += "`nSi alguna linea con @ no se expandio, lee y sigue ese archivo.`n"
Write-Managed (Join-Path $claudeDir "CLAUDE.md") $claudeStub
Remove-OldSkillLinks (Join-Path $claudeDir "skills")
foreach ($s in $skills) { Link-Dir (Join-Path $claudeDir "skills\$($s.Name)") $s.FullName }
foreach ($r in $ruleFiles) {   # copias sueltas de la primera version -> respaldo (evita duplicados)
    $old = Join-Path $claudeDir "rules\$($r.Name)"
    if ((Test-Path $old) -and -not (Is-Link $old)) { Move-ToBackup $old }
}
$oldRules = Join-Path $claudeDir "rules\$oldName"   # enlace con el nombre anterior: cargaria las reglas dos veces
if (Is-Link $oldRules) { [System.IO.Directory]::Delete($oldRules); Write-Host "  Quitado enlace viejo: $oldRules" }
Link-Dir (Join-Path $claudeDir "rules\bypp") (Join-Path $src "rules")

# ---------------------------------------------------------------
# 3) OpenCode + oh-my-opencode  (~/.config/opencode)
#    AGENTS.md global tiene prioridad sobre ~/.claude/CLAUDE.md en OpenCode.
Write-Host "`nOpenCode / oh-my-opencode:"
Write-Managed (Join-Path $userHome ".config\opencode\AGENTS.md") $generated

# ---------------------------------------------------------------
# 4) Antigravity  (~/.gemini)
Write-Host "`nAntigravity:"
Write-Managed (Join-Path $userHome ".gemini\GEMINI.md") $generated
# enlaces de la primera version en ~/.agents/skills: se quitan porque Copilot tambien lee esa carpeta (duplicados)
Remove-OldSkillLinks (Join-Path $userHome ".agents\skills")
Remove-OldSkillLinks (Join-Path $userHome ".gemini\config\skills")
foreach ($s in $skills) {
    Link-Dir (Join-Path $userHome ".gemini\config\skills\$($s.Name)") $s.FullName
}

# ---------------------------------------------------------------
# 5) GitHub Copilot  (~/.copilot)
Write-Host "`nCopilot:"
$copilotDir = Join-Path $userHome ".copilot"
Write-Managed (Join-Path $copilotDir "copilot-instructions.md") $generated
foreach ($r in $ruleFiles) {   # rules/*.md (paths:) -> *.instructions.md (applyTo:)
    $t = [System.IO.File]::ReadAllText($r.FullName)
    if ($t -match '(?s)^---\r?\n(.*?)\r?\n---\r?\n(.*)$') {
        $fm = $matches[1]; $body = $matches[2]
        $globs = [regex]::Matches($fm, '-\s*"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
        $apply = $globs -join ","
        $out = "---`napplyTo: `"$apply`"`n---`n<!-- GENERADO por sincronizar.ps1 desde $srcRef/rules/$($r.Name) -->`n$body"
        Write-Managed (Join-Path $copilotDir "instructions\bypp-$($r.BaseName).instructions.md") $out
    }
}

Get-ChildItem (Join-Path $copilotDir "instructions") -Filter "$oldName-*.instructions.md" -ErrorAction SilentlyContinue | ForEach-Object {
    # nombre anterior: se borra solo si lo genero este script
    if ([System.IO.File]::ReadAllText($_.FullName).Contains("GENERADO por sincronizar.ps1")) {
        Remove-Item $_.FullName -Force
        Write-Host "  Borrado (nombre viejo): $($_.FullName)"
    }
}

Write-Host "`nListo. Fuente unica: $src"
Write-Host "Reinicia VS Code y OpenCode para que tomen los cambios."
