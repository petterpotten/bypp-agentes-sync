---
name: bypp-deps-info
description: Revisa las dependencias del proyecto (vulnerabilidades, paquetes obsoletos y versiones sin soporte) y entrega un informe por prioridad, sin instalar ni actualizar nada. Usar cuando el usuario escriba /bypp-deps-info o lo pida.
disable-model-invocation: true
---

# /bypp-deps-info — qué dependencias necesitan atención

Solo revisa. No instala, restaura, actualiza ni modifica nada, tampoco las herramientas de auditoría. Nunca uses `npm audit fix`, `composer update` ni equivalentes. Lo único que escribe es el informe, dentro de `.git`.

1. Detecta los stacks por sus archivos, también en subcarpetas y monorepos. Ignora `vendor`, `node_modules`, `bin` y `obj`.
   - De `referencias.md` (en la carpeta de esta skill) lee la tabla "Detección" y "Reglas comunes"; después, SOLO las secciones de los stacks detectados.
   - Si hay git, revisa `git status --porcelain -- <manifiestos y lockfiles>`. Si hay cambios sin commit, avisa: `/bypp-deps` se detendrá hasta que se resuelvan.

2. Antes de consultar cualquier servicio externo, revisa solo con archivos locales si hay paquetes o repositorios privados:
   - Registros o repositorios propios en `composer.json`, `.npmrc`, `.yarnrc.yml`, `nuget.config`, `pip.conf`, `settings.xml`, `build.gradle*`, `.cargo/config.toml`, `Gemfile`, `GOPRIVATE` o equivalentes, también en la configuración del usuario.
   - En el lockfile: orígenes distintos del registro público, y rutas locales o URLs de git.
   - Nunca muestres tokens ni credenciales de esos archivos.
   - Un paquete privado alojado en el registro público no se distingue así: dilo si algún nombre o scope parece interno.

3. Muestra y espera el sí del usuario:
   - Comandos que vas a ejecutar y carpeta de cada uno.
   - Qué se envía y a dónde: normalmente, nombres y versiones de paquetes al registro o a la base de avisos. Incluye la posible consulta de versiones publicadas (paso 4).
   - Nombres de los paquetes y repositorios privados encontrados, para que decida si se incluyen. Si la herramienta no permite excluirlos, dilo; si no los aprueba, ese stack queda "no verificado".
   Ejecutar `/bypp-deps-info` no cuenta como aprobación.

4. Con el sí, ejecuta solo lo aprobado, en la carpeta de cada proyecto.
   - Un código de salida distinto de 0 puede significar hallazgos: lee la salida para distinguirlos de un error real.
   - Si falta la herramienta, el lockfile, la restauración o la conexión, es "no verificado", nunca "sin problemas".
   - Si la auditoría da el rango afectado, pero no la versión que corrige, consulta las versiones publicadas en el registro oficial ("Versiones publicadas" en `referencias.md`) y busca dos:
     - La primera estable posterior a la actual que quede fuera de los rangos de todos los avisos del paquete.
     - La más reciente compatible, también fuera de esos rangos: la que admiten el manifiesto, los paquetes que la requieren y la versión del lenguaje del proyecto.
     Si no existe alguna de las dos, dilo. Si la consulta falla, "no verificado".
   - Si no hay herramienta del stack, usa `osv-scanner` si está instalado y soporta ese lockfile. Si nada lo cubre, "no verificado" y sugiere la herramienta oficial.

5. Revisa si el lenguaje y el framework principal de cada stack siguen con soporte, en los enlaces oficiales de `referencias.md`, y cita el enlace.
   - Usa la versión que declara el proyecto (manifiesto, lockfile, CI, Dockerfile). Si solo conoces la instalada en esta computadora, dilo.
   - Sin acceso web, o si la página no lo aclara: "no verificado". No respondas de memoria.

6. Entrega un informe corto, con los hallazgos numerados de corrido:
   - **Urgente**: vulnerabilidades altas o críticas y versiones sin soporte.
   - **Planear**: otras vulnerabilidades y paquetes abandonados u obsoletos.
   - **Puede esperar**: versiones nuevas sin riesgo conocido.
   Por hallazgo:
   - Paquete, versión actual y versión que lo corrige (si existe). Si salió del rango, escribe "deducida del rango afectado, no confirmada por el aviso" y muestra las dos versiones del paso 4.
   - Directa o transitiva; producción o desarrollo.
   - Aviso (CVE/GHSA con enlace) y severidad. Si la herramienta no la da, dilo; no la supongas.
   - Si el cambio es mayor. En `0.x`, un cambio de la segunda cifra también lo es.
   - Comando exacto para simularlo y para aplicarlo a mano, y carpeta donde se ejecutan. Si no hay uno seguro, dilo en su lugar. No ejecutes ninguno, tampoco la simulación.
   - Revisa los scripts del proyecto que correrían al actualizar. Si pueden modificar otros archivos o correr migraciones, muestra el comando sin scripts y los pasos necesarios después.
   Agrupa los avisos de un mismo paquete en un solo hallazgo. Cierra con lo no verificado y la acción recomendada.
   No inventes CVE, versiones ni severidades: solo lo que devuelvan las herramientas o las fuentes oficiales.

7. Guarda el informe completo, desde la raíz del repo, en la ruta que devuelva `git rev-parse --git-path bypp-deps-info.md`. Reemplaza el anterior. Empieza así:
   ```
   ---
   fecha: AAAA-MM-DD HH:MM
   rama: <rama, o hash del commit si no hay rama>
   estado: pendiente
   archivos:
     - <hash>  <ruta desde la raíz>
   ---
   ```
   - Lista todos los manifiestos y lockfiles detectados, y los archivos de configuración de versiones de cada sección.
   - El hash es el de `git hash-object --no-filters -- <archivo>`, que no escribe nada.
   - Sin git, no guardes archivo: avisa que el informe solo vale en esta conversación.

8. Comprueba que `git status` quedó igual que al empezar. Si algo cambió, dilo. Termina sugiriendo `/bypp-deps` en una línea, sin ejecutarlo.
