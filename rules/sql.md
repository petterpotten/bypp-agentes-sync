---
paths:
  - "**/*.sql"
---

# SQL Server — estándar bypp

> Solo para SQL Server. **No aplica a MySQL/MariaDB**, aunque el archivo sea `.sql`: ahí rige `mysql.md`.
>
> Lo de "Siempre" aplica en cualquier modo. Lo demás, a objetos NUEVOS en proyectos `modo: propio`; en heredado imita los SP vecinos del mismo esquema.

## Siempre
- T-SQL de SQL Server. Esquema explícito en todo objeto (`dbo.`, `ventas.`, `integracion.`).
- Nunca ejecutes contra producción. Si el script modifica datos o esquema, muéstralo y espera confirmación.
- Scripts de cambio idempotentes (`CREATE OR ALTER`, `IF EXISTS` / `IF NOT EXISTS`).

## Objetos nuevos
- `SET NOCOUNT ON` al inicio de cada SP; parámetros tipados con longitud explícita.
- Columnas explícitas: nada de `SELECT *`.
- Transacción con `TRY/CATCH`, `XACT_ABORT ON` y `THROW` cuando hay varias escrituras.
- Errores de negocio con `THROW 5xxxx`: antes de elegir número, busca los ya usados en ese esquema y documéntalo en el encabezado del SP.
- Encabezado del SP: propósito, parámetros, result sets que devuelve (en orden), autor y fecha.
