# bypp-agentes-sync

Reglas, estándares y skills para agentes de código, sincronizados desde una sola carpeta. Repo público: nada personal ni de empresas en los archivos que se suben.

## Estándar
modo: propio

## Contexto del proyecto
El conocimiento del proyecto está en .memoryContext/. Lee primero .memoryContext/INDEX.md
y abre SOLO los archivos relevantes a la tarea.

## Comandos esenciales
- Sincronizar: `powershell -ExecutionPolicy Bypass -File .\sincronizar.ps1`
- Vigilante: `powershell -ExecutionPolicy Bypass -File .\activar-auto.ps1` (`-Desactivar` para quitarlo)

## Reglas de este repo
- Trabaja en `develop`. A `production` solo se llega por PR con merge normal (sin squash).
- Commits en español con Conventional Commits: el tipo decide la versión.
- Los `.ps1` son para Windows PowerShell 5.1 y van en ASCII (sin acentos).
- Prueba los cambios de `sincronizar.ps1` en un perfil simulado antes de tocar el real (ver .memoryContext/03-comandos.md).
