import 'package:flutter/material.dart';

import '../shell/navegacion_app.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/eta.dart';
import '../../data/models/ruta.dart';
import '../../core/theme/app_motion.dart';

/// Fila compacta de una línea, con un tinte muy ligero del color de su bus:
/// la insignia con el código en los colores del bus, el nombre (y "Pasa por"
/// si la búsqueda coincidió con un lugar), y a la derecha la frecuencia o la
/// llegada (con un punto verde si es en vivo) y el pasaje. Tocarla abre la
/// línea en el mapa.
class RutaCard extends StatelessWidget {
  const RutaCard({
    super.key,
    required this.ruta,
    this.lugarCoincidente,
    this.eta,
  });

  final Ruta ruta;

  /// Próxima unidad según el backend: reemplaza a la frecuencia y, si es
  /// simulada, se indica "Tiempo estimado".
  final Eta? eta;

  /// Lugar que coincidió con la búsqueda ("Pasa por Mercado Modelo"). Si no
  /// hay, se muestran los primeros lugares por los que pasa.
  final String? lugarCoincidente;

  @override
  Widget build(BuildContext context) {
    // La empresa va en la cabecera de su grupo, no se repite en la fila.
    // Menos texto: los lugares solo cuando la búsqueda coincidió con uno.
    final pasaPor = lugarCoincidente != null
        ? 'Pasa por $lugarCoincidente'
        : null;
    final eta = this.eta;
    final enVivo = ruta.activa && eta != null && !eta.simulado;
    final (servicio, colorServicio) = !ruta.activa
        ? ('Fuera de servicio', AppColors.danger)
        : eta != null
        ? ('~${eta.minutos} min', AppColors.primary)
        : ruta.etaMinutos != null
        ? ('${ruta.etaMinutos} min', AppColors.primary)
        : ruta.frecuenciaMinutos != null
        ? ('cada ~${ruta.frecuenciaMinutos} min', AppColors.text)
        : (null, AppColors.text);
    final pasaje = ruta.pasaje;
    final bus = ColoresDeEmpresa.de(ruta.empresa);
    // Un tinte muy ligero del color del bus; las líneas sin servicio, grises.
    final fondo = ruta.activa
        ? Color.lerp(AppColors.surface, bus.colorDeMarca, 0.08)!
        : AppColors.background;
    final borde = ruta.activa
        ? bus.colorDeMarca.withValues(alpha: 0.22)
        : AppColors.border;

    return PresionSuave(
      child: Semantics(
        button: true,
        label: 'Ver ${ruta.codigo ?? ruta.nombre} en el mapa',
        child: Material(
          color: fondo,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: borde),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => abrirMapa(context, idRuta: ruta.idRuta),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
              child: Row(
                children: [
                  _Insignia(codigo: ruta.codigo ?? '—', colores: bus),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ruta.nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label,
                        ),
                        if (pasaPor != null)
                          Text(
                            pasaPor,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (servicio != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (enVivo) ...[
                                Container(
                                  key: const ValueKey('eta-en-vivo'),
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                              ],
                              Flexible(
                                child: Text(
                                  servicio,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: colorServicio,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (pasaje != null)
                          Text(
                            'S/ ${pasaje.toStringAsFixed(2)}',
                            maxLines: 1,
                            style: AppText.small,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Insignia con el código de la línea en los colores de su bus; si la
/// empresa tiene un segundo color, va como un filo abajo.
class _Insignia extends StatelessWidget {
  const _Insignia({required this.codigo, required this.colores});

  final String codigo;
  final ColoresDeEmpresa colores;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('insignia-ruta'),
      constraints: const BoxConstraints(minWidth: 52),
      height: 38,
      decoration: BoxDecoration(
        color: colores.fondo,
        borderRadius: BorderRadius.circular(10),
        border: colores.fondo == Colors.white
            ? Border.all(color: colores.texto.withValues(alpha: 0.35))
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                codigo,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: colores.texto,
                ),
              ),
            ),
          ),
          if (colores.filo case final filo?)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 4,
              child: ColoredBox(
                key: const ValueKey('filo-insignia'),
                color: filo,
              ),
            ),
        ],
      ),
    );
  }
}

/// Colores de la insignia de una línea: los de los buses de su empresa.
/// Solo se ponen los confirmados; las demás empresas usan el índigo de la
/// app hasta saber sus colores reales.
class ColoresDeEmpresa {
  const ColoresDeEmpresa(this.fondo, this.texto, {this.filo});

  final Color fondo;
  final Color texto;

  /// Segundo color del bus, como un filo bajo la insignia.
  final Color? filo;

  /// Color que identifica al bus: el fondo, o las letras si el fondo es
  /// blanco (Super Star).
  Color get colorDeMarca => fondo == Colors.white ? texto : fondo;

  static const solDePiura = ColoresDeEmpresa(
    Color(0xFFFFC72C),
    Color(0xFF1D3F94),
  );
  // Colores de las rayas de los buses: la insignia lleva el primero y el
  // filo, el segundo. Tabla de Mia, 01/12/2026.
  static const _azul = Color(0xFF1C4FD8);
  static const _verde = Color(0xFF2B8A3E);
  static const _amarillo = Color(0xFFFFC72C);
  static const _rojo = Color(0xFFD62828);
  static const _negro = Color(0xFF1F2328);

  static const _rosado = Color(0xFFE64980);
  static const _azulIntenso = Color(0xFF0B3FD1);

  // Lo que dijo Mia manda: Nueva Alternativa rosada, Super Star blanco con
  // azul bien azul, Sicán rojo, amarillo y blanco, Guadalupe verde, Urban
  // verde y amarillo, EMUTSA rojo y blanco.
  static const nuevaAlternativa = ColoresDeEmpresa(_rosado, Colors.white);
  static const superStar = ColoresDeEmpresa(
    Colors.white,
    _azulIntenso,
    filo: _azulIntenso,
  );
  static const sican = ColoresDeEmpresa(_rojo, Colors.white, filo: _amarillo);
  static const guadalupe = ColoresDeEmpresa(_verde, Colors.white);
  static const urban = ColoresDeEmpresa(_verde, _amarillo);
  static const emutsa = ColoresDeEmpresa(_rojo, Colors.white);

  // La tabla que pegó completa las empresas que no nombró.
  static const elPiuranito = ColoresDeEmpresa(
    _verde,
    Colors.white,
    filo: _amarillo,
  );
  static const cruceroDelNorte = ColoresDeEmpresa(
    _azul,
    Colors.white,
    filo: _rojo,
  );
  static const olasDelPacifico = ColoresDeEmpresa(
    _azul,
    Colors.white,
    filo: _negro,
  );
  static const emtrubapi = ColoresDeEmpresa(_rojo, Colors.white, filo: _verde);
  static const rutasDelNorte = ColoresDeEmpresa(_verde, Colors.white);
  static const santoToribio = ColoresDeEmpresa(
    _rojo,
    Colors.white,
    filo: _amarillo,
  );
  static const predeterminado = ColoresDeEmpresa(
    AppColors.primary,
    Colors.white,
  );

  /// Por empresa, con el nombre en minúsculas y sin tildes. "Nueva
  /// Alternativa" cubre también a "Nueva Alternativa del Norte".
  static const _porEmpresa = {
    'sol de piura': solDePiura,
    'piuranito': elPiuranito,
    'crucero del norte': cruceroDelNorte,
    'emutsa': emutsa,
    'guadalupe': guadalupe,
    'super star': superStar,
    'olas del pacifico': olasDelPacifico,
    'nueva alternativa': nuevaAlternativa,
    'emtrubapi': emtrubapi,
    'rutas del norte': rutasDelNorte,
    'santo toribio': santoToribio,
    'sican': sican,
    'urban': urban,
  };

  static ColoresDeEmpresa de(String? empresa) {
    final nombre = _normalizar(empresa ?? '');
    for (final MapEntry(:key, :value) in _porEmpresa.entries) {
      if (nombre.contains(key)) return value;
    }
    return predeterminado;
  }

  static String _normalizar(String texto) {
    const tildes = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
    return texto.toLowerCase().split('').map((c) => tildes[c] ?? c).join();
  }
}

/// Colores de la ficha de una línea según su tono.
class ColoresDeTono {
  const ColoresDeTono(this.fondo, this.icono);

  final Color fondo;
  final Color icono;

  /// Todas las líneas con el mismo estilo índigo: el tono ya no las
  /// distingue (lo hacen el código y la empresa).
  static ColoresDeTono de(RutaTono tono) =>
      const ColoresDeTono(AppColors.indigoTile, AppColors.primary);
}
