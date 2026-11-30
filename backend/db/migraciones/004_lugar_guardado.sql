-- "Mis lugares" del usuario registrado (Casa, Estudio, Trabajo, paraderos y
-- lugares con nombre propio). El anónimo los guarda solo en su dispositivo.
-- Se puede ejecutar más de una vez.
-- IMPORTANTE: aplicarla en la base ANTES de desplegar el backend que trae la
-- entidad LugarGuardado: con ddl-auto=validate, sin esta tabla el backend no
-- arranca.
CREATE TABLE IF NOT EXISTS lugar_guardado (
    id_lugar_guardado BIGSERIAL PRIMARY KEY,
    id_usuario        BIGINT NOT NULL
                      REFERENCES usuario (id_usuario) ON DELETE CASCADE,
    nombre            VARCHAR(40) NOT NULL,
    tipo              VARCHAR(10) NOT NULL
                      CHECK (tipo IN ('CASA', 'ESTUDIO', 'TRABAJO', 'PARADERO', 'OTRO')),
    latitud           DECIMAL(9,6) NOT NULL,
    longitud          DECIMAL(9,6) NOT NULL,
    fecha_creacion    TIMESTAMP NOT NULL DEFAULT NOW(),
    -- El índice de esta restricción también sirve para listar los lugares del usuario.
    CONSTRAINT uq_lugar_guardado_nombre UNIQUE (id_usuario, nombre)
);
