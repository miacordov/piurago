-- Deja activas exactamente las 20 líneas que publica
-- piuratransporta.com/rutas (revisado el 30/11/2026).
--
-- 1. Quita RD-07, RD-12, RD-13 (3W Tours) y RD-17, agregadas antes desde el
--    Plan Regulador de Rutas: piuratransporta no las publica.
-- 2. Activa RD-18 y RD-19: el 24/10/2026 figuraban inactivas (por eso el
--    seed 001 las deja así), pero hoy salen "Concurrida" y "En servicio".
--
-- No borra filas: cambia `activa`, así GET /api/rutas devuelve solo las
-- activas y se conservan los viajes, reportes e histórico que referencien
-- a las quitadas. Va después de 001 y 002. Se puede ejecutar más de una vez.

UPDATE ruta SET activa = FALSE
WHERE codigo IN ('RD-07', 'RD-12', 'RD-13', 'RD-17') AND activa;

UPDATE ruta SET activa = TRUE
WHERE codigo IN ('RD-18', 'RD-19') AND NOT activa;
