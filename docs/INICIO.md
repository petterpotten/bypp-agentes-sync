# Instructivo: cómo empezar a trabajar en un proyecto

## A. Proyecto que abro por primera vez
1. Abre la carpeta del proyecto en VS Code y abre tu agente (Claude Code, OpenCode, Antigravity, Copilot o Codex). En Codex, los comandos se escriben con `$` en lugar de `/`: `$bypp-memo-init`.
2. `/bypp-memo-init` → crea `.memoryContext/`, enlaza `AGENTS.md`/`CLAUDE.md` y te pregunta el **modo**:
   - **propio**: lo inicié yo → código nuevo con mi estándar.
   - **heredado**: ya venía empezado → el agente imita lo que existe.
   - **empresa**: tiene su propio estándar → indico el documento (por ejemplo, `ESTANDAR_EMPRESA.md`).
3. Revisa la lista de "(por confirmar)" que te muestra y corrígela.
4. `/bypp-entorno` → te dice qué instalar y en qué orden. Ejecuta los pasos (o `/bypp-entorno ejecutar` para que lo haga pidiendo permiso). Al final, `/bypp-entorno guardar`.
5. Commit de `AGENTS.md`, `CLAUDE.md` y `.memoryContext/`.

## B. Día a día (proyecto que ya tiene .memoryContext)
1. Abre el proyecto y una conversación **nueva** para cada tarea.
2. Pide la tarea directo. El agente lee solo, en este orden: tus reglas globales → `AGENTS.md` → `.memoryContext/INDEX.md` → solo los archivos relevantes.
3. Si llevas días sin tocarlo o hubo commits de otros: `/bypp-memo-sync` antes de empezar.
4. ¿Otra PC o el proyecto no corre? `/bypp-entorno`.

## C. Mientras trabajas
- Tareas grandes: pide plan primero; el agente espera tu visto bueno.
- Cambias de tema → `/clear`. Conversación larga pero mismo tema → `/compact conserva solo lo de X`.
- `/context` para ver qué está ocupando el contexto.

## D. Al terminar una tarea
1. ¿Se decidió algo (arquitectura, regla de negocio, comando, infraestructura)? → `/bypp-memo` (o `/bypp-memo lo que quiero guardar`).
2. Commit del código **junto con** los cambios de `.memoryContext/`.

## E. Comandos
| Comando | Para qué |
|---|---|
| `/bypp-memo-init` | Crear la memoria del proyecto y declarar el modo |
| `/bypp-entorno` | Analizar el proyecto y dar los comandos para preparar el entorno (`ejecutar` / `guardar`) |
| `/bypp-memo` | Guardar una decisión o hallazgo |
| `/bypp-memo-sync` | Detectar memoria desactualizada contra los commits |
| `/bypp-deps-info` | Revisar vulnerabilidades, paquetes obsoletos y versiones sin soporte, sin cambiar nada |
| `/bypp-deps` | Aplicar las actualizaciones que elija del informe de `/bypp-deps-info` |

## F. Mis reglas globales
- Se editan solo en `%USERPROFILE%\.bypp-agentes-sync\` (`RULES.md`, `rules\`, `skills\`). Lo personal va en `RULES.local.md`, que no se sube al repo.
- Al guardar, el vigilante las propaga a todos los agentes.
- Log del vigilante: `%USERPROFILE%\.bypp-agentes-sync\vigilar.log`.
- Nunca corras `sincronizar.ps1` desde otra copia de la carpeta: sobrescribe la fuente.
