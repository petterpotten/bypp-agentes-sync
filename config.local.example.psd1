# Opciones personales. Copia este archivo como config.local.psd1 (no se sube al repo).
# QuitarAtribucionIA: con $true, sincronizar.ps1 configura Claude Code para que no agregue
# su atribucion en commits ni pull requests (clave "attribution" de ~/.claude/settings.json).
# Con $false, o sin config.local.psd1, no se toca settings.json.
@{
    QuitarAtribucionIA = $false
}
