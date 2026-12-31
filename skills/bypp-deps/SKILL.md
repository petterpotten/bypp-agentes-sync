---
name: bypp-deps
description: Aplica las actualizaciones de dependencias que el usuario elija del informe de /bypp-deps-info, por grupos pequeños y con pruebas. Usar SOLO cuando el usuario escriba /bypp-deps o lo pida explícitamente.
disable-model-invocation: true
---

# /bypp-deps — aplicar las actualizaciones elegidas

Ejecutar `/bypp-deps` no aprueba ninguna actualización. No hagas commit ni push.

## 1. Validar el informe (solo lectura)
Desde la raíz del repo, busca el archivo que devuelva `git rev-parse --git-path bypp-deps-info.md`.
Detente, di el motivo y pide correr `/bypp-deps-info` si:
- No hay git o no existe el informe.
- Tiene más de 7 días.
- Su `estado` no es `pendiente`.
- Es de otra rama.
- Algún manifiesto o lockfile cambió, falta o es nuevo. Compara con `git hash-object --no-filters -- <archivo>`.

No ejecutes `/bypp-deps-info` por tu cuenta ni sustituyas el informe con una revisión propia.

Detente y avisa también si:
- `git status --porcelain -- <manifiestos y lockfiles>` muestra cambios sin commit.
- Quedaron copias de una ejecución anterior en `git rev-parse --git-path bypp-deps-copias`: di qué contienen y pregunta qué hacer.

## 2. Elegir
Muestra los hallazgos y pregunta cuáles aplicar. Espera la respuesta:
`número — paquete — versión actual -> nueva — riesgo — comando`

Antes de aplicar, revisa y avisa:
- **Pruebas**: qué base de datos usan (`phpunit.xml`, `.env.testing`, `appsettings.*.json`, variables de entorno, configuración en caché). Nunca las corras contra una base real; si no está claro cuál usan, pregunta.
- **Scripts** que el gestor ejecuta al instalar o actualizar (`scripts` de `composer.json` o `package.json`, targets de MSBuild). Di qué hace cada uno. Si alguno puede modificar otros archivos o correr migraciones, propón el comando sin scripts (`--no-scripts` en Composer, `--ignore-scripts` en npm) y la lista de pasos necesarios después, uno por uno. Los que corran migraciones no se incluyen.
- **Línea base**: compila y corre las pruebas antes del primer cambio, con los comandos de `AGENTS.md` o `.memoryContext/03-comandos.md`, y anota el resultado. Si algo ya falla, dilo y pregunta si seguir. Si no hay pruebas, dilo también.

## 3. Aplicar, un grupo a la vez
Solo lo elegido, por paquete o grupo pequeño de paquetes relacionados. Cada versión mayor va sola, con la guía oficial de migración enlazada y una confirmación aparte.

1. **Simula** con lo que indica la sección del stack en `../bypp-deps-info/referencias.md` y muestra todos los paquetes que cambiarían: `paquete — versión actual -> nueva — elegido o no`.
   - Si aparece uno que el usuario no eligió, detente, explica por qué entra y pregunta.
   - Si el elegido no aparece o no llega a la versión esperada, no se resolvió, aunque el comando termine sin error.
   - Si la herramienta no permite simular, dilo antes de aplicar y pide confirmación.
2. Guarda en `bypp-deps-copias/<grupo>/`, dentro de la ruta de git anterior, los manifiestos y lockfiles. Antes de editar un archivo de código por este grupo, guarda también su copia. Anota los archivos nuevos que cree el grupo.
3. Ejecuta el comando y compara el resultado con la simulación. Si cambió algo que no se mostró, detente y pregunta. Si se usó sin scripts, ejecuta los pasos posteriores aprobados.
   - Comprueba que la versión instalada coincide con la del lockfile. Si no coincide, detente antes de probar: las pruebas de ese grupo no cuentan. Explica la diferencia y propón reinstalar desde el lockfile (`npm ci` o equivalente). Hazlo solo con permiso del usuario y vuelve a comprobar antes de seguir.
4. **Migraciones**: nunca ejecutes migraciones de base de datos. Si la actualización trae alguna, avisa cuál y detente.
5. Compila y corre las pruebas. Compara con la línea base: un fallo nuevo es un fallo del grupo.
6. Si pasan, muestra el resultado y pide confirmación. Solo con las pruebas en verde y el sí del usuario borra las copias de ese grupo y sigue con el siguiente. Si no hay pruebas, dilo; las copias se quedan hasta que el usuario decida.

## 4. Si algo falla
Detente, explica la causa y propón cómo revertir. No reviertas sin permiso. Con permiso, revierte solo ese grupo:
1. Restaura desde las copias los manifiestos, los lockfiles y el código que cambió el grupo. No uses `git restore` ni `git checkout`: desharían los grupos anteriores o cambios del usuario.
2. Muestra los archivos nuevos que creó el grupo y pide confirmación antes de borrarlos.
3. Reinstala desde el lockfile restaurado (`composer install`, `npm ci` o equivalente). Restaurar los archivos no basta: `vendor/` y `node_modules/` siguen con las versiones nuevas. Sin lockfile, como en muchos proyectos .NET, ejecuta la restauración (`dotnet restore`) con el manifiesto restaurado. Si el grupo se aplicó sin scripts, reinstala también sin scripts y repite los pasos posteriores.
4. Comprueba que las versiones instaladas son las anteriores. Compila y vuelve a correr las pruebas. Conserva las copias hasta que pasen y el usuario lo confirme.

## 5. Cerrar
1. Repite la auditoría de lo que cambió, con los comandos de `../bypp-deps-info/referencias.md` (solo las secciones necesarias). Envía los mismos datos que ya se aprobaron; si hay paquetes privados o destinos nuevos, pregunta antes.
2. Resume: qué se aplicó, qué se resolvió, qué sigue pendiente y qué no se pudo verificar.
3. Si se aplicó algo, cambia el `estado` del informe a `usado AAAA-MM-DD`. Lo pendiente necesita un informe nuevo: primero el commit y después `/bypp-deps-info`.
4. Sugiere el mensaje de commit. No hagas el commit: lo hace el usuario.
