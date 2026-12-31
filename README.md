# bypp-agentes-sync

Una sola carpeta con tus reglas, estándares y comandos para agentes de código, sincronizada con todos los que uses. Editas un archivo y el cambio llega a todos.

Para Windows 10/11 con Windows PowerShell 5.1 (ya incluido). No necesita permisos de administrador.

## Agentes soportados

| Agente | Reglas globales | Comandos (skills) | Estándares por tecnología |
|---|---|---|---|
| `Claude Code` | `~/.claude/CLAUDE.md` (importa `RULES.md`) | `~/.claude/skills/` (enlace) | `~/.claude/rules/bypp` (enlace) |
| `OpenCode` (y oh-my-opencode) | `~/.config/opencode/AGENTS.md` (copia) | `~/.claude/skills/` (enlace compartido) | los lee desde su ruta |
| `Antigravity` | `~/.gemini/GEMINI.md` (copia) | `~/.gemini/config/skills/` (enlace) | los lee desde su ruta |
| `Copilot` | `~/.copilot/copilot-instructions.md` (copia) | `~/.claude/skills/` (enlace compartido; ver nota) | `~/.copilot/instructions/bypp-*.instructions.md` (copia) |
| `Codex` | `~/.codex/AGENTS.md` (copia; respeta `CODEX_HOME`) | `~/.agents/skills/` (enlace) | los lee desde su ruta |

Los enlaces se actualizan solos. Las copias las regenera `sincronizar.ps1`.

**Notas de Codex**
- Los comandos se invocan con `$` en lugar de `/`: `$bypp-memo`, `$bypp-entorno`.
- Codex no respeta `disable-model-invocation`. Para que no use una skill por su cuenta, cada una trae `agents/openai.yaml` con `allow_implicit_invocation: false` (probado con codex-cli 0.180.0-alpha.5.1). Si agregas una skill que solo deba correr cuando la pidas, incluye ese archivo.
- Si existe `AGENTS.override.md`, Codex lo usa en lugar de `AGENTS.md`. Es tuyo: `sincronizar.ps1` solo avisa.

**Nota de Copilot**
- Copilot CLI lee sus skills personales de `~/.copilot/skills` y `~/.agents/skills`, no de `~/.claude/skills` (probado con la versión 1.0.129). En la CLI solo verás los comandos si también activas Codex, que enlaza `~/.agents/skills`; aparecen una sola vez.
- En VS Code depende del tipo de sesión: las sesiones Local, en desuso, leen `~/.claude/skills` y `~/.agents/skills`, así que con Codex activo podrías ver cada comando dos veces.

## Elegir los agentes

Sin configuración se sincronizan todos los agentes que tengan su carpeta en tu perfil. Para elegirlos, crea `config.local.psd1` (ver [Personalizar](#personalizar)) con la lista `Agentes`, usando los nombres de la tabla:

```powershell
@{
    Agentes = 'Claude Code', 'OpenCode', 'Antigravity', 'Copilot'
}
```

Al quitar un agente de la lista, `sincronizar.ps1` borra solo lo que generó para él: los enlaces a esta carpeta y los archivos con la marca `GENERADO`. Tus archivos no se tocan, y una carpeta de skills compartida se conserva mientras la use otro agente activo.

### Agregar un agente nuevo

Agrega una entrada a la tabla `$agentes` de `sincronizar.ps1`:

```powershell
@{ Nombre  = "MiAgente"
   Carpeta = Join-Path $userHome ".miagente"               # si existe, se considera instalado
   Reglas  = Join-Path $userHome ".miagente\AGENTS.md"
   Formato = "copia"                                       # "import" solo si expande lineas @ruta
   Skills  = Join-Path $userHome ".agents\skills"          # puede compartirse con otro agente
   PorArchivo = $null }                                    # o una ruta, con FormatoPorArchivo "enlace" o "instructions"
```

## Instalación

```powershell
git clone -b production https://github.com/petterpotten/bypp-agentes-sync.git "$env:USERPROFILE\.bypp-agentes-sync"
cd "$env:USERPROFILE\.bypp-agentes-sync"
powershell -ExecutionPolicy Bypass -File .\sincronizar.ps1
powershell -ExecutionPolicy Bypass -File .\activar-auto.ps1
```

- `sincronizar.ps1` conecta los agentes. Si ya tenías archivos propios en esas rutas, los respalda en `~/.bypp-agentes-sync-respaldos/<fecha>/` antes de reemplazarlos. Lo que quieras conservar, pásalo a `RULES.local.md`.
- `activar-auto.ps1` deja un vigilante oculto que arranca con tu sesión y sincroniza cada vez que guardas un `.md` o `config.local.psd1`. Su registro es `vigilar.log`. Para quitarlo: `activar-auto.ps1 -Desactivar`.
- Reinicia tu editor y tus agentes al terminar.

> **Advertencia:** corre `sincronizar.ps1` solo desde `%USERPROFILE%\.bypp-agentes-sync`. Si lo corres desde otra copia de la carpeta, sobrescribe la instalada con esa copia.

Para actualizar, corre `git pull` en la carpeta. Las versiones y sus notas están en [Releases](https://github.com/petterpotten/bypp-agentes-sync/releases).

## Comandos

| Comando | Para qué |
|---|---|
| `/bypp-memo-init` | Crea la memoria del proyecto (`.memoryContext/`) y declara su modo |
| `/bypp-entorno` | Analiza el proyecto y da los comandos para preparar el entorno (`ejecutar` / `guardar`) |
| `/bypp-memo` | Guarda una decisión o un hallazgo en la memoria |
| `/bypp-memo-sync` | Compara la memoria con los commits y propone correcciones |
| `/bypp-deps-info` | Revisa las dependencias (vulnerabilidades, obsoletas, sin soporte) y entrega un informe; no cambia nada |
| `/bypp-deps` | Aplica las actualizaciones que elijas de ese informe, por grupos y con pruebas |

Guía de uso paso a paso: [docs/INICIO.md](docs/INICIO.md).

## Modos de proyecto

Cada proyecto declara su modo en el `AGENTS.md` de la raíz:

```markdown
## Estándar
modo: propio
```

| Modo | Qué hace el agente |
|---|---|
| `propio` | El código nuevo sigue los estándares bypp (`rules/`) |
| `heredado` | Imita las convenciones que ya tiene el proyecto |
| `empresa` | Sigue el documento indicado en `estandar: ruta/al/documento.md`; bypp solo llena los huecos |

Sin declaración, el agente lo trata como heredado y pregunta al primer cambio de código.

## Personalizar

Estos dos archivos son tuyos: están en `.gitignore` y no se suben.

**`RULES.local.md`**: tus reglas personales. Créalo en la raíz de la carpeta y se agrega después de `RULES.md` en todos los agentes.

**`config.local.psd1`**: opciones de la sincronización. Copia `config.local.example.psd1` con ese nombre.

| Opción | Qué hace | Si no está |
|---|---|---|
| `Agentes` | Lista de agentes que se sincronizan (ver [Elegir los agentes](#elegir-los-agentes)) | Todos los instalados |
| `QuitarAtribucionIA` | Con `$true`, Claude Code deja de agregar su atribución en commits y pull requests (clave `attribution` de `~/.claude/settings.json`) | No se toca `settings.json` |

Volver `QuitarAtribucionIA` a `$false` no restaura la atribución: borra la clave `attribution` de `settings.json`.

## Contenido

```
bypp-agentes-sync/
├── RULES.md                   # reglas globales
├── rules/                     # estándares: C#/.NET, Laravel + Vue, MySQL y SQL Server
├── skills/                    # los comandos
├── plantillas/                # esquema base de MySQL que usa rules/mysql.md
├── docs/INICIO.md             # guía de uso
├── extras/limpiar.ps1         # opcional: respalda carpetas de herramientas que ya no usas
├── config.local.example.psd1  # ejemplo de opciones personales
├── sincronizar.ps1            # conecta los agentes
├── vigilar.ps1                # sincroniza al guardar
└── activar-auto.ps1           # activa o desactiva el vigilante
```

La plantilla de MySQL es una referencia: se toman las tablas necesarias y se convierten a migraciones. No la ejecutes sobre la base de un proyecto.

## Desinstalar

1. Quita el vigilante, los enlaces y los archivos generados. Este bloque solo toca lo que creó la herramienta:

```powershell
$src = "$env:USERPROFILE\.bypp-agentes-sync"
powershell -ExecutionPolicy Bypass -File "$src\activar-auto.ps1" -Desactivar

# enlaces: se quita el enlace, no su contenido
foreach ($d in ".claude\skills", ".claude\rules", ".gemini\config\skills", ".agents\skills") {
    Get-ChildItem "$env:USERPROFILE\$d" -ErrorAction SilentlyContinue |
        Where-Object { $_.LinkType -and "$($_.Target)" -like "$src\*" } |
        ForEach-Object { [System.IO.Directory]::Delete($_.FullName) }
}

# archivos generados
foreach ($f in ".claude\CLAUDE.md", ".config\opencode\AGENTS.md", ".gemini\GEMINI.md",
               ".copilot\copilot-instructions.md", ".copilot\instructions\bypp-*.instructions.md", ".codex\AGENTS.md") {
    Get-ChildItem "$env:USERPROFILE\$f" -ErrorAction SilentlyContinue |
        Where-Object { Select-String -LiteralPath $_.FullName -SimpleMatch "GENERADO por sincronizar.ps1", "@~/.bypp-agentes-sync/RULES.md" -Quiet } |
        Remove-Item
}
```

2. Si tenías archivos propios, recupéralos de `~/.bypp-agentes-sync-respaldos/`.
3. Si usaste `QuitarAtribucionIA`, borra la clave `attribution` de `~/.claude/settings.json`.
4. Borra la carpeta `%USERPROFILE%\.bypp-agentes-sync`.

## Licencia

[MIT](LICENSE). Autor: Pedro Potenciano ([petterpotten](https://github.com/petterpotten)).
