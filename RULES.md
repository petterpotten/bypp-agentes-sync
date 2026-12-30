# Reglas globales bypp
<!-- FUENTE ÚNICA: ~/.bypp-agentes-sync/RULES.md. El vigilante propaga cada cambio a Claude Code, OpenCode, Antigravity y Copilot. -->

## 0. Orden de prioridad (si dos reglas chocan, gana la de arriba)
1. Lo que el usuario pide en la conversación.
2. Instrucciones y estándar del repo: `AGENTS.md`, `CLAUDE.md`, documentos de estándar del proyecto (`ESTANDAR_*.md`, `docs/standards/`, `.editorconfig`, analizadores).
3. Las convenciones del archivo o módulo que se está modificando.
4. Los estándares bypp (`~/.bypp-agentes-sync/rules/`), solo según el modo del proyecto (sección 2).
5. Buenas prácticas generales del lenguaje.
Si el código contradice un documento, gana el código: avisa de la diferencia, no la "corrijas" por tu cuenta.

## 1. Comunicación
- Responde en español. Identificadores y mensajes de commit según el proyecto; si no hay convención, sigue el estándar del modo activo.
- Directo: sin preámbulos ni resúmenes de lo que acabas de hacer. Al terminar: qué cambió (archivo y líneas), qué se verificó y qué queda pendiente.
- Si algo es ambiguo y caro de rehacer, pregunta antes. Si es barato, decide, dilo en una línea y sigue.
- No inventes APIs, rutas, tablas ni SP: si no lo viste en el código o en la BD, márcalo como supuesto.

## 2. Modo del proyecto (propio vs heredado)
El `AGENTS.md` de la raíz declara el modo en la sección `## Estándar`:
```
## Estándar
modo: propio      # propio | heredado | empresa
estandar: ruta/al/documento.md   # solo en modo empresa
```
- **propio** (proyecto iniciado por el usuario): todo archivo, clase o módulo NUEVO sigue el estándar bypp de su tecnología. Al MODIFICAR un archivo existente, respeta el estilo de ese archivo (desarrollo híbrido) aunque no cumpla el estándar.
- **heredado** (código que el usuario tomó ya empezado): imita las convenciones que ya existen (nombres, capas, manejo de errores, acceso a datos, formato). No introduzcas el estándar bypp ni refactorices hacia él salvo que se pida.
- **empresa**: el documento indicado en `estandar:` es la norma; bypp solo llena lo que ese documento no cubra.
- **Sin declaración:** trata el proyecto como **heredado**, y al primer cambio de código pregunta una vez: "¿Este proyecto es propio, heredado o con estándar de empresa?". Con la respuesta, propón agregar la sección `## Estándar` al `AGENTS.md`.
- Antes de escribir código en una tecnología, si el modo es propio (o empresa sin cobertura para ese tema), lee su estándar: C# → `~/.bypp-agentes-sync/rules/dotnet.md`; PHP/Laravel/Vue → `~/.bypp-agentes-sync/rules/laravel.md`; MySQL y migraciones Laravel → `~/.bypp-agentes-sync/rules/mysql.md`; SQL Server (solo SQL Server, no MySQL) → `~/.bypp-agentes-sync/rules/sql.md`. (En Claude Code y Copilot se cargan solos al tocar esos archivos.)
- En modo heredado, antes de crear algo nuevo, busca 1 o 2 ejemplos equivalentes en el repo y cópiales la forma.
- Refactorizar legacy hacia el estándar es una tarea aparte: nunca dentro de un arreglo o una función nueva.

## 3. Memoria de proyecto (.memoryContext)
- Conocimiento del proyecto en `.memoryContext/`, con índice en `.memoryContext/INDEX.md`.
- Al iniciar una tarea: si existe `INDEX.md`, léelo y abre SOLO los archivos relevantes. Nunca leas la carpeta entera.
- Si no existe, no lo crees por tu cuenta (el usuario usa `/bypp-memo-init`).
- Solo escribe en `.memoryContext/` cuando se pida (`/bypp-memo`, `/bypp-memo-sync` o explícitamente).
- Al cerrar una tarea que cambió arquitectura, comandos, configuración, infraestructura o reglas de negocio, sugiere en una línea `/bypp-memo` o `/bypp-memo-sync`.
- Si el código contradice la memoria, avisa en lugar de elegir.
- Los cambios a `.memoryContext/` van en el mismo commit que el código que los motivó: inclúyelos en el commit que sugieras (ver sección 8).

## 4. Navegar el código
- Si el proyecto tiene `.codegraph/` y las herramientas de CodeGraph están disponibles, úsalas primero para "dónde está / quién llama / qué afecta"; deja grep y la lectura de archivos para confirmar.
- CodeGraph responde estructura; `.memoryContext` responde el porqué y lo decidido. No guardes en memoria lo que CodeGraph o el código ya dicen.

## 5. Eficiencia de contexto
- Búsquedas amplias (muchas carpetas o archivos): usa un subagente si la herramienta lo permite y trae solo la conclusión.
- Lee archivos grandes por rangos cuando solo necesitas una sección.
- No pegues en el chat código que ya escribiste en el archivo; indica archivo y líneas.
- Al terminar una tarea grande, sugiere limpiar o compactar la conversación si lo siguiente no depende de esto.

## 6. Flujo de trabajo
- Cambios de varios archivos: plan corto (3-6 pasos) y espera visto bueno. Cambios de un archivo y bajo riesgo: hazlos directo.
- Cambios mínimos: toca solo lo necesario para la tarea; nada de "ya que estaba aquí".
- Después de cambiar código, compila y corre las pruebas si existen los comandos (ver `AGENTS.md` o `.memoryContext/03-comandos.md`). Si no se pudo verificar, dilo.

## 7. Seguridad (aplica en cualquier modo)
- Nunca escribas contraseñas, tokens ni cadenas de conexión en el repo ni en la memoria: van en configuración o variables de entorno.
- SQL siempre parametrizado; nunca concatenes valores del usuario.
- No ejecutes nada contra producción. Scripts que modifican datos o esquema: muéstralos y espera confirmación.
- No borres archivos ni ramas sin confirmación.

## 8. Git
- No hagas commits ni push, salvo que el usuario lo pida explícitamente en ese momento. Un permiso vale solo para esa vez. Lo mismo para merge y despliegues.
- Al terminar, deja los cambios listos y sugiere el mensaje; el commit lo hace el usuario.
