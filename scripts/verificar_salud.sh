#!/usr/bin/env bash
# =============================================================================
# verificar_salud.sh - Revisión rápida del backend de PiuraGo en producción
#
# Uso:
#   ./scripts/verificar_salud.sh [url_base]
#   MONITOREO_TOKEN='...' ./scripts/verificar_salud.sh https://piurago.onrender.com
#
# Comprueba:
#   1. /actuator/health responde UP (reintenta: en el plan gratuito, Render
#      tarda hasta ~1 minuto en despertar el servicio).
#   2. El tiempo de respuesta del health.
#   3. Que /actuator/metrics esté protegido (401 sin token).
#   4. Con MONITOREO_TOKEN: colaboradores activos, reportes GPS, logins
#      fallidos y errores 5xx.
# Sale con 0 si todo está bien y con 1 si el backend está caído o mal configurado.
# =============================================================================
set -euo pipefail

BASE="${1:-https://piurago.onrender.com}"
BASE="${BASE%/}"
INTENTOS="${INTENTOS:-6}"
ESPERA="${ESPERA:-15}"
TMP_HEALTH="$(mktemp)"
trap 'rm -f "$TMP_HEALTH"' EXIT

log() { printf '%s [salud] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }
problemas=0

# 1 y 2. Health, con reintentos por el arranque en frío de Render.
estado=""
tiempo="0"
for intento in $(seq 1 "$INTENTOS"); do
    respuesta=$(curl -s -o "$TMP_HEALTH" -w '%{http_code} %{time_total}' \
        --max-time 60 "$BASE/actuator/health" || echo "000 0")
    codigo=${respuesta%% *}
    tiempo=${respuesta##* }
    if [[ "$codigo" == "200" ]] && grep -q '"UP"' "$TMP_HEALTH"; then
        estado="UP"
        break
    fi
    log "Intento $intento/$INTENTOS: health respondió $codigo"
    if (( intento < INTENTOS )); then sleep "$ESPERA"; fi
done

if [[ "$estado" != "UP" ]]; then
    log "FALLA el backend no responde UP en $BASE/actuator/health"
    exit 1
fi
log "OK    health UP en ${tiempo}s"
if awk -v t="$tiempo" 'BEGIN { exit !(t > 1.5) }'; then
    log "WARN  el health tardó más de 1,5 s (¿el servicio estaba dormido?)"
fi

# 3. Las métricas no deben estar abiertas al público.
codigo=$(curl -s -o /dev/null -w '%{http_code}' --max-time 30 "$BASE/actuator/metrics" || echo 000)
if [[ "$codigo" == "401" ]]; then
    log "OK    /actuator/metrics protegido (401 sin token)"
else
    log "FALLA /actuator/metrics respondió $codigo sin token (debería ser 401)"
    problemas=$((problemas + 1))
fi

# 4. Métricas de negocio, solo si hay token.
metrica() {
    local url="$BASE/actuator/metrics/$1"
    [[ -n "${2:-}" ]] && url="$url?tag=$2"
    curl -s --max-time 30 -H "Authorization: Bearer $MONITOREO_TOKEN" "$url" \
        | grep -o '"value":[0-9.Ee+-]*' | head -1 | cut -d: -f2
}
if [[ -n "${MONITOREO_TOKEN:-}" ]]; then
    log "INFO  colaboradores activos: $(metrica piurago.colaboradores.activos || true)"
    log "INFO  reportes GPS desde el arranque: $(metrica piurago.reportes.gps || true)"
    log "INFO  logins fallidos desde el arranque: $(metrica piurago.auth.login resultado:fallido || true)"
    log "INFO  respuestas 5xx desde el arranque: $(metrica http.server.requests outcome:SERVER_ERROR || true)"
else
    log "INFO  sin MONITOREO_TOKEN: se omiten las métricas de negocio"
fi

if (( problemas > 0 )); then
    log "Resultado: $problemas problema(s)"
    exit 1
fi
log "Resultado: todo en orden"
