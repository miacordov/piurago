-- Historial de viajes del usuario registrado: línea, paraderos de subida y
-- bajada, partida, llegada y horario. NO guarda los puntos GPS del trayecto; la partida y
-- la llegada van redondeadas a 3 decimales (unos 100 m). El usuario lo borra
-- con "Borrar mi historial" y se borra solo si borra su cuenta (CASCADE).
-- Base de "Mi trayecto", las insignias y "Tu mes en PiuraGo".
-- Se puede ejecutar más de una vez.
-- IMPORTANTE: aplicarla en la base ANTES de desplegar el backend que trae la
-- entidad Viaje: con ddl-auto=validate, sin esta tabla el backend no arranca.
CREATE TABLE IF NOT EXISTS viaje (
    id_viaje           BIGSERIAL PRIMARY KEY,
    id_usuario         BIGINT NOT NULL
                       REFERENCES usuario (id_usuario) ON DELETE CASCADE,
    id_ruta            BIGINT
                       REFERENCES ruta (id_ruta) ON DELETE SET NULL,
    id_paradero_subida BIGINT
                       REFERENCES paradero (id_paradero) ON DELETE SET NULL,
    id_paradero_bajada BIGINT
                       REFERENCES paradero (id_paradero) ON DELETE SET NULL,
    partida_nombre     VARCHAR(80),
    partida_latitud    DECIMAL(9,6),
    partida_longitud   DECIMAL(9,6),
    llegada_nombre     VARCHAR(80),
    llegada_latitud    DECIMAL(9,6),
    llegada_longitud   DECIMAL(9,6),
    inicio             TIMESTAMP NOT NULL,
    fin                TIMESTAMP NOT NULL,
    reportes_gps       INTEGER NOT NULL DEFAULT 0,
    CONSTRAINT ck_viaje_fin_despues_del_inicio CHECK (fin >= inicio)
);

CREATE INDEX IF NOT EXISTS idx_viaje_usuario_inicio ON viaje (id_usuario, inicio DESC);
