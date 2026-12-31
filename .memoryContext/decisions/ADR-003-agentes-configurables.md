---
updated: 2026-12-30
resumen: Tabla de agentes, lista Agentes y particularidades de Codex y Copilot.
---
# ADR-003: agentes configurables
- Cada agente es una entrada de `$agentes` en `sincronizar.ps1`; agregar uno no requiere bloques nuevos.
- `Agentes` en `config.local.psd1` elige cuáles; sin la lista, los instalados. Un nombre desconocido detiene el script.
- Al desactivar un agente se quita solo lo generado para él.

## Codex (probado con codex-cli 0.180.0-alpha.5.1)
- Lee `~/.codex/AGENTS.md` (o `CODEX_HOME`) y sigue los enlaces de skills. `AGENTS.override.md` tiene prioridad y no se toca.
- Las skills se invocan con `$nombre`.
- No respeta `disable-model-invocation`. Sí respeta `agents/openai.yaml` con `policy.allow_implicit_invocation: false`: toda skill con `disable-model-invocation` lleva también ese archivo. Los demás agentes lo ignoran.

## Copilot (probado con Copilot CLI 1.0.129)
- La CLI lee `~/.copilot/skills` y `~/.agents/skills`, no `~/.claude/skills`. Con enlaces en `~/.claude/skills` y `~/.agents/skills` muestra cada skill una vez.
- En VS Code no se probó; según su documentación, las sesiones Local (en desuso) leen `~/.claude/skills` y `~/.agents/skills`.
- Por eso `~/.agents/skills` se enlaza solo con Codex activo.
- Descartado por ahora (2026-12-30): enlazar también `~/.copilot/skills`. Porqué: el mantenedor no usa Copilot CLI; se retoma si la instala.
