import 'package:flutter/material.dart';

import '../shell/navegacion_app.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models/eta.dart';
import '../../data/models/ruta.dart';

/// Fila de una línea en la lista de rutas: a la izquierda una franja con
/// los colores de los buses de su empresa (código y tipo de servicio); luego
/// el nombre, por dónde pasa y el pasaje, y a la derecha la frecuencia o la
/// llegada. Tocarla abre la línea en el mapa.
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
    final detalle = ruta.tipoServicio ?? '';
    final lugares = ruta.lugaresDestacados.isNotEmpty
        ? ruta.lugaresDestacados.take(3).join(' · ')
        : [ruta.puntoInicio, ruta.puntoFinal].whereType<String>().join(' → ');
    final pasaPor = lugarCoincidente != null
        ? 'Pasa por $lugarCoincidente'
        : lugares;
    final eta = this.eta;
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

    final franja = ColoresDeEmpresa.de(ruta.empresa);

    return Semantics(
      button: true,
      label: 'Ver ${ruta.codigo ?? ruta.nombre} en el mapa',
      child: Material(
        color: ruta.activa ? AppColors.surface : AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
        shadowColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => abrirMapa(context, idRuta: ruta.idRuta),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Franja con los colores de la empresa, como sus buses.
                SizedBox(
                  key: const ValueKey('franja-ruta'),
                  width: 66,
                  child: ColoredBox(
                    color: franja.fondo,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 10,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              ruta.codigo ?? '—',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: franja.texto,
                              ),
                            ),
                          ),
                          if (detalle.isNotEmpty)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                detalle.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: franja.texto.withValues(alpha: 0.85),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (franja.filo case final filo?)
                  SizedBox(
                    width: 5,
                    child: ColoredBox(
                      key: const ValueKey('filo-franja'),
                      color: filo,
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                ruta.nombre,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.label,
                              ),
                              if (pasaPor.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  pasaPor,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: lugarCoincidente != null
                                        ? AppColors.primary
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ],
                              if (pasaje != null) ...[
                                const SizedBox(height: 6),
                                _Etiqueta('S/ ${pasaje.toStringAsFixed(2)}'),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 110),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (servicio != null)
                                Text(
                                  servicio,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: colorServicio,
                                  ),
                                ),
                              if (eta != null && eta.simulado && ruta.activa)
                                const Text(
                                  'Tiempo estimado',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 20,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Etiqueta redondeada para el pasaje.
class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
    );
  }
}

/// Colores de la franja de una línea: los de los buses de su empresa.
/// Solo se ponen los confirmados; las demás empresas usan el índigo de la
/// app hasta saber sus colores reales.
class ColoresDeEmpresa {
  const ColoresDeEmpresa(this.fondo, this.texto, {this.filo});

  final Color fondo;
  final Color texto;

  /// Tercer color de la empresa, como un filo junto a la franja (o para que
  /// una franja blanca no se pierda en la tarjeta).
  final Color? filo;

  static const solDePiura = ColoresDeEmpresa(
    Color(0xFFFFC72C),
    Color(0xFF1D3F94),
  );
  // Colores de las rayas de los buses (casi todos son blancos): la franja
  // lleva el primero y el filo, el segundo. Tabla de Mia, 01/12/2026.
  static const _azul = Color(0xFF1C4FD8);
  static const _celeste = Color(0xFF1C9BD8);
  static const _verde = Color(0xFF2B8A3E);
  static const _amarillo = Color(0xFFFFC72C);
  static const _naranja = Color(0xFFF08C00);
  static const _rojo = Color(0xFFD62828);
  static const _guinda = Color(0xFF8B1E3F);
  static const _negro = Color(0xFF1F2328);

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
  static const emutsa = ColoresDeEmpresa(_azul, Colors.white, filo: _naranja);
  static const guadalupe = ColoresDeEmpresa(_guinda, Colors.white);
  static const superStar = ColoresDeEmpresa(_azul, Colors.white, filo: _rojo);
  static const olasDelPacifico = ColoresDeEmpresa(
    _azul,
    Colors.white,
    filo: _negro,
  );
  static const nuevaAlternativa = ColoresDeEmpresa(
    _verde,
    Colors.white,
    filo: _azul,
  );
  static const nuevaAlternativaDelNorte = ColoresDeEmpresa(
    _celeste,
    Colors.white,
    filo: _azul,
  );
  static const emtrubapi = ColoresDeEmpresa(_rojo, Colors.white, filo: _verde);
  static const rutasDelNorte = ColoresDeEmpresa(_verde, Colors.white);
  static const santoToribio = ColoresDeEmpresa(
    _rojo,
    Colors.white,
    filo: _amarillo,
  );
  static const sican = ColoresDeEmpresa(_azul, Colors.white, filo: _naranja);
  static const urban = ColoresDeEmpresa(_verde, Colors.white, filo: _naranja);
  static const predeterminado = ColoresDeEmpresa(
    AppColors.primary,
    Colors.white,
  );

  /// Por empresa, con el nombre en minúsculas y sin tildes. "Nueva
  /// Alternativa del Norte" va antes que "Nueva Alternativa".
  static const _porEmpresa = {
    'sol de piura': solDePiura,
    'piuranito': elPiuranito,
    'crucero del norte': cruceroDelNorte,
    'emutsa': emutsa,
    'guadalupe': guadalupe,
    'super star': superStar,
    'olas del pacifico': olasDelPacifico,
    'nueva alternativa del norte': nuevaAlternativaDelNorte,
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
