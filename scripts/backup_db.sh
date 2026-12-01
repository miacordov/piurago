#!/usr/bin/env bash
# =============================================================================
# backup_db.sh - Respaldo de la base de datos de PiuraGo (PostgreSQL / Neon)
#
# Uso:
#   DATABASE_URL='postgresql://usuario:clave@host/neondb?sslmode=require' \
#     ./scripts/backup_db.sh [carpeta_destino] [dias_a_conservar]
#
#   carpeta_destino   Por defecto: backups/ (ignorada por Git: contiene datos personales)
#   dias_a_conservar  Por defecto: 7. Borra los respaldos locales más viejos.
#
# Qué hace:
#   1. pg_dump en formato custom (comprimido, se restaura con pg_restore).
#   2. Comprueba que el archivo se pueda leer (pg_restore --list) y que tenga
#      las tablas principales.
#   3. Guarda un .sha256 para verificar después que el archivo no se dañó.
#   4. Borra los respaldos de más de N días.
# Nunca imprime la URL ni la contraseña. Sale con código distinto de 0 si algo falla.
# =============================================================================
set -euo pipefail

DESTINO="${1:-backups}"
DIAS="${2:-7}"
TABLAS_ESPERADAS=(ruta paradero usuario reporte_gps historico_congestion)

log() { printf '%s [backup] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }
falla() { log "ERROR: $*" >&2; exit 1; }

[[ -n "${DATABASE_URL:-}" ]] || falla "falta la variable DATABASE_URL (formato postgresql://...)"
[[ "$DIAS" =~ ^[0-9]+$ ]] || falla "dias_a_conservar debe ser un número: $DIAS"
command -v pg_dump >/dev/null || falla "pg_dump no está instalado (cliente de PostgreSQL)"
command -v pg_restore >/dev/null || falla "pg_restore no está instalado (cliente de PostgreSQL)"

mkdir -p "$DESTINO"
ARCHIVO="$DESTINO/piurago_$(date '+%Y%m%d_%H%M%S').dump"

log "Iniciando respaldo ($(pg_dump --version))"
inicio=$(date +%s)
if ! pg_dump --dbname="$DATABASE_URL" --format=custom --compress=9 \
        --no-owner --no-privileges --file="$ARCHIVO"; then
    rm -f "$ARCHIVO"
    falla "pg_dump no pudo completar el respaldo"
fi

# Verificación: el archivo se puede leer y trae las tablas del sistema.
CONTENIDO=$(pg_restore --list "$ARCHIVO") || falla "el respaldo está dañado: pg_restore no lo puede leer"
for tabla in "${TABLAS_ESPERADAS[@]}"; do
    grep -Eq "TABLE public $tabla " <<<"$CONTENIDO" \
        || falla "el respaldo no contiene la tabla '$tabla'"
done
log "Verificado: el respaldo se puede leer y contiene ${#TABLAS_ESPERADAS[@]} tablas principales"

if command -v sha256sum >/dev/null; then
    (cd "$DESTINO" && sha256sum "$(basename "$ARCHIVO")" > "$(basename "$ARCHIVO").sha256")
fi

tamano=$(du -h "$ARCHIVO" | cut -f1)
log "Respaldo correcto: $ARCHIVO ($tamano, $(( $(date +%s) - inicio )) s)"

# Retención: se borran los respaldos locales de más de N días.
borrados=$(find "$DESTINO" -maxdepth 1 -name 'piurago_*.dump*' -type f -mtime +"$DIAS" -print -delete | wc -l)
log "Retención: $borrados archivo(s) de más de $DIAS días borrados"
