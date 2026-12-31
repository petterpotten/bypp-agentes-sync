---
name: bypp-memo-sync
description: Revisa si .memoryContext quedó desactualizado respecto al código (cambios en git desde la última actualización de cada archivo) y propone correcciones. Usar cuando el usuario escriba /bypp-memo-sync o lo pida.
disable-model-invocation: true
---

# /bypp-memo-sync — poner al día la memoria del proyecto

1. Si no existe `.memoryContext/INDEX.md`, sugiere `/bypp-memo-init` y detente.

2. Lee `INDEX.md` y, de cada archivo listado, SOLO el frontmatter (`updated:`). No leas los cuerpos todavía.
   - Anota entradas del índice que apuntan a archivos inexistentes y archivos de `.memoryContext/` que no están en el índice.

3. Si el proyecto usa git, toma la fecha `updated` más antigua y revisa qué cambió desde entonces, sin traer diffs completos:
   `git log --since=<fecha> --name-status --format="%h %ad %s" --date=short`
   Agrupa los cambios por área (carpetas, proyectos, configs, scripts, SQL).

4. Cruza cambios contra memoria:
   - `03-comandos.md` ↔ .csproj/.sln, package.json, Dockerfile, scripts de build/deploy, systemd/cron.
   - `02-arquitectura.md` ↔ proyectos o carpetas nuevas/borradas, dependencias externas nuevas.
   - `modules/<x>.md` ↔ cambios en la carpeta de ese módulo.
   - `decisions/` ↔ commits que contradigan una decisión.
   - `open-questions.md` ↔ commits que resuelvan alguna duda.
   Solo para los cruces con señal, abre el archivo de memoria y el diff puntual (`git show <hash> -- <ruta>`).

5. Presenta una lista corta y espera confirmación:
   `archivo de memoria — qué quedó viejo — cambio propuesto`
   Si todo está al día, responde "Memoria al día" y pasa al paso 7.

6. Con el sí del usuario, aplica los cambios igual que `/bypp-memo` (corregir, no duplicar; actualizar `updated:` e `INDEX.md`) y sugiere incluir `.memoryContext/` en el mismo commit que el código, con un mensaje propuesto. No hagas el commit: lo hace el usuario.

7. Al terminar, también si todo estaba al día, sugiere en una línea `/bypp-deps-info` para revisar las dependencias. No lo ejecutes.
