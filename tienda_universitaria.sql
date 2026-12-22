-- =========================================================
-- BASE DE DATOS: tienda_universitaria (PostgreSQL)
-- =========================================================
CREATE TABLE IF NOT EXISTS roles (
    id_rol      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre      VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS usuarios (
    id_usuario     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre         VARCHAR(80) NOT NULL,
    apellido       VARCHAR(80) NOT NULL,
    email          VARCHAR(150) NOT NULL UNIQUE,
    password_hash  TEXT NOT NULL CHECK (char_length(password_hash) >= 20),
    id_rol         BIGINT NOT NULL REFERENCES roles (id_rol) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS categorias (
    id_categoria   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre         VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS productos (
    id_producto    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre         VARCHAR(120) NOT NULL,
    precio         NUMERIC(12,2) NOT NULL CHECK (precio >= 0),
    stock          INTEGER NOT NULL CHECK (stock >= 0),
    activo         BOOLEAN NOT NULL DEFAULT TRUE,
    id_categoria   BIGINT NOT NULL REFERENCES categorias (id_categoria) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS pedidos (
    id_pedido      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_usuario     BIGINT NOT NULL REFERENCES usuarios (id_usuario) ON DELETE RESTRICT,
    fecha          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    estado         VARCHAR(20) NOT NULL DEFAULT 'pendiente'
                   CHECK (estado IN ('pendiente', 'pagado', 'enviado', 'cancelado'))
);

CREATE TABLE IF NOT EXISTS detalle_pedido (
    id_detalle      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_pedido       BIGINT NOT NULL REFERENCES pedidos (id_pedido) ON DELETE CASCADE,
    id_producto     BIGINT NOT NULL REFERENCES productos (id_producto) ON DELETE RESTRICT,
    cantidad        INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(12,2) NOT NULL CHECK (precio_unitario >= 0)
);

-- Índices para consultas frecuentes y FK
CREATE INDEX IF NOT EXISTS idx_usuarios_id_rol ON usuarios (id_rol);
CREATE INDEX IF NOT EXISTS idx_productos_categoria_activo ON productos (id_categoria, activo);
CREATE INDEX IF NOT EXISTS idx_pedidos_usuario_fecha ON pedidos (id_usuario, fecha DESC);
CREATE INDEX IF NOT EXISTS idx_detalle_pedido_id_pedido ON detalle_pedido (id_pedido);
CREATE INDEX IF NOT EXISTS idx_detalle_pedido_id_producto ON detalle_pedido (id_producto);

-- =========================================================
-- DATOS DE PRUEBA (2 roles, 6 usuarios, 4 categorías,
-- 12 productos, 8 pedidos + detalles)
-- =========================================================
INSERT INTO roles (nombre) VALUES ('cliente'), ('administrador')
ON CONFLICT (nombre) DO NOTHING;

INSERT INTO usuarios (nombre, apellido, email, password_hash, id_rol) VALUES
    ('Admin', 'Sistema', 'admin@tienda.edu', '$2b$12$abcdefghijklmnopqrstuv1234567890', 2),
    ('Lucía', 'Reyes', 'lucia.reyes@tienda.edu', '$2b$12$abcdefghijklmnopqrstuv1234567891', 1),
    ('Mateo', 'Vargas', 'mateo.vargas@tienda.edu', '$2b$12$abcdefghijklmnopqrstuv1234567892', 1),
    ('Sofía', 'Paz', 'sofia.paz@tienda.edu', '$2b$12$abcdefghijklmnopqrstuv1234567893', 1),
    ('Diego', 'Torres', 'diego.torres@tienda.edu', '$2b$12$abcdefghijklmnopqrstuv1234567894', 1),
    ('Valeria', 'Cruz', 'valeria.cruz@tienda.edu', '$2b$12$abcdefghijklmnopqrstuv1234567895', 1)
ON CONFLICT (email) DO NOTHING;

INSERT INTO categorias (nombre) VALUES
    ('Electrónica'), ('Papelería'), ('Libros'), ('Accesorios')
ON CONFLICT (nombre) DO NOTHING;

INSERT INTO productos (nombre, precio, stock, activo, id_categoria) VALUES
    ('Mouse inalámbrico', 15.00, 30, TRUE, 1),
    ('Teclado mecánico', 55.00, 8, TRUE, 1),
    ('Audífonos USB-C', 24.50, 4, TRUE, 1),
    ('Cuaderno universitario', 4.25, 60, TRUE, 2),
    ('Set resaltadores x6', 6.00, 5, TRUE, 2),
    ('Bolígrafos gel x10', 5.50, 40, TRUE, 2),
    ('SQL en práctica', 32.00, 12, TRUE, 3),
    ('Arquitectura de APIs', 41.00, 3, TRUE, 3),
    ('Algoritmos esenciales', 28.00, 18, TRUE, 3),
    ('Mochila laptop 15"', 38.00, 9, TRUE, 4),
    ('Termo acero 750ml', 14.00, 2, TRUE, 4),
    ('Soporte aluminio', 22.00, 15, TRUE, 4);

INSERT INTO pedidos (id_usuario, fecha, estado) VALUES
    (2, NOW() - INTERVAL '10 days', 'pagado'),
    (2, NOW() - INTERVAL '3 days', 'enviado'),
    (3, NOW() - INTERVAL '8 days', 'pagado'),
    (3, NOW() - INTERVAL '1 day', 'pendiente'),
    (4, NOW() - INTERVAL '6 days', 'pagado'),
    (5, NOW() - INTERVAL '5 days', 'pagado'),
    (6, NOW() - INTERVAL '4 days', 'enviado'),
    (6, NOW() - INTERVAL '12 hours', 'pendiente');

INSERT INTO detalle_pedido (id_pedido, id_producto, cantidad, precio_unitario) VALUES
    (1, 1, 2, 15.00), (1, 4, 3, 4.25),
    (2, 7, 1, 32.00),
    (3, 2, 1, 55.00), (3, 6, 2, 5.50),
    (4, 3, 1, 24.50),
    (5, 10, 1, 38.00), (5, 5, 2, 6.00),
    (6, 1, 1, 15.00), (6, 9, 1, 28.00),
    (7, 12, 1, 22.00), (7, 4, 4, 4.25),
    (8, 8, 1, 41.00), (8, 11, 1, 14.00);

-- =========================================================
-- CONSULTAS SOLICITADAS
-- =========================================================

-- A) Productos agrupados por categoría
SELECT c.nombre AS categoria, COUNT(p.id_producto) AS total_productos,
       STRING_AGG(p.nombre, ', ' ORDER BY p.nombre) AS productos
FROM categorias c
LEFT JOIN productos p ON p.id_categoria = c.id_categoria
GROUP BY c.id_categoria, c.nombre
ORDER BY c.nombre;

-- B) Top 5 productos más vendidos (excluyendo pedidos cancelados)
SELECT p.id_producto, p.nombre, COALESCE(SUM(dp.cantidad), 0) AS unidades_vendidas
FROM productos p
JOIN detalle_pedido dp ON dp.id_producto = p.id_producto
JOIN pedidos pe ON pe.id_pedido = dp.id_pedido
WHERE pe.estado <> 'cancelado'
GROUP BY p.id_producto, p.nombre
ORDER BY unidades_vendidas DESC
LIMIT 5;

-- C) Total de cada pedido
SELECT pe.id_pedido, u.email, pe.estado,
       SUM(dp.cantidad * dp.precio_unitario) AS total_pedido
FROM pedidos pe
JOIN usuarios u ON u.id_usuario = pe.id_usuario
JOIN detalle_pedido dp ON dp.id_pedido = pe.id_pedido
GROUP BY pe.id_pedido, u.email, pe.estado
ORDER BY pe.id_pedido;

-- D) Pedidos de cada cliente
SELECT u.id_usuario, u.nombre || ' ' || u.apellido AS cliente,
       pe.id_pedido, pe.fecha, pe.estado
FROM usuarios u
LEFT JOIN pedidos pe ON pe.id_usuario = u.id_usuario
WHERE u.id_rol = (SELECT id_rol FROM roles WHERE nombre = 'cliente')
ORDER BY u.id_usuario, pe.fecha DESC;

-- E) Productos con stock bajo (<= 5 unidades y activos)
SELECT id_producto, nombre, stock
FROM productos
WHERE activo = TRUE AND stock <= 5
ORDER BY stock ASC;

-- =========================================================
-- ACTUALIZACIÓN DE 2 PRODUCTOS Y CANCELACIÓN DE 1 PEDIDO
-- =========================================================
UPDATE productos SET precio = 19.90 WHERE id_producto = 1;
UPDATE productos SET stock = stock + 10 WHERE id_producto = 11;

-- Cancelar pedido 8 (se conserva detalle_pedido y su precio_unitario histórico)
UPDATE pedidos SET estado = 'cancelado' WHERE id_pedido = 8;