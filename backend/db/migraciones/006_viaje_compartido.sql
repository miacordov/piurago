-- "Comparto mi viaje": enlace temporal para que un contacto vea por dónde va
-- el pasajero registrado. Guarda solo la ÚLTIMA posición (se sobrescribe) y la
-- borra al terminar; el enlace vence a las 3 horas. La página pública no
-- muestra el nombre ni el correo de nadie.
-- Se puede ejecutar más de una vez.
-- IMPORTANTE: aplicarla en la base ANTES de desplegar el backend que trae la
-- entidad ViajeCompartido: con ddl-auto=validate, sin esta tabla no arranca.
CREATE TABLE IF NOT EXISTS viaje_compartido (
    id_viaje_compartido BIGSERIAL PRIMARY KEY,
    token               VARCHAR(64) NOT NULL UNIQUE,
    id_usuario          BIGINT NOT NULL
                        REFERENCES usuario (id_usuario) ON DELETE CASCADE,
    id_ruta             BIGINT
                        REFERENCES ruta (id_ruta) ON DELETE SET NULL,
    destino_nombre      VARCHAR(80) NOT NULL,
    creado_en           TIMESTAMP NOT NULL,
    vence_en            TIMESTAMP NOT NULL,
    terminado_en        TIMESTAMP,
    latitud             DECIMAL(9,6),
    longitud            DECIMAL(9,6),
    posicion_en         TIMESTAMP,
    etapa               VARCHAR(12),
    paraderos_restantes INTEGER
);

CREATE INDEX IF NOT EXISTS idx_viaje_compartido_usuario ON viaje_compartido (id_usuario);
