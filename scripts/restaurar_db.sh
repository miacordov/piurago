#!/usr/bin/env bash
# =============================================================================
# restaurar_db.sh - Restaura un respaldo de PiuraGo en una base PostgreSQL
#
# Uso:
#   DESTINO_DATABASE_URL='postgresql://usuario:clave@host/base?sslmode=require' \
#     ./scripts/restaurar_db.sh backups/piurago_AAAAMMDD_HHMMSS.dump --confirmar
#
# IMPORTANTE: reemplaza las tablas de la base destino. Lo recomendado es
# restaurar primero en una RAMA de Neon (o en un PostgreSQL local de prueba),
# comprobar los datos y recién entonces apuntar la app a esa rama.
# Sin --confirmar no hace nada. Verifica el .sha256 si existe.
# Todo ocurre en una sola transacción: si algo falla, la base queda como estaba.
# =============================================================================
set -euo pipefail

log() { printf '%s [restaurar] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }
falla() { log "ERROR: $*" >&2; exit 1; }

ARCHIVO="${1:-}"
CONFIRMAR="${2:-}"

[[ -n "$ARCHIVO" ]] || falla "indica el archivo .dump a restaurar"
[[ -f "$ARCHIVO" ]] || falla "no existe el archivo: $ARCHIVO"
[[ -n "${DESTINO_DATABASE_URL:-}" ]] || falla "falta la variable DESTINO_DATABASE_URL (base donde se restaura)"
[[ "$CONFIRMAR" == "--confirmar" ]] || falla "esto reemplaza las tablas de la base destino; vuelve a ejecutarlo con --confirmar"
command -v pg_restore >/dev/null || falla "pg_restore no está instalado (cliente de PostgreSQL)"

if [[ -f "$ARCHIVO.sha256" ]] && command -v sha256sum >/dev/null; then
    (cd "$(dirname "$ARCHIVO")" && sha256sum --check --quiet "$(basename "$ARCHIVO").sha256") \
        || falla "el checksum no coincide: el respaldo está dañado"
    log "Checksum verificado"
fi

log "Restaurando $ARCHIVO"
pg_restore --dbname="$DESTINO_DATABASE_URL" --clean --if-exists \
    --no-owner --no-privileges --single-transaction --exit-on-error "$ARCHIVO" \
    || falla "pg_restore falló; la transacción se revirtió y la base quedó como estaba"

if command -v psql >/dev/null; then
    log "Filas restauradas:"
    psql "$DESTINO_DATABASE_URL" -X -A -t -F ' ' -c "
        SELECT 'ruta', COUNT(*) FROM ruta UNION ALL
        SELECT 'paradero', COUNT(*) FROM paradero UNION ALL
        SELECT 'usuario', COUNT(*) FROM usuario UNION ALL
        SELECT 'reporte_gps', COUNT(*) FROM reporte_gps UNION ALL
        SELECT 'historico_congestion', COUNT(*) FROM historico_congestion;" \
        | while read -r tabla filas; do log "  $tabla: $filas"; done
fi
log "Restauración terminada"
