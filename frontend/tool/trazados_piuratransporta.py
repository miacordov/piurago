"""Recorrido completo (ida y vuelta) de las 20 líneas de PiuraTransporta.

Cada página https://piuratransporta.com/ruta/<slug> trae su recorrido por las
calles en `lineas[].tramos` ([longitud, latitud]). Este script lo extrae de
las páginas guardadas, lo simplifica (Douglas-Peucker, SIMPLIFICA_M) y escribe:
- docs/datos/trazados-piuratransporta.json (copia de referencia), y
- lib/data/trazados_piuratransporta.dart (lo que usa la app), por id de ruta
  de la app (docs/datos/rutas-piuratransporta.json).

Uso (desde frontend/):
    mkdir paginas && for s in $(slugs); do
      curl -sL -o paginas/$s.html https://piuratransporta.com/ruta/$s; sleep 1
    done
    python3 tool/trazados_piuratransporta.py paginas \\
        ../docs/datos/rutas-piuratransporta.json \\
        ../docs/datos/trazados-piuratransporta.json \\
        lib/data/trazados_piuratransporta.dart
    dart format lib/data/trazados_piuratransporta.dart
"""

import glob
import json
import math
import os
import sys
from datetime import date

SIMPLIFICA_M = 8


def metros(a, b):
    r = 6371000
    la1, lo1, la2, lo2 = map(math.radians, (a[1], a[0], b[1], b[0]))
    h = (math.sin((la2 - la1) / 2) ** 2
         + math.cos(la1) * math.cos(la2) * math.sin((lo2 - lo1) / 2) ** 2)
    return 2 * r * math.asin(math.sqrt(h))


def distancia_a_segmento(p, a, b):
    kx = 111320 * math.cos(math.radians(p[1]))
    ky = 110540
    ax, ay = (a[0] - p[0]) * kx, (a[1] - p[1]) * ky
    bx, by = (b[0] - p[0]) * kx, (b[1] - p[1]) * ky
    dx, dy = bx - ax, by - ay
    largo = dx * dx + dy * dy
    t = 0 if largo == 0 else max(0, min(1, -(ax * dx + ay * dy) / largo))
    return math.hypot(ax + t * dx, ay + t * dy)


def simplificar(puntos, tolerancia):
    if len(puntos) < 3:
        return puntos
    pila, conservar = [(0, len(puntos) - 1)], {0, len(puntos) - 1}
    while pila:
        i, j = pila.pop()
        peor, indice = 0, None
        for k in range(i + 1, j):
            d = distancia_a_segmento(puntos[k], puntos[i], puntos[j])
            if d > peor:
                peor, indice = d, k
        if indice is not None and peor > tolerancia:
            conservar.add(indice)
            pila += [(i, indice), (indice, j)]
    return [p for k, p in enumerate(puntos) if k in conservar]


def lineas_de(pagina):
    s = open(pagina, encoding='utf-8').read().replace('\\"', '"')
    i = s.find('"lineas":[')
    if i < 0:
        return []
    j = i + len('"lineas":')
    nivel = 0
    for k in range(j, len(s)):
        if s[k] == '[':
            nivel += 1
        elif s[k] == ']':
            nivel -= 1
            if nivel == 0:
                return json.loads(s[j:k + 1])
    return []


def main(carpeta, rutas_json, salida_json, salida_dart):
    rutas = json.load(open(rutas_json, encoding='utf-8'))['rutas']
    ids = {r['codigo']: r['idRuta'] for r in rutas}
    trazados = {}
    for pagina in sorted(glob.glob(os.path.join(carpeta, '*.html'))):
        for linea in lineas_de(pagina):
            codigo = linea['codigo']
            if codigo not in ids or codigo in trazados:
                continue
            puntos = [p for tramo in linea['tramos'] for p in tramo]
            puntos = simplificar(puntos, SIMPLIFICA_M)
            largo = sum(metros(puntos[k], puntos[k + 1])
                        for k in range(len(puntos) - 1))
            trazados[codigo] = {'idRuta': ids[codigo],
                                'largoKm': round(largo / 1000, 1),
                                'puntos': [[round(lat, 5), round(lon, 5)]
                                           for lon, lat in puntos]}
    faltan = sorted(set(ids) - set(trazados))
    if faltan:
        sys.exit(f'Faltan recorridos de: {", ".join(faltan)}')
    json.dump({'fuente': 'https://piuratransporta.com/rutas',
               'consultado': date.today().isoformat(),
               'nota': 'Recorrido completo de ida y vuelta, [latitud, longitud].',
               'rutas': dict(sorted(trazados.items()))},
              open(salida_json, 'w', encoding='utf-8'), ensure_ascii=False)
    with open(salida_dart, 'w', encoding='utf-8') as f:
        f.write("import 'package:latlong2/latlong.dart';\n\n"
                '// Recorrido completo (ida y vuelta) de las líneas de\n'
                '// PiuraTransporta (https://piuratransporta.com/rutas), consultado\n'
                f'// el {date.today().isoformat()}. Archivo generado por\n'
                '// tool/trazados_piuratransporta.py: no editar a mano.\n\n'
                '/// Recorrido completo (ida y vuelta) de cada línea, por id de ruta.\n'
                'const trazadosPiuraTransporta = <int, List<LatLng>>{\n')
        for codigo, t in sorted(trazados.items(), key=lambda e: e[1]['idRuta']):
            f.write(f"  // {codigo}: {t['largoKm']} km\n  {t['idRuta']}: [\n")
            for lat, lon in t['puntos']:
                f.write(f'    LatLng({lat}, {lon}),\n')
            f.write('  ],\n')
        f.write('};\n')
    for codigo, t in sorted(trazados.items()):
        print(f"{codigo:6} {len(t['puntos']):4} puntos {t['largoKm']:6} km")


if __name__ == '__main__':
    main(*sys.argv[1:5])
