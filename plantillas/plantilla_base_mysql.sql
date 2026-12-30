-- ============================================================================
-- PLANTILLA BASE DE DATOS MySQL 8 + Laravel - estandar bypp
-- Reglas: ~/.bypp-agentes-sync/rules/mysql.md
-- ============================================================================
-- COMO USARLA
--   * Es una referencia, NO un script de instalacion: en cada proyecto las tablas
--     se crean con migraciones de Laravel.
--   * Copia solo los modulos que el proyecto necesita, con sus dependencias.
--   * Las tablas van en orden de dependencias: el mismo orden sirve para las migraciones.
--   * Ejecutala solo en una base vacia (por ejemplo, para ver el diagrama en Workbench).
--     No contiene DROP: si una tabla ya existe, marca error y no borra nada.
--
-- MODULOS
--   1. Base:        users, zonas_fiscales, sucursales, usuarios_sucursales, folios
--   2. Catalogos:   categorias, marcas, unidades_medida, proveedores, clientes,
--                   articulos, articulos_proveedores
--   3. Inventario:  almacenes, areas_almacen, inventarios
--   4. Compras:     compras, compras_detalle
--   5. Ventas:      ventas, ventas_detalle, cobros, cotizaciones, cotizaciones_detalle
--   6. Movimientos: ajustes, ajustes_detalle, traspasos, traspasos_detalle,
--                   movimientos_inventario
--
-- Las tablas de sistema (sessions, cache, jobs, password_reset_tokens, migrations...)
-- no aparecen: las crea Laravel con sus propias migraciones.
-- ============================================================================

SET NAMES utf8mb4;


-- ============================================================================
-- MODULO 1: BASE
-- ============================================================================

-- Tabla de Laravel: no se renombra ni se vuelve a crear. Lo del negocio se agrega
-- despues de sucursales, con una migracion aparte.
CREATE TABLE `users` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(255) NOT NULL,
  `email` VARCHAR(255) NOT NULL COMMENT 'Correo para iniciar sesion',
  `email_verified_at` TIMESTAMP NULL DEFAULT NULL,
  `password` VARCHAR(255) NOT NULL COMMENT 'Siempre con hash',
  `remember_token` VARCHAR(100) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `users_email_unique` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Usuarios del sistema (login con correo y contrasena)';

CREATE TABLE `zonas_fiscales` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre` VARCHAR(50) NOT NULL,
  `iva_porcentaje` DECIMAL(5,2) NOT NULL COMMENT 'Ejemplo: 16.00',
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_zonas_fiscales_nombre` (`nombre`),
  CONSTRAINT `fk_zonas_fiscales_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_zonas_fiscales_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Zonas fiscales y su porcentaje de IVA';

CREATE TABLE `sucursales` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre` VARCHAR(100) NOT NULL,
  `direccion` VARCHAR(255) NULL DEFAULT NULL,
  `telefono` VARCHAR(20) NULL DEFAULT NULL,
  `zona_fiscal_id` BIGINT UNSIGNED NOT NULL COMMENT 'Define el IVA de sus ventas',
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_sucursales_nombre` (`nombre`),
  CONSTRAINT `fk_sucursales_zona_fiscal` FOREIGN KEY (`zona_fiscal_id`)
    REFERENCES `zonas_fiscales` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_sucursales_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_sucursales_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Sucursales de la empresa';

-- Columnas de negocio en users (en Laravel: migracion add_negocio_columns_to_users_table).
-- Va aqui porque users y sucursales se referencian entre si.
ALTER TABLE `users`
  ADD COLUMN `sucursal_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'Sucursal principal; NULL = sin sucursal fija' AFTER `remember_token`,
  ADD COLUMN `rol` ENUM('administrador','encargado','operador') NOT NULL DEFAULT 'operador' COMMENT 'Ajustar los roles a cada proyecto' AFTER `sucursal_id`,
  ADD COLUMN `acceso_todas_sucursales` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1=Todas, 0=Solo las asignadas' AFTER `rol`,
  ADD COLUMN `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=No puede iniciar sesion' AFTER `acceso_todas_sucursales`,
  ADD COLUMN `creado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'NULL = usuario inicial' AFTER `estatus`,
  ADD COLUMN `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL AFTER `creado_usuario_id`,
  ADD COLUMN `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  ADD CONSTRAINT `fk_users_sucursal` FOREIGN KEY (`sucursal_id`)
    REFERENCES `sucursales` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_users_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_users_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE;

-- Relacion N:M sin eliminacion logica: quitar el acceso borra la fila.
CREATE TABLE `usuarios_sucursales` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `user_id` BIGINT UNSIGNED NOT NULL,
  `sucursal_id` BIGINT UNSIGNED NOT NULL,
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL COMMENT 'Quien otorgo el acceso',
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_usuarios_sucursales_user_sucursal` (`user_id`, `sucursal_id`),
  CONSTRAINT `fk_usuarios_sucursales_user` FOREIGN KEY (`user_id`)
    REFERENCES `users` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_usuarios_sucursales_sucursal` FOREIGN KEY (`sucursal_id`)
    REFERENCES `sucursales` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_usuarios_sucursales_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Sucursales a las que tiene acceso cada usuario';

CREATE TABLE `folios` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `sucursal_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'NULL = folio global',
  `sucursal_unica` BIGINT UNSIGNED GENERATED ALWAYS AS (COALESCE(`sucursal_id`, 0)) VIRTUAL COMMENT 'Evita dos contadores globales: UNIQUE admite varios NULL',
  `tipo_folio` ENUM('compra','devolucion','venta','cotizacion','ajuste','traspaso') NOT NULL,
  `prefijo` VARCHAR(10) NOT NULL COMMENT 'Ejemplo: VTA',
  `ultimo_consecutivo` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Se incrementa con lockForUpdate() dentro de la transaccion',
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_folios_sucursal_tipo` (`sucursal_unica`, `tipo_folio`),
  CONSTRAINT `fk_folios_sucursal` FOREIGN KEY (`sucursal_id`)
    REFERENCES `sucursales` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Consecutivos por sucursal y tipo de documento';


-- ============================================================================
-- MODULO 2: CATALOGOS
-- ============================================================================

CREATE TABLE `categorias` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre` VARCHAR(100) NOT NULL,
  `descripcion` VARCHAR(255) NULL DEFAULT NULL,
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_categorias_nombre` (`nombre`),
  CONSTRAINT `fk_categorias_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_categorias_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Categorias de articulos';

CREATE TABLE `marcas` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `nombre` VARCHAR(100) NOT NULL,
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_marcas_nombre` (`nombre`),
  CONSTRAINT `fk_marcas_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_marcas_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Marcas de articulos';

CREATE TABLE `unidades_medida` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `clave` VARCHAR(10) NOT NULL COMMENT 'Ejemplo: PZA',
  `nombre` VARCHAR(50) NOT NULL,
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_unidades_medida_clave` (`clave`),
  CONSTRAINT `fk_unidades_medida_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_unidades_medida_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Unidades de medida';

CREATE TABLE `proveedores` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `clave_proveedor` VARCHAR(20) NOT NULL COMMENT 'Clave interna, ejemplo: P-0001',
  `nombre_comercial` VARCHAR(150) NOT NULL,
  `razon_social` VARCHAR(200) NULL DEFAULT NULL,
  `rfc` VARCHAR(13) NULL DEFAULT NULL,
  `direccion` VARCHAR(255) NULL DEFAULT NULL,
  `telefono` VARCHAR(20) NULL DEFAULT NULL,
  `email` VARCHAR(255) NULL DEFAULT NULL,
  `contacto_nombre` VARCHAR(100) NULL DEFAULT NULL,
  `dias_credito` INT UNSIGNED NOT NULL DEFAULT 0,
  `limite_credito` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `observaciones` TEXT NULL,
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_proveedores_clave_proveedor` (`clave_proveedor`),
  KEY `idx_proveedores_nombre_comercial` (`nombre_comercial`),
  KEY `idx_proveedores_rfc` (`rfc`),
  CONSTRAINT `fk_proveedores_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_proveedores_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Proveedores';

-- El saldo no se guarda aqui: se calcula con ventas y cobros.
CREATE TABLE `clientes` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `clave_cliente` VARCHAR(20) NOT NULL COMMENT 'Clave interna, ejemplo: C-0001',
  `nombre_comercial` VARCHAR(150) NOT NULL,
  `razon_social` VARCHAR(200) NULL DEFAULT NULL,
  `rfc` VARCHAR(13) NULL DEFAULT NULL,
  `direccion` VARCHAR(255) NULL DEFAULT NULL,
  `telefono` VARCHAR(20) NULL DEFAULT NULL,
  `email` VARCHAR(255) NULL DEFAULT NULL,
  `dias_credito` INT UNSIGNED NOT NULL DEFAULT 0,
  `limite_credito` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `observaciones` TEXT NULL,
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_clientes_clave_cliente` (`clave_cliente`),
  KEY `idx_clientes_nombre_comercial` (`nombre_comercial`),
  KEY `idx_clientes_rfc` (`rfc`),
  CONSTRAINT `fk_clientes_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_clientes_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Clientes';

CREATE TABLE `articulos` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `clave_articulo` VARCHAR(30) NOT NULL COMMENT 'Clave interna',
  `codigo_barras` VARCHAR(30) NULL DEFAULT NULL,
  `descripcion` VARCHAR(255) NOT NULL,
  `tipo` ENUM('producto','servicio') NOT NULL DEFAULT 'producto' COMMENT 'servicio = no maneja inventario',
  `categoria_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `marca_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `unidad_medida_id` BIGINT UNSIGNED NOT NULL,
  `precio_base` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Precio de lista sin impuestos',
  `ultimo_costo` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Ultimo costo de compra sin impuestos',
  `aplica_iva` TINYINT(1) NOT NULL DEFAULT 1 COMMENT 'El porcentaje lo define la zona fiscal de la sucursal',
  `ieps_porcentaje` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '0 = no aplica',
  `foto_ruta` VARCHAR(255) NULL DEFAULT NULL,
  `observaciones` TEXT NULL,
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_articulos_clave_articulo` (`clave_articulo`),
  UNIQUE KEY `uk_articulos_codigo_barras` (`codigo_barras`),
  KEY `idx_articulos_descripcion` (`descripcion`),
  CONSTRAINT `fk_articulos_categoria` FOREIGN KEY (`categoria_id`)
    REFERENCES `categorias` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_articulos_marca` FOREIGN KEY (`marca_id`)
    REFERENCES `marcas` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_articulos_unidad_medida` FOREIGN KEY (`unidad_medida_id`)
    REFERENCES `unidades_medida` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_articulos_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_articulos_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Articulos y servicios';

-- Relacion N:M con datos propios.
CREATE TABLE `articulos_proveedores` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `articulo_id` BIGINT UNSIGNED NOT NULL,
  `proveedor_id` BIGINT UNSIGNED NOT NULL,
  `clave_articulo_proveedor` VARCHAR(50) NOT NULL COMMENT 'Clave que usa el proveedor',
  `ultimo_costo` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `es_principal` TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1=Proveedor principal',
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_articulos_proveedores_articulo_proveedor_clave` (`articulo_id`, `proveedor_id`, `clave_articulo_proveedor`),
  KEY `idx_articulos_proveedores_clave` (`clave_articulo_proveedor`),
  CONSTRAINT `fk_articulos_proveedores_articulo` FOREIGN KEY (`articulo_id`)
    REFERENCES `articulos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_articulos_proveedores_proveedor` FOREIGN KEY (`proveedor_id`)
    REFERENCES `proveedores` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_articulos_proveedores_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_articulos_proveedores_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Clave y costo de cada articulo por proveedor';


-- ============================================================================
-- MODULO 3: INVENTARIO
-- ============================================================================

CREATE TABLE `almacenes` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `sucursal_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'NULL = almacen central',
  `nombre` VARCHAR(100) NOT NULL,
  `tipo` ENUM('central','bodega','tienda') NOT NULL,
  `permite_venta` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '0=Solo surte a otros almacenes',
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_almacenes_sucursal` FOREIGN KEY (`sucursal_id`)
    REFERENCES `sucursales` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_almacenes_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_almacenes_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Almacenes';

CREATE TABLE `areas_almacen` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `almacen_id` BIGINT UNSIGNED NOT NULL,
  `codigo` VARCHAR(20) NOT NULL COMMENT 'Ejemplo: A1',
  `descripcion` VARCHAR(100) NULL DEFAULT NULL,
  `estatus` TINYINT(1) NOT NULL DEFAULT 1 COMMENT '1=Activo, 0=Inactivo',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_areas_almacen_almacen_codigo` (`almacen_id`, `codigo`),
  CONSTRAINT `fk_areas_almacen_almacen` FOREIGN KEY (`almacen_id`)
    REFERENCES `almacenes` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_areas_almacen_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_areas_almacen_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Ubicaciones dentro de cada almacen';

-- Solo cambia junto con una fila en movimientos_inventario, en la misma transaccion.
CREATE TABLE `inventarios` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `area_almacen_id` BIGINT UNSIGNED NOT NULL,
  `articulo_id` BIGINT UNSIGNED NOT NULL,
  `cantidad` INT NOT NULL DEFAULT 0,
  `stock_minimo` INT NOT NULL DEFAULT 0 COMMENT 'Alerta amarilla',
  `stock_critico` INT NOT NULL DEFAULT 0 COMMENT 'Alerta roja',
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_inventarios_area_articulo` (`area_almacen_id`, `articulo_id`),
  CONSTRAINT `fk_inventarios_area_almacen` FOREIGN KEY (`area_almacen_id`)
    REFERENCES `areas_almacen` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_inventarios_articulo` FOREIGN KEY (`articulo_id`)
    REFERENCES `articulos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Existencia actual por articulo y area';


-- ============================================================================
-- MODULO 4: COMPRAS
-- ============================================================================

CREATE TABLE `compras` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `folio` VARCHAR(30) NOT NULL,
  `tipo` ENUM('entrada','devolucion') NOT NULL DEFAULT 'entrada',
  `proveedor_id` BIGINT UNSIGNED NOT NULL,
  `sucursal_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'NULL = almacen central',
  `fecha_compra` DATETIME NOT NULL,
  `fecha_recepcion` DATETIME NULL DEFAULT NULL,
  `factura_proveedor` VARCHAR(50) NULL DEFAULT NULL COMMENT 'Serie y folio de la factura',
  `uuid_cfdi` CHAR(36) NULL DEFAULT NULL COMMENT 'UUID del timbre fiscal',
  `archivo_ruta` VARCHAR(500) NULL DEFAULT NULL,
  `archivo_nombre_original` VARCHAR(255) NULL DEFAULT NULL,
  `subtotal` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Suma de cantidad * precio, sin impuestos ni descuentos',
  `descuento` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `impuestos` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `total` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'subtotal - descuento + impuestos',
  `estatus` ENUM('pendiente','concluida','cancelada') NOT NULL DEFAULT 'pendiente',
  `observaciones` TEXT NULL,
  `recibido_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_compras_folio` (`folio`),
  UNIQUE KEY `uk_compras_uuid_cfdi` (`uuid_cfdi`),
  KEY `idx_compras_estatus_fecha` (`estatus`, `fecha_compra`),
  CONSTRAINT `fk_compras_proveedor` FOREIGN KEY (`proveedor_id`)
    REFERENCES `proveedores` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_compras_sucursal` FOREIGN KEY (`sucursal_id`)
    REFERENCES `sucursales` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_compras_receptor` FOREIGN KEY (`recibido_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_compras_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_compras_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Compras y devoluciones a proveedor';

CREATE TABLE `compras_detalle` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `compra_id` BIGINT UNSIGNED NOT NULL,
  `articulo_id` BIGINT UNSIGNED NOT NULL,
  `area_almacen_id` BIGINT UNSIGNED NOT NULL,
  `cantidad` INT NOT NULL,
  `costo_unitario` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Costo historico de esta compra',
  `importe` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'cantidad * costo_unitario',
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_compras_detalle_compra` FOREIGN KEY (`compra_id`)
    REFERENCES `compras` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_compras_detalle_articulo` FOREIGN KEY (`articulo_id`)
    REFERENCES `articulos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_compras_detalle_area_almacen` FOREIGN KEY (`area_almacen_id`)
    REFERENCES `areas_almacen` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Articulos de cada compra y su area destino';


-- ============================================================================
-- MODULO 5: VENTAS
-- ============================================================================

-- Una venta se cancela, no se elimina.
CREATE TABLE `ventas` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `folio` VARCHAR(30) NOT NULL,
  `sucursal_id` BIGINT UNSIGNED NOT NULL,
  `cliente_id` BIGINT UNSIGNED NOT NULL COMMENT 'Para venta de mostrador, usar un cliente Publico en general',
  `fecha_venta` DATETIME NOT NULL,
  `subtotal` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Suma de cantidad * precio, sin impuestos ni descuentos',
  `descuento` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `impuestos` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `total` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'subtotal - descuento + impuestos',
  `estatus` ENUM('concluida','cancelada') NOT NULL DEFAULT 'concluida',
  `fecha_cancelacion` DATETIME NULL DEFAULT NULL,
  `cancelado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `observaciones` TEXT NULL,
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ventas_folio` (`folio`),
  KEY `idx_ventas_sucursal_fecha` (`sucursal_id`, `fecha_venta`),
  CONSTRAINT `fk_ventas_sucursal` FOREIGN KEY (`sucursal_id`)
    REFERENCES `sucursales` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_ventas_cliente` FOREIGN KEY (`cliente_id`)
    REFERENCES `clientes` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_ventas_cancelador` FOREIGN KEY (`cancelado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_ventas_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_ventas_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Ventas';

CREATE TABLE `ventas_detalle` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `venta_id` BIGINT UNSIGNED NOT NULL,
  `articulo_id` BIGINT UNSIGNED NOT NULL,
  `area_almacen_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'NULL = servicio sin inventario',
  `cantidad` INT NOT NULL,
  `precio_base` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Precio de lista al momento del documento',
  `precio_unitario` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Precio aplicado',
  `descuento` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `importe` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'cantidad * precio_unitario - descuento',
  `iva_porcentaje` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT 'Porcentaje historico',
  `iva_importe` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `ieps_porcentaje` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT 'Porcentaje historico',
  `ieps_importe` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_ventas_detalle_venta` FOREIGN KEY (`venta_id`)
    REFERENCES `ventas` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_ventas_detalle_articulo` FOREIGN KEY (`articulo_id`)
    REFERENCES `articulos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_ventas_detalle_area_almacen` FOREIGN KEY (`area_almacen_id`)
    REFERENCES `areas_almacen` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Articulos y servicios de cada venta';

-- Una venta puede tener varias formas de pago.
CREATE TABLE `cobros` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `venta_id` BIGINT UNSIGNED NOT NULL,
  `fecha_cobro` DATETIME NOT NULL,
  `forma_pago` ENUM('efectivo','tarjeta','transferencia','cheque') NOT NULL,
  `monto` DECIMAL(12,2) NOT NULL,
  `referencia` VARCHAR(100) NULL DEFAULT NULL COMMENT 'Autorizacion o ultimos 4 digitos; nunca la tarjeta completa',
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  KEY `idx_cobros_fecha_cobro` (`fecha_cobro`),
  CONSTRAINT `fk_cobros_venta` FOREIGN KEY (`venta_id`)
    REFERENCES `ventas` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_cobros_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_cobros_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Pagos recibidos de cada venta';

CREATE TABLE `cotizaciones` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `folio` VARCHAR(30) NOT NULL,
  `sucursal_id` BIGINT UNSIGNED NOT NULL,
  `cliente_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'NULL = prospecto sin registrar',
  `cliente_nombre` VARCHAR(150) NULL DEFAULT NULL COMMENT 'Solo si cliente_id es NULL',
  `cliente_contacto` VARCHAR(255) NULL DEFAULT NULL COMMENT 'Telefono o correo del prospecto',
  `fecha_cotizacion` DATETIME NOT NULL,
  `fecha_vigencia` DATE NULL DEFAULT NULL,
  `subtotal` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Suma de cantidad * precio, sin impuestos ni descuentos',
  `descuento` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `impuestos` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `total` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'subtotal - descuento + impuestos',
  `estatus` ENUM('vigente','vencida','aplicada','cancelada') NOT NULL DEFAULT 'vigente',
  `venta_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'Venta generada al aplicarla',
  `observaciones` TEXT NULL,
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_cotizaciones_folio` (`folio`),
  KEY `idx_cotizaciones_estatus_vigencia` (`estatus`, `fecha_vigencia`),
  CONSTRAINT `fk_cotizaciones_sucursal` FOREIGN KEY (`sucursal_id`)
    REFERENCES `sucursales` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_cotizaciones_cliente` FOREIGN KEY (`cliente_id`)
    REFERENCES `clientes` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_cotizaciones_venta` FOREIGN KEY (`venta_id`)
    REFERENCES `ventas` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_cotizaciones_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_cotizaciones_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Cotizaciones; no afectan inventario';

CREATE TABLE `cotizaciones_detalle` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `cotizacion_id` BIGINT UNSIGNED NOT NULL,
  `articulo_id` BIGINT UNSIGNED NOT NULL,
  `cantidad` INT NOT NULL,
  `precio_base` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Precio de lista al momento del documento',
  `precio_unitario` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'Precio aplicado',
  `descuento` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `importe` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'cantidad * precio_unitario - descuento',
  `iva_porcentaje` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT 'Porcentaje historico',
  `iva_importe` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `ieps_porcentaje` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT 'Porcentaje historico',
  `ieps_importe` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_cotizaciones_detalle_cotizacion` FOREIGN KEY (`cotizacion_id`)
    REFERENCES `cotizaciones` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_cotizaciones_detalle_articulo` FOREIGN KEY (`articulo_id`)
    REFERENCES `articulos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Articulos y servicios de cada cotizacion';


-- ============================================================================
-- MODULO 6: MOVIMIENTOS DE INVENTARIO
-- ============================================================================

CREATE TABLE `ajustes` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `folio` VARCHAR(30) NOT NULL,
  `sucursal_id` BIGINT UNSIGNED NOT NULL,
  `tipo` ENUM('cantidad','precio','ambos') NOT NULL DEFAULT 'cantidad',
  `fecha_ajuste` DATETIME NOT NULL,
  `motivo` VARCHAR(255) NOT NULL,
  `estatus` ENUM('pendiente','autorizado','aplicado','cancelado') NOT NULL DEFAULT 'pendiente',
  `observaciones` TEXT NULL,
  `autorizado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `aplicado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `cancelado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ajustes_folio` (`folio`),
  KEY `idx_ajustes_estatus_fecha` (`estatus`, `fecha_ajuste`),
  CONSTRAINT `fk_ajustes_sucursal` FOREIGN KEY (`sucursal_id`)
    REFERENCES `sucursales` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_ajustes_autorizador` FOREIGN KEY (`autorizado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_ajustes_aplicador` FOREIGN KEY (`aplicado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_ajustes_cancelador` FOREIGN KEY (`cancelado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_ajustes_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_ajustes_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Ajustes de existencia o de precio';

CREATE TABLE `ajustes_detalle` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `ajuste_id` BIGINT UNSIGNED NOT NULL,
  `articulo_id` BIGINT UNSIGNED NOT NULL,
  `area_almacen_id` BIGINT UNSIGNED NULL DEFAULT NULL COMMENT 'NULL = ajuste solo de precio',
  `cantidad_sistema` INT NULL DEFAULT NULL,
  `cantidad_fisica` INT NULL DEFAULT NULL,
  `cantidad_ajuste` INT NOT NULL DEFAULT 0 COMMENT 'cantidad_fisica - cantidad_sistema',
  `precio_anterior` DECIMAL(12,2) NULL DEFAULT NULL,
  `precio_nuevo` DECIMAL(12,2) NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_ajustes_detalle_ajuste` FOREIGN KEY (`ajuste_id`)
    REFERENCES `ajustes` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_ajustes_detalle_articulo` FOREIGN KEY (`articulo_id`)
    REFERENCES `articulos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_ajustes_detalle_area_almacen` FOREIGN KEY (`area_almacen_id`)
    REFERENCES `areas_almacen` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Articulos de cada ajuste';

-- La sucursal se obtiene del almacen; no se repite aqui.
CREATE TABLE `traspasos` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `folio` VARCHAR(30) NOT NULL COMMENT 'Folio global',
  `almacen_origen_id` BIGINT UNSIGNED NOT NULL,
  `almacen_destino_id` BIGINT UNSIGNED NOT NULL,
  `fecha_envio` DATETIME NULL DEFAULT NULL,
  `fecha_recepcion` DATETIME NULL DEFAULT NULL,
  `estatus` ENUM('pendiente','en_transito','recibido','cancelado') NOT NULL DEFAULT 'pendiente',
  `observaciones` TEXT NULL,
  `enviado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `recibido_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `modificado_usuario_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_traspasos_folio` (`folio`),
  KEY `idx_traspasos_estatus_envio` (`estatus`, `fecha_envio`),
  CONSTRAINT `fk_traspasos_almacen_origen` FOREIGN KEY (`almacen_origen_id`)
    REFERENCES `almacenes` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_traspasos_almacen_destino` FOREIGN KEY (`almacen_destino_id`)
    REFERENCES `almacenes` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_traspasos_emisor` FOREIGN KEY (`enviado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_traspasos_receptor` FOREIGN KEY (`recibido_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `fk_traspasos_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_traspasos_modificador` FOREIGN KEY (`modificado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Traspasos entre almacenes';

CREATE TABLE `traspasos_detalle` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `traspaso_id` BIGINT UNSIGNED NOT NULL,
  `articulo_id` BIGINT UNSIGNED NOT NULL,
  `area_almacen_origen_id` BIGINT UNSIGNED NOT NULL,
  `area_almacen_destino_id` BIGINT UNSIGNED NOT NULL,
  `cantidad` INT NOT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL,
  `updated_at` TIMESTAMP NULL DEFAULT NULL,
  `deleted_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Eliminacion logica',
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_traspasos_detalle_traspaso` FOREIGN KEY (`traspaso_id`)
    REFERENCES `traspasos` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_traspasos_detalle_articulo` FOREIGN KEY (`articulo_id`)
    REFERENCES `articulos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_traspasos_detalle_area_origen` FOREIGN KEY (`area_almacen_origen_id`)
    REFERENCES `areas_almacen` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_traspasos_detalle_area_destino` FOREIGN KEY (`area_almacen_destino_id`)
    REFERENCES `areas_almacen` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Articulos de cada traspaso';

-- Sin updated_at ni deleted_at: un error se corrige con otro movimiento.
-- Un traspaso genera dos filas: salida del area origen y entrada al area destino.
-- Se llena solo la FK del documento que origino el movimiento.
CREATE TABLE `movimientos_inventario` (
  `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  `tipo` ENUM('entrada_compra','devolucion_proveedor','salida_venta','cancelacion_venta','devolucion_venta','salida_traspaso','entrada_traspaso','ajuste_cantidad') NOT NULL,
  `articulo_id` BIGINT UNSIGNED NOT NULL,
  `area_almacen_id` BIGINT UNSIGNED NOT NULL,
  `cantidad_anterior` INT NOT NULL,
  `cantidad` INT NOT NULL COMMENT 'Positivo = entrada, negativo = salida',
  `cantidad_nueva` INT NOT NULL COMMENT 'cantidad_anterior + cantidad',
  `compra_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `venta_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `ajuste_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `traspaso_id` BIGINT UNSIGNED NULL DEFAULT NULL,
  `observaciones` VARCHAR(255) NULL DEFAULT NULL,
  `creado_usuario_id` BIGINT UNSIGNED NOT NULL,
  `created_at` TIMESTAMP NULL DEFAULT NULL COMMENT 'Fecha del movimiento',
  PRIMARY KEY (`id`),
  KEY `idx_movimientos_inventario_articulo_fecha` (`articulo_id`, `created_at`),
  CONSTRAINT `fk_movimientos_inventario_articulo` FOREIGN KEY (`articulo_id`)
    REFERENCES `articulos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_movimientos_inventario_area_almacen` FOREIGN KEY (`area_almacen_id`)
    REFERENCES `areas_almacen` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_movimientos_inventario_compra` FOREIGN KEY (`compra_id`)
    REFERENCES `compras` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_movimientos_inventario_venta` FOREIGN KEY (`venta_id`)
    REFERENCES `ventas` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_movimientos_inventario_ajuste` FOREIGN KEY (`ajuste_id`)
    REFERENCES `ajustes` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_movimientos_inventario_traspaso` FOREIGN KEY (`traspaso_id`)
    REFERENCES `traspasos` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_movimientos_inventario_creador` FOREIGN KEY (`creado_usuario_id`)
    REFERENCES `users` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  COMMENT='Historial de existencias (solo se inserta)';

-- FIN DE LA PLANTILLA
