# Opciones personales. Copia este archivo como config.local.psd1 (no se sube al repo).
@{
    # Agentes: cuales sincronizar. Sin esta lista se sincronizan todos los que tengas instalados.
    # Al quitar uno de la lista, sincronizar.ps1 borra solo lo que genero para el.
    # Disponibles: 'Claude Code', 'OpenCode', 'Antigravity', 'Copilot', 'Codex'
    # Agentes = 'Claude Code', 'OpenCode', 'Antigravity', 'Copilot', 'Codex'

    # QuitarAtribucionIA: con $true, sincronizar.ps1 configura Claude Code para que no agregue
    # su atribucion en commits ni pull requests (clave "attribution" de ~/.claude/settings.json).
    # Con $false, o sin config.local.psd1, no se toca settings.json.
    QuitarAtribucionIA = $false
}
