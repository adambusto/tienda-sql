USE tienda;

-- ===============================================================
-- CONSULTA 1: Productos con poco stock (menos de 10 unidades)
-- Pregunta de negocio: ¿qué productos hay que reponer?
-- ===============================================================
SELECT nombre, categoria, stock
FROM productos
WHERE stock < 10
ORDER BY stock ASC;


-- =================================================================
-- CONSULTA 2: Cantidad de productos y precio promedio por categoría
-- Pregunta de negocio: ¿cómo se compone el catálogo?
-- =================================================================
SELECT
    categoria,
    COUNT(*) AS cantidad_productos,
    ROUND(AVG(precio), 2) AS precio_promedio
FROM productos
GROUP BY categoria
ORDER BY cantidad_productos DESC;


-- =====================================================================
-- CONSULTA 3: Detalle de cada venta con nombre del cliente y total
-- Pregunta de negocio: ¿quién compró qué y cuánto gastó en cada compra?
-- =====================================================================
SELECT
    v.id_venta,
    v.fecha,
    c.nombre AS cliente,
    SUM(d.cantidad * d.precio_unitario) AS total_venta
FROM ventas v
JOIN clientes c ON c.id_cliente = v.id_cliente
JOIN detalle_ventas d ON d.id_venta = v.id_venta
GROUP BY v.id_venta, v.fecha, c.nombre
ORDER BY v.fecha;


-- =======================================================
-- CONSULTA 4: Los 5 productos más vendidos (por unidades)
-- Pregunta de negocio: ¿qué es lo que más se mueve?
-- =======================================================
SELECT
    p.nombre,
    p.categoria,
    SUM(d.cantidad) AS unidades_vendidas
FROM detalle_ventas d
JOIN productos p ON p.id_producto = d.id_producto
GROUP BY p.id_producto, p.nombre, p.categoria
ORDER BY unidades_vendidas DESC
LIMIT 7;


-- ===============================================================
-- CONSULTA 5: Ventas totales por mes
-- Pregunta de negocio: ¿cómo evolucionó la facturación mes a mes?
-- ===============================================================
SELECT
    DATE_FORMAT(v.fecha, '%Y-%m') AS mes,
    COUNT(DISTINCT v.id_venta) AS cantidad_ventas,
    SUM(d.cantidad * d.precio_unitario) AS total_facturado
FROM ventas v
JOIN detalle_ventas d ON d.id_venta = v.id_venta
GROUP BY DATE_FORMAT(v.fecha, '%Y-%m')
ORDER BY mes;


-- =====================================================================
-- CONSULTA 6: Clientes que nunca compraron
-- Pregunta de negocio: ¿a quién nos registramos pero nunca le vendimos?
-- =====================================================================
SELECT c.id_cliente, c.nombre, c.ciudad, c.fecha_registro
FROM clientes c
LEFT JOIN ventas v ON v.id_cliente = c.id_cliente
WHERE v.id_venta IS NULL;


-- =================================================================================================
-- CONSULTA 7: Clientes inactivos (sin compras en los 3 meses previos a la última venta registrada)
-- Pregunta de negocio: ¿a qué clientes conviene contactar para recuperarlos?
-- =================================================================================================
SELECT
    c.nombre,
    c.ciudad,
    MAX(v.fecha) AS ultima_compra
FROM clientes c
JOIN ventas v ON v.id_cliente = c.id_cliente
GROUP BY c.id_cliente, c.nombre, c.ciudad
HAVING MAX(v.fecha) < DATE_SUB((SELECT MAX(fecha) FROM ventas), INTERVAL 3 MONTH)
ORDER BY ultima_compra;


-- =============================================================
-- CONSULTA 8: Top 5 clientes por monto gastado
-- Pregunta de negocio: ¿quiénes son nuestros mejores clientes?
-- =============================================================
SELECT
    c.nombre,
    COUNT(DISTINCT v.id_venta) AS compras,
    SUM(d.cantidad * d.precio_unitario) AS total_gastado
FROM clientes c
JOIN ventas v ON v.id_cliente = c.id_cliente
JOIN detalle_ventas d ON d.id_venta = v.id_venta
GROUP BY c.id_cliente, c.nombre
ORDER BY total_gastado DESC
LIMIT 5;


-- =====================================================================
-- CONSULTA 9: Facturación por categoría y su porcentaje sobre el total
-- Pregunta de negocio: ¿qué categorías aportan más a las ventas?
-- ====================================================================
WITH ventas_categoria AS (
    SELECT
        p.categoria,
        SUM(d.cantidad * d.precio_unitario) AS total
    FROM detalle_ventas d
    JOIN productos p ON p.id_producto = d.id_producto
    GROUP BY p.categoria
)
SELECT
    categoria,
    total,
    ROUND(total * 100 / SUM(total) OVER (), 1) AS porcentaje_del_total
FROM ventas_categoria
ORDER BY total DESC;


-- =====================================================================
-- CONSULTA 10: Evolución mensual con variación y acumulado
-- Pregunta de negocio: ¿cada mes vendimos más o menos que el anterior?
-- ====================================================================
WITH ventas_mensuales AS (
    SELECT
        DATE_FORMAT(v.fecha, '%Y-%m') AS mes,
        SUM(d.cantidad * d.precio_unitario) AS total
    FROM ventas v
    JOIN detalle_ventas d ON d.id_venta = v.id_venta
    GROUP BY DATE_FORMAT(v.fecha, '%Y-%m')
)
SELECT
    mes,
    total,
    LAG(total) OVER (ORDER BY mes) AS mes_anterior,
    ROUND((total - LAG(total) OVER (ORDER BY mes)) * 100
          / LAG(total) OVER (ORDER BY mes), 1) AS variacion_pct,
    SUM(total) OVER (ORDER BY mes) AS acumulado
FROM ventas_mensuales
ORDER BY mes;
