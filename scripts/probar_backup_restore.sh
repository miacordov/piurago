#!/usr/bin/env bash
# =============================================================================
# probar_backup_restore.sh - Prueba de punta a punta de backup_db.sh y
# restaurar_db.sh contra un PostgreSQL DE PRUEBA (nunca contra Neon).
#
# Uso:
#   SERVIDOR_URL='postgresql://postgres:clave@localhost:5432' ./scripts/probar_backup_restore.sh
#
# Pasos: crea las bases piurago_origen y piurago_restaurada, carga
# backend/db/schema.sql y los seeds, agrega usuarios y reportes GPS de prueba,
# hace el respaldo, lo restaura en la otra base y compara filas y contenido.
# También comprueba que un respaldo dañado se rechace. La CI la ejecuta en cada
# push con un PostgreSQL temporal.
# =============================================================================
set -euo pipefail
export PGCLIENTENCODING=UTF8

RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

log() { printf '%s [prueba] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }
falla() { log "FALLA: $*" >&2; exit 1; }

[[ -n "${SERVIDOR_URL:-}" ]] || falla "falta SERVIDOR_URL (servidor PostgreSQL de prueba)"
case "$SERVIDOR_URL" in
    *neon.tech*) falla "esta prueba borra bases: no se ejecuta contra Neon" ;;
esac

ORIGEN="$SERVIDOR_URL/piurago_origen"
RESTAURADA="$SERVIDOR_URL/piurago_restaurada"

log "Preparando las bases de prueba"
for base in piurago_origen piurago_restaurada; do
    psql "$SERVIDOR_URL/postgres" -X -q -c "DROP DATABASE IF EXISTS $base;" -c "CREATE DATABASE $base;"
done
psql "$ORIGEN" -X -q -v ON_ERROR_STOP=1 -f "$RAIZ/backend/db/schema.sql" >/dev/null
for seed in "$RAIZ"/backend/db/seeds/*.sql; do
    psql "$ORIGEN" -X -q -v ON_ERROR_STOP=1 -f "$seed" >/dev/null
done
psql "$ORIGEN" -X -q -v ON_ERROR_STOP=1 -c "
    INSERT INTO usuario (tipo_usuario) VALUES ('ANONIMO'), ('ANONIMO'), ('ANONIMO');
    INSERT INTO usuario_anonimo (id_usuario, device_uuid)
        SELECT id_usuario, 'dispositivo-prueba-' || id_usuario FROM usuario;
    INSERT INTO reporte_gps (id_usuario, id_ruta, latitud, longitud)
        SELECT u.id_usuario, (SELECT MIN(id_ruta) FROM ruta), -5.19 - g / 10000.0, -80.63
        FROM usuario u, generate_series(1, 40) g;"

resumen() {
    psql "$1" -X -A -t -c "
        SELECT (SELECT COUNT(*) FROM ruta) || '|' || (SELECT COUNT(*) FROM paradero) || '|' ||
               (SELECT COUNT(*) FROM usuario) || '|' || (SELECT COUNT(*) FROM reporte_gps) || '|' ||
               (SELECT md5(string_agg(nombre || latitud || longitud, ',' ORDER BY id_paradero)) FROM paradero)"
}
ANTES="$(resumen "$ORIGEN")"
log "Origen (rutas|paraderos|usuarios|reportes|hash): $ANTES"

DATABASE_URL="$ORIGEN" "$RAIZ/scripts/backup_db.sh" "$TMP/backups" 7
DUMP="$(find "$TMP/backups" -name 'piurago_*.dump' -type f | head -1)"

DESTINO_DATABASE_URL="$RESTAURADA" "$RAIZ/scripts/restaurar_db.sh" "$DUMP" --confirmar
DESPUES="$(resumen "$RESTAURADA")"
log "Restaurada (rutas|paraderos|usuarios|reportes|hash): $DESPUES"
[[ "$ANTES" == "$DESPUES" ]] || falla "la base restaurada no es igual a la original"
log "OK: la base restaurada es idéntica a la original"

# Un respaldo alterado se rechaza (checksum) y la base destino no se toca.
mkdir -p "$TMP/danado"
cp "$DUMP" "$DUMP.sha256" "$TMP/danado/"
printf 'X' | dd of="$TMP/danado/$(basename "$DUMP")" bs=1 seek=1000 conv=notrunc 2>/dev/null
if DESTINO_DATABASE_URL="$RESTAURADA" "$RAIZ/scripts/restaurar_db.sh" \
        "$TMP/danado/$(basename "$DUMP")" --confirmar >/dev/null 2>&1; then
    falla "se restauró un respaldo dañado"
fi
log "OK: un respaldo dañado se rechaza"

# Sin --confirmar no se restaura nada.
if DESTINO_DATABASE_URL="$RESTAURADA" "$RAIZ/scripts/restaurar_db.sh" "$DUMP" >/dev/null 2>&1; then
    falla "restauró sin --confirmar"
fi
log "OK: sin --confirmar no se restaura"

log "Prueba de backup y restauración superada"
