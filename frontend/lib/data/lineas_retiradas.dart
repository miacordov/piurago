import 'models/ruta.dart';

/// Líneas fuera de servicio: no se muestran en ninguna parte de la app
/// (Líneas, mapa, planificador, Congestión), aunque el backend aún las
/// devuelva. Sus datos se conservan por si vuelven a operar.
///
/// Se reconocen por su código o por su empresa, por si el backend escribe
/// distinto alguno de los dos.
const codigosFueraDeServicio = {'RD-10', 'RD-19'};
const empresasFueraDeServicio = ['bolognesi 6', 'corredor morado'];

bool codigoRetirado(String? codigo) =>
    codigosFueraDeServicio.contains(codigo?.trim().toUpperCase());

bool lineaRetirada(Ruta ruta) {
  final empresa = (ruta.empresa ?? '').toLowerCase();
  return codigoRetirado(ruta.codigo) ||
      empresasFueraDeServicio.any(empresa.contains);
}
