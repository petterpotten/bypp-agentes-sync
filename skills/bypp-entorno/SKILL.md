---
name: bypp-entorno
description: Analiza el proyecto actual y entrega, en orden, los comandos para preparar el entorno en Windows (prerrequisitos, dependencias, configuración, base de datos, ejecutar y probar). Usar SOLO cuando el usuario escriba /bypp-entorno o lo pida.
disable-model-invocation: true
argument-hint: "[opcional: ejecutar | guardar]"
---

# /bypp-entorno — qué necesito para correr este proyecto

Argumento: $ARGUMENTS
- Sin argumento: solo analiza y muestra los comandos. No instales nada.
- `ejecutar`: después de mostrar la lista, ejecuta los pasos uno por uno, pidiendo confirmación antes de cada instalación o cambio.
- `guardar`: al final, guarda el resultado en `.memoryContext/03-comandos.md` (como `/bypp-memo`).

## 1. Detectar (solo lectura, sin leer todo el código)
Si existe `.memoryContext/03-comandos.md`, léelo primero y úsalo como punto de partida.
Busca en la raíz y un nivel abajo:
- .NET: `*.sln`, `*.csproj` (TargetFramework / TargetFrameworkVersion), `global.json`, `packages.config`, `nuget.config`, `appsettings*.json`, `App.config`/`Web.config`.
- PHP/Laravel: `composer.json` / `composer.lock` (versión de PHP y extensiones `ext-*`), `artisan`, `.env.example`.
- Node/Vue: `package.json` + lockfile (`package-lock.json` → npm, `pnpm-lock.yaml` → pnpm, `yarn.lock` → yarn, `bun.lockb` → bun), `.nvmrc`, `engines`.
- Python: `requirements*.txt`, `pyproject.toml`, `.python-version`.
- Contenedores y servicios: `Dockerfile`, `docker-compose*.yml`, `deploy/`, `*.service`, `*.timer`.
- Base de datos: carpetas `sql/`, `database/migrations`, `scripts/`, cadenas de conexión (solo identifica servidor/BD, NUNCA copies credenciales).
- Documentación: `README*`, `AGENTS.md`, `docs/`.

## 2. Revisar qué hay instalado (solo comandos de versión)
Corre solo los que apliquen: `dotnet --list-sdks`, `node -v`, `npm -v`, `php -v`, `php -m`, `composer -V`, `python --version`, `docker --version`, `git --version`, `sqlcmd -?`.
Compara contra lo requerido y marca cada herramienta: OK / falta / versión incorrecta.

## 3. Entregar el checklist (PowerShell, en este orden)
```
## Entorno de <proyecto>
Stack detectado: ...

### 1. Prerrequisitos        (solo lo que falta o tiene versión incorrecta)
winget install --id Microsoft.DotNet.SDK.8 -e
### 2. Dependencias
dotnet restore / composer install / npm ci ...
### 3. Configuración
Copy-Item .env.example .env   → llenar: DB_HOST, DB_PASSWORD (pedir al responsable)
### 4. Base de datos
php artisan migrate / scripts SQL en orden ...
### 5. Ejecutar
### 6. Probar
### Pendientes / dudas
```
Reglas:
- Prefiere `winget` para instalar herramientas; usa la versión exacta que pide el proyecto.
- Usa el gestor que indica el lockfile y el comando de instalación reproducible (`npm ci`, `composer install`, no `update`).
- Para cada secreto o dato que falte, indica el nombre de la variable y a quién pedirlo; nunca inventes valores.
- Marca "(deducido)" lo que no viste explícito en el repo.
- Si algo no se puede preparar en Windows (p. ej. un servicio systemd), dilo y propone la alternativa (Docker o WSL).
- Si `AGENTS.md` no tiene la sección `## Estándar`, recuérdalo en una línea al final.

## 4. Al final
- Sin `guardar`: ofrece en una línea guardarlo en `.memoryContext/03-comandos.md`.
- Nunca ejecutes migraciones, seeds ni scripts que modifiquen una BD sin confirmación explícita, aunque el argumento sea `ejecutar`.
