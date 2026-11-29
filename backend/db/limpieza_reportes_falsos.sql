-- Limpieza ÚNICA de reportes GPS falsos.
--
-- Antes de este arreglo, el "viaje en vivo" enviaba a POST /api/reportes-gps
-- las coordenadas de un PARADERO (no el GPS real del pasajero), usando el
-- id_ruta de esa misma ruta. Esos puntos ensucian reporte_gps y de ahí el ETA
-- (EtaServiceImpl) y el histórico de congestión (HistoricoCongestionServiceImpl).
--
-- Este script borra los reportes cuya latitud/longitud coincide EXACTAMENTE
-- (DECIMAL(9,6)) con un paradero de la MISMA ruta: la huella del dato falso.
-- Un GPS real cae prácticamente nunca sobre las 6 cifras exactas de un
-- paradero, así que el falso positivo es despreciable; aun así, el paso 1
-- deja previsualizar antes de confirmar.
--
-- Se ejecuta UNA sola vez. No es una migración de esquema (por eso vive en
-- backend/db/ y no en backend/db/migraciones/).

BEGIN;

-- 1) PREVISUALIZACIÓN: cuántos reportes falsos hay y de qué rutas.
--    Revisá este resultado antes de confirmar el borrado.
SELECT r.id_ruta,
       COUNT(*) AS reportes_falsos
FROM reporte_gps r
WHERE EXISTS (
    SELECT 1
    FROM paradero p
    WHERE p.id_ruta  = r.id_ruta
      AND p.latitud  = r.latitud
      AND p.longitud = r.longitud
)
GROUP BY r.id_ruta
ORDER BY reportes_falsos DESC;

-- 2) BORRADO de esos reportes.
DELETE FROM reporte_gps r
WHERE EXISTS (
    SELECT 1
    FROM paradero p
    WHERE p.id_ruta  = r.id_ruta
      AND p.latitud  = r.latitud
      AND p.longitud = r.longitud
);

-- 3) Si el recuento del paso 1 tenía sentido, confirmá:
COMMIT;
-- Si algo no cuadra, en lugar de COMMIT ejecutá:  ROLLBACK;
