import 'package:latlong2/latlong.dart';

import '../models/lugar.dart';
import 'lugares_piura.dart';

/// Lugares que OpenStreetMap tiene mal escritos o sin la sigla con la que
/// los busca la gente. Se mantienen a mano (lugares_piura.dart se genera) y
/// van primero en el buscador.
const lugaresCorregidos = <Lugar>[
  // En OpenStreetMap figura como "Universidad Técnológica del Perú - Piura".
  Lugar(
    'Universidad Tecnológica del Perú (UTP)',
    LatLng(-5.18264, -80.64070),
    tipo: TipoLugar.lugar,
    detalle: 'Av. Andrés Avelino Cáceres, El Trébol, Piura',
  ),
];

/// Base del buscador "¿A dónde vas?": los lugares corregidos y la base
/// generada de OpenStreetMap.
const lugaresDePiura = <Lugar>[...lugaresCorregidos, ...lugaresPiura];
