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
- **Scripts** que el gestor ejecuta al instalar o actualizar. Si alguno corre migraciones, no uses el comando tal cual: propón uno que no lo ejecute.
- **Compilar y probar**: los comandos de `AGENTS.md` o `.memoryContext/03-comandos.md`. Córrelos una vez antes del primer cambio. Si ya fallan, dilo y pregunta si seguir.

## 3. Aplicar, un grupo a la vez
Solo lo elegido, por paquete o grupo pequeño de paquetes relacionados. Cada versión mayor va sola, con la guía oficial de migración enlazada y una confirmación aparte.

1. Guarda en `bypp-deps-copias/<grupo>/`, dentro de la ruta de git anterior, los manifiestos y lockfiles. Antes de editar un archivo de código por este grupo, guarda también su copia. Anota los archivos nuevos que cree el grupo.
2. Ejecuta el comando y revisa qué cambió. Si cambió algo que no se eligió, dilo.
3. **Migraciones**: nunca ejecutes migraciones de base de datos. Si la actualización trae alguna, avisa cuál y detente.
4. Compila y corre las pruebas.
5. Si pasan, muestra el resultado y pide confirmación. Solo con las pruebas en verde y el sí del usuario borra las copias de ese grupo y sigue con el siguiente. Si no hay pruebas, dilo; las copias se quedan hasta que el usuario decida.

## 4. Si algo falla
Detente, explica la causa y propón cómo revertir. No reviertas sin permiso. Con permiso, revierte solo ese grupo:
1. Restaura desde las copias los manifiestos, los lockfiles y el código que cambió el grupo. No uses `git restore` ni `git checkout`: desharían los grupos anteriores o cambios del usuario.
2. Muestra los archivos nuevos que creó el grupo y pide confirmación antes de borrarlos.
3. Reinstala desde el lockfile restaurado (`composer install`, `npm ci` o equivalente). Restaurar los archivos no basta: `vendor/` y `node_modules/` siguen con las versiones nuevas. Sin lockfile, como en muchos proyectos .NET, ejecuta la restauración (`dotnet restore`) con el manifiesto restaurado.
4. Compila y vuelve a correr las pruebas. Conserva las copias hasta que pasen y el usuario lo confirme.

## 5. Cerrar
1. Repite la auditoría de lo que cambió, con los comandos de `../bypp-deps-info/referencias.md` (solo las secciones necesarias). Envía los mismos datos que ya se aprobaron; si hay paquetes privados o destinos nuevos, pregunta antes.
2. Resume: qué se aplicó, qué se resolvió, qué sigue pendiente y qué no se pudo verificar.
3. Si se aplicó algo, cambia el `estado` del informe a `usado AAAA-MM-DD`. Lo pendiente necesita un informe nuevo: primero el commit y después `/bypp-deps-info`.
4. Sugiere el mensaje de commit. No hagas el commit: lo hace el usuario.
