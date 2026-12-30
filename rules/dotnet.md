---
paths:
  - "**/*.cs"
  - "**/*.csproj"
  - "**/*.sln"
  - "**/*.config"
---

# C# / .NET — estándar bypp

> Aplica completo a código NUEVO en proyectos `modo: propio`. En `modo: heredado` aplica solo la sección "Siempre".
> En `modo: empresa`, el estándar del repo manda y esto solo llena huecos.

## Siempre (cualquier modo)
- Respeta el framework objetivo del `.csproj` (`TargetFrameworkVersion` / `TargetFramework`) y `LangVersion` antes de usar cualquier API o sintaxis. Ej.: en .NET Framework 4.0 no existe `Task.Run` y `async/await` no compila sin paquetes extra.
- SQL siempre parametrizado; conexiones y comandos dentro de `using`.
- Secretos y cadenas de conexión desde configuración, nunca en código.
- No cambies el manejo de errores, la forma de abrir conexiones ni la estructura de carpetas de un módulo existente.
- Después de cambios: `dotnet build` (o MSBuild en .NET Framework) y `dotnet test` si hay pruebas.

## 1. Nomenclatura
- Campos privados/protegidos: `_camelCase` (`_repositorio`).
- Variables locales y parámetros: `camelCase`.
- Constantes: `UPPER_SNAKE` (`TIMEOUT_SEGUNDOS`).
- Propiedades, métodos y clases: `PascalCase`. Interfaces: `I` + PascalCase.
- Enums en singular; con valor explícito si se guardan o transportan.
- Nombres completos en español de negocio, sin abreviaturas (`FechaInicialPeriodoActual`, no `FIni`). Se permiten siglas de negocio consolidadas (IEPS, RFC, SKU) y prefijos de controles de UI en minúscula (`btn`, `cmb`, `dgv`, `dtp`, `txt`).

## 2. Documentación
- `/// <summary>` obligatorio en clases, métodos y propiedades públicas e internas nuevas, con `<param>` y `<returns>` cuando aplique.
- Comentarios del porqué en lógica compleja; nada de comentarios que repiten el código.
- `#region` para agrupar lógica relacionada.

## 3. Orden de miembros
Constantes → campos privados → constructores → propiedades → eventos → métodos públicos → métodos privados.
Excepción: la implementación de una interfaz (p. ej. `IXxxView`) va completa en su propio `#region`, después de los métodos públicos.

## 4. Arquitectura y carpetas
Flujo: `Views → Controllers → Services → DataAccess`. Cada capa solo conoce a la de abajo.
- `Views`: formularios o UI (WinForms, WPF). Muestran y capturan; no deciden nada. Sus handlers solo llaman al Controller.
- `Controllers`: reciben la entrada (de la vista, un endpoint, un comando de CLI o un job), validan formato, llaman al Service y devuelven o pintan el resultado. Sin reglas de negocio ni acceso a BD.
- `Services`: reglas de negocio, validaciones de negocio, cálculos, transacciones y traducción de errores de BD a mensajes de negocio. Es la capa reutilizable: la misma regla sirve para UI, API, CLI o job.
- `DataAccess`: única capa que habla con la BD (SQL, EF, SP). Ejecuta y mapea; sin lógica de negocio.
- `Models` / `Dtos`: entidades y objetos de transferencia entre capas.
- `Utilities`: funciones transversales (formato, validadores, excepciones propias).
- `Config` / `Configuration`: arranque, appsettings, registro de servicios, connection factory.

Interfaces solo en las fronteras:
- `IXxxDataAccess`: siempre (cambiar de BD o probar sin ella).
- `IXxxService`: cuando lo consume un Controller, un job u otro Service.
- `IXxxView`: solo en WinForms (patrón MVP: el Controller habla con la vista por su interfaz).
- Models, Dtos y Utilities sin interfaz. No crees una interfaz para algo que nunca tendrá otra implementación ni se va a simular en pruebas.
- Dependencias por constructor (contenedor de DI en .NET moderno; a mano en .NET Framework). Nada de `new` de un Service o DataAccess dentro de otra capa.

Proyectos chicos (script, CLI de una sola tarea): basta `Services` + `DataAccess`; no fuerces capas vacías.
- Antes de crear una utilidad o componente nuevo, busca si ya existe uno genérico en el proyecto y úsalo o extiéndelo; crea uno propio solo si el existente no es viable (rompería su contrato, dependencia imposible o problema de rendimiento demostrado), y anótalo como candidato a genérico.

## 5. Prácticas
- Entornos con `#if DEBUG` / `RELEASE` / `STAGE` (o configuración equivalente).
- Transacciones cuando una operación toca varias tablas.
- Factoriza la duplicación cuando siga siendo legible.
- Reflexión solo cuando el dinamismo lo justifique y quede documentado el porqué.
- En UI de escritorio: nunca abras diálogos ni toques controles desde un hilo de fondo.
