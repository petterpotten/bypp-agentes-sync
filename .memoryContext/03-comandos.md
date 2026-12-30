---
updated: 2026-12-30
resumen: Sincronizar, probar en un perfil simulado y publicar una versión.
---
# Comandos
- Sincronizar: `powershell -ExecutionPolicy Bypass -File .\sincronizar.ps1`

## Probar sin tocar el perfil real
1. Copia el repo a `<carpeta temporal>\.bypp-agentes-sync`.
2. En un proceso aparte, define `$env:USERPROFILE` con esa carpeta temporal, limpia `CODEX_HOME` y corre el script de la copia.
3. Casos mínimos: todos los agentes, solo Claude, activar y desactivar Codex, archivos ajenos intactos y que repetir no cambie nada.

## Publicar una versión
1. Commits en `develop` con Conventional Commits y push.
2. `gh pr create --base production --head develop`
3. Con el check `gitleaks` en verde: `gh pr merge --merge` (sin squash y sin borrar `develop`).
4. Con cada push a `production`, `release.yml` crea el tag, el Release y el zip. Verifica con `gh release view`.
