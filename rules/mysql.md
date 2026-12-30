---
paths:
  - "database/**"
  - "app/Models/**"
  - "app/DataAccess/**"
---

# MySQL + migraciones Laravel — estándar bypp

> Base: `~/.bypp-agentes-sync/plantillas/plantilla_base_mysql.sql`. Es el punto de partida; en cada proyecto se pueden proponer alternativas (sección 10).
> "Siempre" y "Cambiar sin romper" aplican en cualquier modo. Lo demás, a tablas NUEVAS en proyectos `modo: propio`, o cuando el `AGENTS.md` del repo adopte este archivo.
> Solo para MySQL/MariaDB. SQL Server (un ERP u otro sistema externo) se rige por `sql.md`: sus tablas NUNCA se crean ni modifican con migraciones de Laravel.

## Siempre
- El esquema cambia solo con migraciones; nunca a mano en Workbench. Un `.sql` del esquema es documentación: si no coincide, mandan las migraciones.
- Antes de crear o tocar una tabla, lee sus migraciones, su modelo y quién la referencia (sección 8). No supongas columnas.
- `migrate:fresh`, `migrate:refresh`, `migrate:reset`, `migrate:rollback` y `db:wipe` requieren confirmación explícita del usuario. Nunca en producción.
- Antes de migrar, confirma la conexión: `php artisan config:show database.default`.

## Cómo usar la plantilla
- Al diseñar una tabla nueva, busca su equivalente en la plantilla (`CREATE TABLE `nombre``) y lee solo ese módulo, no el archivo completo.
- Copia únicamente las tablas que el proyecto necesita, con sus dependencias, y quita o agrega columnas según el negocio. No la copies entera.
- Conviértelas a migraciones. Nunca ejecutes el `.sql` sobre la base de un proyecto.
- Si el proyecto ya tiene una tabla para ese concepto, manda la del proyecto.
- Si la plantilla y este archivo se contradicen, manda este archivo; avisa de la diferencia.

## 1. Antes de crear una tabla: reutilizar
1. Busca en `database/migrations/` y `app/Models/` si el concepto ya existe, aunque tenga otro nombre.
2. ¿Existe? Referéncialo con FK. No copies nombre, RFC ni descripción a otra tabla.
3. ¿Le falta un dato? Agrega una columna al catálogo, no un catálogo paralelo.
4. ¿El dato vive en otro sistema (un ERP u otro sistema externo)? No lo dupliques: guarda su clave como valor, sin FK, y consúltalo.
5. Excepción: en documentos sí se copia el valor histórico (precio, costo, porcentaje de impuesto), porque el catálogo cambia y el documento no debe cambiar.

## 2. Nombres
- Todo en español, `snake_case`, sin acentos ni ñ. Excepción: tablas y columnas propias de Laravel.
- Tablas en plural: `proveedores`, `articulos`, `ventas`. Detalle: `{cabecera}_detalle`. Relación N:M: `articulos_proveedores`, `usuarios_sucursales`.
- Llave primaria: `id`. Llave foránea: `{singular}_id` (`proveedor_id`).
- Dos FK a la misma tabla se distinguen por rol: `almacen_origen_id`, `almacen_destino_id`.
- FK a `users`: `{accion}_usuario_id` si es quien hizo algo (`creado_usuario_id`, `autorizado_usuario_id`); `user_id` si la fila pertenece a ese usuario.
- Clave de negocio distinta del `id`: `clave_{entidad}` o `folio`, siempre con UNIQUE.
- Restricciones: `fk_{tabla}_{referencia}`, `uk_{tabla}_{columnas}`, `idx_{tabla}_{columnas}`. MySQL admite 64 caracteres: abrevia si hace falta.
- Modelo en singular con `$table` explícito (`Proveedor` → `proveedores`): el plural automático de Laravel es en inglés.

## 3. Tipos
| Dato | Tipo |
|---|---|
| Llaves | `BIGINT UNSIGNED` (`id()`, `foreignId()`) |
| Importes | `DECIMAL(12,2)` |
| Costo o precio unitario que resulta de una división | `DECIMAL(18,4)` |
| Porcentajes | `DECIMAL(5,2)` |
| Cantidades en piezas | `INT` |
| Fecha y hora de negocio | `DATETIME` |
| Fecha sin hora | `DATE` |
| RFC | `VARCHAR(13)` |
| UUID (CFDI) | `CHAR(36)` con UNIQUE, además del `id` |
| Sí / no | `BOOLEAN` con default |
| Archivos | ruta y nombre original en `VARCHAR`; el archivo va en `storage` |

- Nunca `FLOAT` ni `DOUBLE` para dinero.
- InnoDB, `utf8mb4`, `utf8mb4_unicode_ci`.
- `NOT NULL` por defecto. Usa `NULL` solo si la ausencia significa algo y explícalo en el comentario (`NULL = servicio sin inventario`).
- Comentario (`->comment()`) en cada tabla y en cada columna que no sea obvia: valores posibles, unidad o regla de cálculo.

## 4. Columnas comunes
- **Catálogos:** los propios del negocio llevan `estatus` (1 = activo, 0 = inactivo), `creado_usuario_id`, `modificado_usuario_id`, `timestamps()`, `softDeletes()`.
- **Documentos:** `folio` o identificador único, fecha de negocio, `estatus` de flujo, totales, `observaciones`, `creado_usuario_id`, `timestamps()`, `softDeletes()`.
- `estatus = 0` significa "ya no se usa en capturas nuevas"; `deleted_at` significa "se eliminó". No los mezcles.
- Al desactivar un catálogo, los documentos existentes lo siguen mostrando.

## 5. Patrones de tabla
- **Catálogo:** datos maestros que se reutilizan. No guarda totales ni movimientos.
- **Cabecera + detalle:** `ventas` + `ventas_detalle`. El detalle guarda cantidad, valores históricos e importe; la cabecera guarda los totales. Se escriben juntos en una transacción.
- **N:M con datos propios:** tabla con `id`, sus dos FK, UNIQUE compuesto y sus columnas (`articulos_proveedores` guarda la clave y el costo por proveedor).
- **Historial:** `movimientos_inventario` guarda valor anterior, cambio, valor nuevo, usuario y documento origen. Solo se inserta: sin `updated_at` ni `deleted_at`; un error se corrige con otro movimiento.
- **Documentos:** se cancelan con `estatus`; el soft delete es solo para capturas erróneas que no afectaron nada.
- **Datos calculables** (saldo de un cliente, sucursal de un almacén): no se guardan, salvo problema de rendimiento demostrado.
- **Folios:** contador por sucursal y tipo. Se incrementa dentro de la transacción con `lockForUpdate()`; nunca con `MAX(folio) + 1`.
- **ENUM o catálogo:** ENUM si los valores son pocos y el código depende de ellos (`pendiente`, `aplicado`). Tabla catálogo si el usuario los administra o llevan más datos (`categorias`, `zonas_fiscales`).

## 6. Relaciones
Toda FK real lleva restricción en la base, no solo en Eloquent. Siempre `cascadeOnUpdate()`; al borrar:

| Caso | ON DELETE |
|---|---|
| Documento o catálogo → catálogo (`compras` → `proveedores`) | `RESTRICT` |
| Detalle → su cabecera; acceso N:M → sus dos lados | `CASCADE` |
| Dinero o historial → documento (`cobros` → `ventas`) | `RESTRICT` |
| Usuario opcional (`modificado_usuario_id`) | `SET NULL`, columna nullable |
| Usuario obligatorio (`creado_usuario_id`) | `RESTRICT` |

- El soft delete **no dispara** el `CASCADE` de MySQL: si eliminas una cabecera con soft delete, elimina también su detalle en la misma transacción.
- Define ambos lados en los modelos (`belongsTo` / `hasMany`) con la FK explícita si no sigue la convención de Laravel.
- Evita N+1: carga relaciones con `with()`.

## 7. Índices y UNIQUE
- No agregues índice a una columna que ya es UNIQUE, a una FK (InnoDB ya lo exige y lo crea) ni a la primera columna de un índice compuesto existente.
- Indexa según consultas reales (filtros, orden). Un `estatus` solo casi nunca ayuda; combínalo: (`estatus`, `fecha_venta`).
- **UNIQUE con NULL:** MySQL permite varios NULL. `UNIQUE(sucursal_id, tipo_folio)` no impide dos contadores globales con `sucursal_id` NULL. Usa una columna generada, como en `folios`: `$table->unsignedBigInteger('sucursal_unica')->virtualAs('COALESCE(sucursal_id, 0)')`, y ponla en el UNIQUE.
- **UNIQUE con soft delete:** el registro eliminado sigue ocupando la clave. Al dar de alta, busca con `withTrashed()` y ofrece restaurarlo.

## 8. Cambiar sin romper
Antes de proponer una migración sobre una tabla existente, revisa quién depende de ella:
```sql
SELECT k.TABLE_NAME, k.COLUMN_NAME, k.CONSTRAINT_NAME, r.DELETE_RULE
FROM information_schema.KEY_COLUMN_USAGE k
JOIN information_schema.REFERENTIAL_CONSTRAINTS r
  USING (CONSTRAINT_SCHEMA, CONSTRAINT_NAME, TABLE_NAME)
WHERE k.REFERENCED_TABLE_SCHEMA = DATABASE()
  AND k.REFERENCED_TABLE_NAME = 'proveedores';
```
Busca también la tabla y la columna en modelos, FormRequests, DataAccess, seeders, factories, pruebas y Vue. Presenta el impacto antes de escribir: tablas, código y datos afectados, y cómo se revierte.

- Una migración que ya se subió o corrió en otro equipo **no se edita**: se crea otra.
- Dos tablas que se referencian entre sí (`users` y `sucursales`): crea ambas y agrega la segunda FK en otra migración.
- Orden de creación: catálogos sin dependencias → catálogos con FK → cabeceras → detalles → historial.
- Una migración por tabla o cambio, con `down()` que la revierta. MySQL no revierte DDL: si falla a la mitad, quedan cambios aplicados.
- **Columna obligatoria en tabla con datos:** agrégala nullable → llena los datos → hazla `NOT NULL`.
- **Renombrar o quitar columna en uso:** agrega la nueva → copia datos → cambia el código → quita la anterior en un despliegue posterior.
- **`->change()`:** repite todos los atributos que quieras conservar (`nullable`, `default`, `comment`); los omitidos se pierden.
- **ENUM:** agrega valores conservando los existentes. Antes de quitar uno, confirma que ninguna fila lo use.
- **FK o UNIQUE nuevo:** busca primero huérfanos o duplicados; si hay, detente y muéstralos.
- Revisa el SQL con `php artisan migrate --pretend` y pruébalo en desarrollo. En producción, respaldo antes.
- Actualiza en el mismo cambio: migración, modelo (`$fillable`, `casts`, relaciones), validación, factory, seeder y pruebas.

## 9. Usuarios y datos iniciales
- Por defecto, el login de Laravel: tabla `users` con `name`, `email` (UNIQUE, `NOT NULL`) y `password`. No renombres esas columnas: Fortify y el starter kit dependen de ellas.
- Lo del negocio (`rol`, `estatus`, `proveedor_id`) se agrega a `users` con una migración nueva. Un usuario inactivo no puede iniciar sesión.
- Login por nombre de usuario solo si el proyecto lo pide.
- Contraseñas siempre con hash (cast `hashed`); nunca escritas en seeders ni migraciones.
- Seeders de catálogos repetibles (`updateOrCreate` por clave de negocio) y separados de los datos de prueba, que no corren en producción.

## 10. Proponer algo distinto
Si otra estructura conviene más, no la apliques en silencio: explica qué regla cambia, por qué, qué ventaja y qué costo tiene, y espera confirmación. Si se aprueba, sugiere registrarla con `/bypp-memo`.

## Plantilla de catálogo
```php
Schema::create('cuentas', function (Blueprint $table) {
    $table->comment('Cuentas de cada proveedor por sucursal');
    $table->id();
    $table->foreignId('proveedor_id')->constrained('proveedores', 'id', 'fk_cuentas_proveedor')
        ->cascadeOnUpdate()->restrictOnDelete();
    $table->foreignId('sucursal_id')->constrained('sucursales', 'id', 'fk_cuentas_sucursal')
        ->cascadeOnUpdate()->restrictOnDelete();
    $table->string('cuenta', 100)->comment('Cuenta o dirección que usa el proveedor');
    $table->boolean('estatus')->default(true)->comment('1=Activo, 0=Inactivo');
    $table->foreignId('creado_usuario_id')->constrained('users', 'id', 'fk_cuentas_creador')
        ->cascadeOnUpdate()->restrictOnDelete();
    $table->foreignId('modificado_usuario_id')->nullable()->constrained('users', 'id', 'fk_cuentas_modificador')
        ->cascadeOnUpdate()->nullOnDelete();
    $table->timestamps();
    $table->softDeletes();

    $table->unique(['proveedor_id', 'sucursal_id', 'cuenta'], 'uk_cuentas_proveedor_sucursal_cuenta');
});
```
