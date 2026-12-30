---
paths:
  - "**/*.php"
  - "**/*.vue"
  - "routes/**"
  - "resources/js/**"
  - "config/**"
---

# Laravel + Vue.js — estándar bypp (arquitectura limpia)

> Aplica completo a código NUEVO en proyectos `modo: propio`. En `modo: heredado` aplica solo la sección "Siempre".
> En archivos, controladores o flujos que ya existen se conservan sus convenciones originales (Eloquent en el controlador, variables sin `$_`, etc.).
> Migrar legacy a esta arquitectura es una tarea aparte.

## Siempre (cualquier modo)
- Respeta la versión de PHP, Laravel y Vue del `composer.json` / `package.json`.
- Nunca SQL concatenado; Query Builder, Eloquent o bindings.
- Ninguna ruta protegida sin su middleware.
- Configuración vía `config/` y `.env`; nunca leas `env()` fuera de `config/`.
- Después de cambios: `php artisan test` si hay pruebas y `npm run build` si tocaste frontend.

## 1. Estilo y nomenclatura
- PHP: PSR-12 estricto.
- Propiedades privadas/protegidas: `$_camelCase` (`$_variablePrivada`).
- Variables locales y parámetros: `camelCase`.
- Clases `PascalCase` (`InventarioController`, `ArticulosDataAccess`); métodos `camelCase` (`calcularTotalNeto()`).
- Constantes `UPPER_CASE` (`ESTADO_ACTIVO`).

## 2. Documentación
- PHPDoc (`/** ... */`) en cada clase, controlador y método público, con `@param` y `@return`.
- Comentarios claros en lógica compleja; nada de comentarios obvios.

## 3. Capas
Flujo: `routes → Middleware → FormRequest → Controllers → Services → DataAccess`.
- `app/Http/Middleware/`: primera barrera obligatoria (autenticación, tokens, permisos, headers) antes del controlador.
- `routes/web.php` (vistas y formularios) y `routes/api.php` (API REST para Vue): enrutan y aplican middlewares.
- `app/Http/Requests/`: validación de formato de la entrada (FormRequest).
- `app/Http/Controllers/`: delgados. Reciben la petición ya validada, llaman al Service y devuelven la respuesta (vista, JSON o recurso). Sin reglas de negocio ni consultas.
- `app/Services/`: reglas de negocio, cálculos, transacciones (`DB::transaction`) y orquestación. Reutilizables desde controladores, comandos Artisan, jobs y listeners.
- `app/DataAccess/`: única capa que habla con la BD (Query Builder, SQL, Eloquent para consultas), sin lógica de negocio.
- `app/Models/` y `app/DTOs/`: modelos Eloquent y objetos de transferencia entre capas.
- `app/Helpers/` o `app/Support/`: utilidades globales (formato, validadores, excepciones internas).
- Vue (`resources/js/`): los componentes muestran y capturan; las llamadas HTTP van en un módulo de API aparte (`resources/js/api/`), no sueltas dentro de los componentes.

Interfaces solo en las fronteras:
- `XxxDataAccessInterface`: siempre, enlazada en un ServiceProvider (`$this->app->bind(...)`).
- `XxxServiceInterface`: cuando el Service tenga más de un consumidor o quieras simularlo en pruebas.
- Models, DTOs y Helpers sin interfaz.
- Dependencias por constructor; el Service Container las resuelve. Nada de `new` de un Service o DataAccess dentro de otra capa.

## 4. Prácticas
- Entornos con `app()->environment('local' | 'staging' | 'production')`.
- Transacciones con closure en el Service: `DB::transaction(function () { ... })`.
- Factoriza al máximo sin sacrificar legibilidad.
