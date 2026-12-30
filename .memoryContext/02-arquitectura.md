---
updated: 2026-12-30
resumen: Flujo de sincronizar.ps1 y vigilar.ps1, y lo que no es obvio.
---
# Arquitectura
- `sincronizar.ps1`: valida la configuración, limpia instalaciones anteriores, conecta los agentes activos y quita lo generado de los inactivos. Si la configuración no es válida, se detiene antes de tocar el perfil.
- `vigilar.ps1`: corre `sincronizar.ps1` al cambiar un `.md` o `config.local.psd1`. No reacciona a los `.ps1`: tras editarlos, corre la sincronización a mano.

## Trampas
- `~/.claude/skills` la comparten Claude Code, OpenCode y Copilot: sus enlaces se conservan mientras quede activo alguno.
- Un agente cuya carpeta solo contiene `skills` no cuenta como instalado: esa carpeta pudo crearla el script para otro agente.
- Un archivo se reconoce como generado por la marca `GENERADO por sincronizar.ps1` o, en `~/.claude/CLAUDE.md`, por ser idéntico al import. Si el usuario lo editó, se conserva y se avisa.
- Cambiar de rama en la carpeta instalada cambia las reglas y skills activas en ese momento.
