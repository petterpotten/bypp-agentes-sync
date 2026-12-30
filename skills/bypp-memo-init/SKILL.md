---
name: bypp-memo-init
description: Crea la estructura .memoryContext en el proyecto actual (índice, overview, decisiones) y deja enlazadas las instrucciones del proyecto. Usar SOLO cuando el usuario escriba /bypp-memo-init o lo pida explícitamente.
disable-model-invocation: true
---

# /bypp-memo-init — crear la memoria del proyecto

1. Si `.memoryContext/` ya existe, NO lo sobrescribas: si falta `INDEX.md`, créalo listando los archivos existentes (lee solo las primeras líneas de cada uno para describirlos). Luego salta al paso 4.

2. Explora el repo de forma ligera (estructura de carpetas, README, .sln/.csproj, package.json, docker, configs). Usa un subagente si el repo es grande y la herramienta lo permite. No leas todo el código.

3. Crea:
   ```
   .memoryContext/
   ├── INDEX.md            # - ruta — qué contiene — cuándo leerlo
   ├── 01-overview.md      # qué es, para qué sirve, stack, cómo se ejecuta
   ├── 02-arquitectura.md  # componentes, flujo de datos, dependencias externas
   ├── 03-comandos.md      # build, test, run, deploy
   ├── decisions/          # ADR-NNN-*.md
   ├── modules/            # un archivo por módulo cuando haga falta
   └── open-questions.md   # dudas detectadas al explorar
   ```
   Cada archivo con frontmatter `updated:` y `resumen:`, viñetas cortas, solo lo que no es obvio leyendo el código. Marca "(por confirmar)" lo deducido.

4. Instrucciones del proyecto (para que Claude Code y Antigravity lean lo mismo):
   - `AGENTS.md` en la raíz es la fuente de reglas del proyecto. Si no existe, créalo (< 60 líneas): comandos esenciales + el bloque de abajo. Si existe, agrega el bloque solo si falta.
   - `CLAUDE.md` en la raíz: si no existe, créalo con solo la línea `@AGENTS.md`. Si existe y no tiene `@AGENTS.md`, agrégala al inicio y avisa si hay contenido duplicado entre ambos.

   - Si `AGENTS.md` no tiene la sección `## Estándar`, pregunta al usuario: "¿Este proyecto es propio, heredado o con estándar de empresa (¿qué documento?)?" y agrégala:
     ```markdown
     ## Estándar
     modo: propio | heredado | empresa
     estandar: ruta/al/documento.md   (solo empresa)
     ```
     En modo heredado, anota además en `02-arquitectura.md` las convenciones que detectaste (nombres, capas, acceso a datos, manejo de errores) con un archivo de ejemplo de cada una.

   ```markdown
   ## Contexto del proyecto
   El conocimiento del proyecto está en .memoryContext/. Lee primero .memoryContext/INDEX.md
   y abre SOLO los archivos relevantes a la tarea.
   ```

5. Muestra el árbol creado y la lista de "(por confirmar)" para que el usuario los valide.
