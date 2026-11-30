import 'package:latlong2/latlong.dart';

/// Zona donde funciona PiuraGo: Piura, Castilla, Veintiséis de Octubre y los
/// recorridos que salen de ellas (hasta Sullana por el norte). Un poco más
/// amplia que los paraderos y trazados cargados, para no dejar afuera a quien
/// está en el borde.
const _latSur = -5.40;
const _latNorte = -4.55;
const _lonOeste = -80.85;
const _lonEste = -80.15;

/// true si el punto cae en la zona donde funciona PiuraGo.
bool estaEnPiura(LatLng punto) =>
    punto.latitude >= _latSur &&
    punto.latitude <= _latNorte &&
    punto.longitude >= _lonOeste &&
    punto.longitude <= _lonEste;
