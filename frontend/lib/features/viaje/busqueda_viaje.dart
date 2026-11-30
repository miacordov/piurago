import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../data/lugares/indice_lugares.dart';
import '../../data/models/eta.dart';
import '../../data/models/lugar.dart';
import '../../data/models/paradero.dart';
import '../../data/models/resumen_congestion.dart';
import '../../data/models/ruta.dart';
import '../../data/models/velocidades_congestion.dart';

export '../../data/lugares/indice_lugares.dart';
export '../../data/models/lugar.dart';

/// Lógica del buscador "¿A dónde vas?". Es Dart puro (sin widgets): recibe
/// las rutas y sus paraderos tal como los entrega RutasRepository.
///
/// La búsqueda es por cercanía a los paraderos, no por el recorrido real:
/// las líneas son de ida y vuelta y el orden de los paraderos es aproximado,
/// así que no se filtra por sentido.

/// Lo máximo que se le pide caminar al pasajero hasta el paradero (y desde
/// el paradero de bajada hasta su destino), en metros por las calles: como
/// piuratransporta, una línea "llega" si pasa a 400 m o menos en línea recta.
const caminataMaximaMetros = 400 * factorCaminata;

/// Velocidad de una persona caminando: unos 4.8 km/h.
const velocidadCaminataMetrosPorMinuto = 80.0;

/// Velocidad media de una combi en Piura con paradas y tráfico (unos
/// 18 km/h), para estimar cuánto dura el tramo en bus cuando no hay datos de
/// congestión de la línea.
const velocidadBusMetrosPorMinuto = 300.0;

/// La misma velocidad por defecto, en km/h.
const velocidadBusPorDefectoKmh = 18.0;

/// Límites a la velocidad del histórico: más lento o más rápido que esto es
/// un dato raro (pocos viajes, GPS con ruido) y se recorta.
const velocidadBusMinimaKmh = 5.0;
const velocidadBusMaximaKmh = 40.0;

/// Las calles de Piura son una cuadrícula: caminando, la distancia real es
/// en promedio un 30 % mayor que la línea recta (entre 25 y 40 %).
const factorCaminata = 1.3;

/// Paraderos de dos líneas a esta distancia o menos (en línea recta) sirven
/// para hacer transbordo.
const distanciaTransbordoMetros = 250.0;

/// Minutos que se suman al ordenar una opción con transbordo.
const penalizacionTransbordoMinutos = 5;

/// Una opción con transbordo solo va antes que una directa si es al menos
/// esto más rápida.
const ventajaMinimaTransbordoMinutos = 10;

/// Opciones con transbordo que se ofrecen como máximo.
const maximoOpcionesConTransbordo = 3;

/// Si no hay ninguna opción, se vuelve a buscar con caminatas de hasta esto.
const caminataLargaMaximaMetros = 1200.0;

/// El bus no va en línea recta: el recorrido por las calles es, en
/// promedio, un 30 % más largo que la distancia entre paraderos.
const factorRecorridoBus = 1.3;

/// Si el origen y el destino están más cerca que esto, no se buscan líneas:
/// conviene ir caminando.
const distanciaParaCaminarMetros = 300.0;

/// Puntos más cercanos que esto se consideran el mismo al encuadrar el mapa.
const puntosIgualesMetros = 30.0;

/// Radio medio de la Tierra usado por la fórmula de Haversine.
const radioTierraMetros = 6371000.0;

/// Espera que se supone al ordenar las opciones cuando no se conoce la
/// frecuencia ni el ETA: la mitad de la frecuencia típica de las líneas de
/// Piura (unos 10 min). No se muestra: solo evita que una línea sin datos
/// parezca la más rápida.
const esperaSupuestaMinutos = 5;

/// Si el paradero queda más lejos que esto del trazado de su línea, el
/// trazado no se usa para medir el tramo en bus.
const paraderoFueraDelTrazadoMetros = 200.0;

/// Nombre de un punto tocado en el mapa lejos de toda calle conocida.
const nombrePuntoEnMapa = 'Punto en el mapa';

/// Nombre del origen cuando se toma del GPS del pasajero.
const nombreUbicacionActual = 'Tu ubicación';

/// Un punto tocado a menos de esta distancia del centro de una calle conocida
/// se llama "Cerca de {calle}".
const distanciaNombreCalleMetros = 250.0;

/// Distancia en línea recta entre dos puntos, en metros (fórmula de Haversine).
double distanciaMetros(LatLng a, LatLng b) {
  double radianes(double grados) => grados * math.pi / 180;
  final dLat = radianes(b.latitude - a.latitude);
  final dLon = radianes(b.longitude - a.longitude);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(radianes(a.latitude)) *
          math.cos(radianes(b.latitude)) *
          math.pow(math.sin(dLon / 2), 2);
  return 2 * radioTierraMetros * math.asin(math.min(1, math.sqrt(h)));
}

/// Minutos a pie para recorrer [metros], redondeados hacia arriba.
int minutosAPie(double metros) =>
    (metros / velocidadCaminataMetrosPorMinuto).ceil();

/// Indica si todos los puntos están prácticamente en el mismo lugar (o hay
/// uno solo): en ese caso basta centrar el mapa en vez de encuadrarlo.
bool puntosCasiIguales(List<LatLng> puntos) =>
    puntos.every((p) => distanciaMetros(puntos.first, p) < puntosIgualesMetros);

LatLng posicionDe(Paradero paradero) =>
    LatLng(paradero.latitud, paradero.longitud);

/// Paradero de [paraderos] más cercano a [punto]. La lista no puede estar vacía.
Paradero paraderoMasCercano(List<Paradero> paraderos, LatLng punto) {
  return paraderos.reduce(
    (mejor, p) =>
        distanciaMetros(posicionDe(p), punto) <
            distanciaMetros(posicionDe(mejor), punto)
        ? p
        : mejor,
  );
}

/// Lugares únicos (por nombre, sin distinguir mayúsculas ni tildes) a partir
/// de los paraderos de las rutas. Si un nombre se repite, se queda la
/// coordenada del primero.
List<Lugar> construirCatalogo(
  List<Ruta> rutas,
  Map<int, List<Paradero>> paraderos,
) {
  final lugares = <String, Lugar>{};
  for (final ruta in rutas) {
    for (final p in paraderos[ruta.idRuta] ?? const <Paradero>[]) {
      lugares.putIfAbsent(
        normalizar(p.nombre),
        () => Lugar(p.nombre, posicionDe(p), tipo: TipoLugar.paradero),
      );
    }
  }
  return lugares.values.toList();
}

/// Cantidad de "Destinos rápidos" (accesos de un clic).
const cantidadDestinosRapidos = 6;

/// Lugares por los que pasan más líneas activas (accesos de un clic), como
/// máximo [cantidadDestinosRapidos]. A igual número de líneas, en el orden en que
/// aparecen. Usa la coordenada del primer paradero con ese nombre.
List<Lugar> lugaresFrecuentes(
  List<Ruta> rutas,
  Map<int, List<Paradero>> paraderos,
) {
  final lineas = <String, Set<int>>{};
  for (final ruta in rutas.where((r) => r.activa)) {
    for (final p in paraderos[ruta.idRuta] ?? const <Paradero>[]) {
      lineas.putIfAbsent(normalizar(p.nombre), () => {}).add(ruta.idRuta);
    }
  }
  final catalogo = construirCatalogo(
    rutas,
    paraderos,
  ).where((l) => lineas.containsKey(normalizar(l.nombre))).toList();
  int cantidad(Lugar l) => lineas[normalizar(l.nombre)]!.length;
  // El orden de List.sort no es estable: se desempata por posición.
  final indices = {for (final (i, l) in catalogo.indexed) l: i};
  catalogo.sort((a, b) {
    final porLineas = cantidad(b).compareTo(cantidad(a));
    return porLineas != 0 ? porLineas : indices[a]!.compareTo(indices[b]!);
  });
  return catalogo.take(cantidadDestinosRapidos).toList();
}

/// Una línea (un tramo en bus) del viaje: dónde subir, dónde bajar y cómo
/// va el tráfico.
class TramoBus {
  const TramoBus({
    required this.ruta,
    required this.sube,
    required this.baja,
    this.metrosPorTrazado,
    this.paraderosIntermedios = const [],
    this.haciaDonde,
    this.velocidadKmh,
    this.nivelTrafico,
    this.tramoMasLento,
  });

  final Ruta ruta;
  final Paradero sube;
  final Paradero baja;

  /// Metros sobre el trazado de la línea, si se conoce (ver
  /// [metrosSobreTrazado]).
  final double? metrosPorTrazado;

  /// Paraderos entre [sube] y [baja] en el sentido del viaje (sin incluirlos).
  final List<Paradero> paraderosIntermedios;

  /// Terminal hacia el que va la unidad que hay que tomar (el letrero de la
  /// combi).
  final String? haciaDonde;

  /// Velocidad de la línea en esta franja según el histórico (de los tramos
  /// del viaje si se midieron), ya limitada entre [velocidadBusMinimaKmh] y
  /// [velocidadBusMaximaKmh]. Null si no hay datos: se usa
  /// [velocidadBusPorDefectoKmh] y el tiempo en bus es estimado.
  final double? velocidadKmh;

  /// Nivel de congestión de la línea en la franja, si se conoce.
  final NivelCongestion? nivelTrafico;

  /// Paradero donde empieza el tramo más lento del viaje (congestión alta),
  /// o null si ninguno lo es.
  final String? tramoMasLento;

  /// Sobre el trazado si se conoce; si no, la línea recta entre paraderos
  /// por [factorRecorridoBus] (aproximado).
  double get metrosEnBus =>
      metrosPorTrazado ??
      distanciaMetros(posicionDe(sube), posicionDe(baja)) * factorRecorridoBus;

  bool get tiempoEnBusEstimado => velocidadKmh == null;

  int get minutosEnBus {
    final kmh = velocidadKmh;
    final metrosPorMinuto = kmh == null
        ? velocidadBusMetrosPorMinuto
        : kmh * 1000 / 60;
    return (metrosEnBus / metrosPorMinuto).ceil();
  }

  int get minutosEnBusSinDatos =>
      (metrosEnBus / velocidadBusMetrosPorMinuto).ceil();
}

/// Una forma de hacer el viaje: una línea directa o dos con un transbordo
/// (modelo compuesto). Los campos de la primera línea ([ruta], [sube],
/// [baja]...) están en la opción misma; la segunda, en [segundoTramo].
class OpcionViaje {
  const OpcionViaje({
    required this.ruta,
    required this.sube,
    required this.baja,
    required this.metrosSubida,
    required this.metrosBajada,
    this.metrosPorTrazado,
    this.eta,
    this.paraderosIntermedios = const [],
    this.haciaDonde,
    this.fueraDeHorario = false,
    this.velocidadKmh,
    this.nivelTrafico,
    this.tramoMasLento,
    this.masRapidaPorMenosTrafico = false,
    this.segundoTramo,
    this.metrosTransbordo = 0,
    this.caminataLarga = false,
  });

  /// Primera (o única) línea del viaje.
  final Ruta ruta;
  final Paradero sube;

  /// Donde se baja de la primera línea; con transbordo no es el final del
  /// viaje (ver [bajaFinal]).
  final Paradero baja;

  /// Metros sobre el trazado de la primera línea, si se conoce.
  final double? metrosPorTrazado;

  /// Próxima unidad de la primera línea según el backend; null si no se
  /// pidió o no hay datos.
  final Eta? eta;

  /// Paraderos de la primera línea entre [sube] y [baja].
  final List<Paradero> paraderosIntermedios;

  /// Terminal hacia el que va la unidad de la primera línea.
  final String? haciaDonde;

  /// La línea no atiende a la hora de la búsqueda (ver [enServicio]).
  final bool fueraDeHorario;

  /// Velocidad de la primera línea en la franja (ver [TramoBus.velocidadKmh]).
  final double? velocidadKmh;

  /// Nivel de congestión de la primera línea en la franja, si se conoce.
  final NivelCongestion? nivelTrafico;

  /// Paradero donde empieza el tramo más lento de la primera línea.
  final String? tramoMasLento;

  /// Es la primera opción y gana por el tráfico: sin los datos de congestión
  /// habría ganado otra.
  final bool masRapidaPorMenosTrafico;

  /// La segunda línea, si hay transbordo (como máximo uno).
  final TramoBus? segundoTramo;

  /// Caminata entre la bajada de la primera línea y la subida de la segunda,
  /// por las calles ([factorCaminata] incluido).
  final double metrosTransbordo;

  /// Se buscó con la caminata relajada a [caminataLargaMaximaMetros]: hay que
  /// caminar más de lo normal.
  final bool caminataLarga;

  /// Caminata del origen al paradero de subida, por las calles.
  final double metrosSubida;

  /// Caminata del último paradero de bajada al destino, por las calles.
  final double metrosBajada;

  /// La misma opción con la próxima unidad [eta].
  OpcionViaje conEta(Eta? eta) => _copia(eta: eta);

  OpcionViaje _copia({
    required Eta? eta,
    bool? masRapidaPorMenosTrafico,
    bool? caminataLarga,
  }) => OpcionViaje(
    ruta: ruta,
    sube: sube,
    baja: baja,
    metrosSubida: metrosSubida,
    metrosBajada: metrosBajada,
    metrosPorTrazado: metrosPorTrazado,
    eta: eta,
    paraderosIntermedios: paraderosIntermedios,
    haciaDonde: haciaDonde,
    fueraDeHorario: fueraDeHorario,
    velocidadKmh: velocidadKmh,
    nivelTrafico: nivelTrafico,
    tramoMasLento: tramoMasLento,
    masRapidaPorMenosTrafico:
        masRapidaPorMenosTrafico ?? this.masRapidaPorMenosTrafico,
    segundoTramo: segundoTramo,
    metrosTransbordo: metrosTransbordo,
    caminataLarga: caminataLarga ?? this.caminataLarga,
  );

  /// La primera línea como tramo.
  TramoBus get primerTramo => TramoBus(
    ruta: ruta,
    sube: sube,
    baja: baja,
    metrosPorTrazado: metrosPorTrazado,
    paraderosIntermedios: paraderosIntermedios,
    haciaDonde: haciaDonde,
    velocidadKmh: velocidadKmh,
    nivelTrafico: nivelTrafico,
    tramoMasLento: tramoMasLento,
  );

  /// Las líneas del viaje, en orden: una o dos.
  List<TramoBus> get tramos => [primerTramo, ?segundoTramo];

  bool get esTransbordo => segundoTramo != null;

  /// Donde se baja al final (el paradero más cerca del destino).
  Paradero get bajaFinal => segundoTramo?.baja ?? baja;

  double get metrosTotales => metrosSubida + metrosTransbordo + metrosBajada;
  int get minutosSubida => minutosAPie(metrosSubida);
  int get minutosBajada => minutosAPie(metrosBajada);
  int get minutosTransbordo => minutosAPie(metrosTransbordo);

  /// La espera viene de unidades en vivo (pasajeros compartiendo el GPS).
  bool get esperaEnVivo => eta != null && !eta!.simulado;

  /// Cuánto tarda en venir la unidad de la primera línea: el ETA real si hay
  /// unidades en vivo; si no, la espera promedio (la mitad de la frecuencia);
  /// si tampoco se conoce la frecuencia, el ETA simulado del backend; si no, 0.
  int get minutosEspera {
    final eta = this.eta;
    if (eta != null && !eta.simulado) return eta.minutos;
    final frecuencia = ruta.frecuenciaMinutos;
    if (frecuencia != null) return (frecuencia / 2).ceil();
    return eta?.minutos ?? 0;
  }

  /// Espera de la segunda línea: la mitad de su frecuencia o, si no se
  /// conoce, [esperaSupuestaMinutos]. 0 sin transbordo.
  int get minutosEsperaSegundo {
    final segundo = segundoTramo;
    if (segundo == null) return 0;
    final frecuencia = segundo.ruta.frecuenciaMinutos;
    return frecuencia == null ? esperaSupuestaMinutos : (frecuencia / 2).ceil();
  }

  /// Tramo en bus de la primera línea.
  double get metrosEnBus => primerTramo.metrosEnBus;

  /// Algún tramo en bus no sale del histórico de su línea sino de
  /// [velocidadBusPorDefectoKmh].
  bool get tiempoEnBusEstimado => tramos.any((t) => t.tiempoEnBusEstimado);

  /// Minutos a bordo, sumando las dos líneas si hay transbordo.
  int get minutosEnBus => tramos.fold(0, (s, t) => s + t.minutosEnBus);

  int get _minutosEnBusSinDatos =>
      tramos.fold(0, (s, t) => s + t.minutosEnBusSinDatos);

  /// Minutos de más en bus por el tráfico de esta franja (0 si va igual o
  /// más rápido que lo normal).
  int get minutosDemoraPorTrafico =>
      math.max(0, minutosEnBus - _minutosEnBusSinDatos);

  /// Duración aproximada de todo el viaje, de puerta a puerta.
  int get minutosTotales =>
      minutosSubida +
      minutosEspera +
      minutosEnBus +
      minutosTransbordo +
      minutosEsperaSegundo +
      minutosBajada;

  /// Se conoce cuánto tarda en venir la unidad (ETA o frecuencia).
  bool get conoceEspera => eta != null || ruta.frecuenciaMinutos != null;

  /// Duración para ordenar: si no se conoce la espera, se suma
  /// [esperaSupuestaMinutos]; un transbordo suma
  /// [penalizacionTransbordoMinutos] (bajar, cruzar y volver a esperar).
  int get minutosParaOrdenar =>
      minutosTotales +
      (conoceEspera ? 0 : esperaSupuestaMinutos) +
      (esTransbordo ? penalizacionTransbordoMinutos : 0);

  /// [minutosParaOrdenar] sin los datos de congestión.
  int get _minutosParaOrdenarSinDatos =>
      minutosParaOrdenar - minutosEnBus + _minutosEnBusSinDatos;

  /// Suma de los pasajes de las líneas, o null si falta alguno.
  double? get pasaje {
    final primero = ruta.pasaje;
    final segundo = segundoTramo;
    if (segundo == null) return primero;
    final otro = segundo.ruta.pasaje;
    return primero == null || otro == null ? null : primero + otro;
  }

  int? get frecuenciaMinutos => ruta.frecuenciaMinutos;
  String? get empresa => ruta.empresa;
  String? get tipoServicio => ruta.tipoServicio;
}

/// Resultado de una búsqueda.
class ResultadoBusqueda {
  const ResultadoBusqueda(
    this.opciones, {
    this.muyCerca = false,
    this.caminataLarga = false,
  });

  /// Líneas que sirven, de la más conveniente a la menos conveniente.
  final List<OpcionViaje> opciones;

  /// El origen y el destino están a menos de [distanciaParaCaminarMetros].
  final bool muyCerca;

  /// No hubo opciones con la caminata normal: las [opciones] se buscaron
  /// hasta [caminataLargaMaximaMetros].
  final bool caminataLarga;
}

/// Busca las formas de hacer el viaje, ordenadas con [compararOpciones]:
/// 1. las líneas directas con paraderos a menos de [caminataMaximaMetros]
///    (por las calles) del origen y del destino;
/// 2. solo si ninguna línea va directo, dos líneas con un transbordo entre
///    paraderos a [distanciaTransbordoMetros] o menos (el pasajero no paga
///    dos pasajes si una sola combi lo lleva);
/// 3. si sigue sin haber nada, las directas con caminata hasta
///    [caminataLargaMaximaMetros], marcadas como caminata larga.
ResultadoBusqueda buscarOpciones({
  required LatLng origen,
  required LatLng destino,
  required List<Ruta> rutas,
  required Map<int, List<Paradero>> paraderos,
  Map<int, List<LatLng>> trazados = const {},
  DateTime? ahora,
  VelocidadesCongestion? velocidades,
}) {
  if (distanciaMetros(origen, destino) < distanciaParaCaminarMetros) {
    return const ResultadoBusqueda([], muyCerca: true);
  }
  // Lugares conocidos de todas las líneas: dan nombre a los puntos del
  // recorrido.
  final lugares = {
    for (final lista in paraderos.values)
      for (final p in lista) p.nombre: p,
  }.values.toList();
  final lineas = [
    for (final ruta in rutas)
      if (ruta.activa && (paraderos[ruta.idRuta]?.length ?? 0) >= 2)
        _Linea(
          ruta,
          paraderos[ruta.idRuta]!,
          trazados[ruta.idRuta] ?? const <LatLng>[],
          velocidades?.deRuta(ruta),
          lugares: lugares,
        ),
  ];
  bool fuera(Ruta ruta) => ahora != null && enServicio(ruta, ahora) == false;
  // Un bus que obliga a caminar tanto como ir a pie no lleva al destino.
  final aPie = metrosAPie(origen, destino);
  bool valeLaPena(OpcionViaje o) =>
      o.metrosSubida + o.metrosTransbordo + o.metrosBajada < aPie;

  final opciones = [
    for (final l in lineas)
      ?_mejorDirecta(l, origen, destino, caminataMaximaMetros, fuera(l.ruta)),
  ].where(valeLaPena).toList();
  if (opciones.isEmpty) {
    opciones.addAll(
      _conTransbordo(lineas, origen, destino, fuera).where(valeLaPena),
    );
  }
  if (opciones.isEmpty) {
    final largas = [
      for (final l in lineas)
        if (_mejorDirecta(
              l,
              origen,
              destino,
              caminataLargaMaximaMetros,
              fuera(l.ruta),
            )
            case final o?)
          if (valeLaPena(o)) o._copia(eta: null, caminataLarga: true),
    ];
    // Ni así: un transbordo con caminata larga.
    if (largas.isEmpty) {
      largas.addAll([
        for (final o in _conTransbordo(
          lineas,
          origen,
          destino,
          fuera,
          caminataMaxima: caminataLargaMaximaMetros,
        ))
          if (valeLaPena(o)) o._copia(eta: null, caminataLarga: true),
      ]);
    }
    largas.sort(compararOpciones);
    return ResultadoBusqueda(largas, caminataLarga: largas.isNotEmpty);
  }
  opciones.sort(compararOpciones);
  return ResultadoBusqueda(_marcarSiGanaPorTrafico(opciones));
}

/// Caminata por las calles entre dos puntos: la línea recta por
/// [factorCaminata].
double metrosAPie(LatLng a, LatLng b) => distanciaMetros(a, b) * factorCaminata;

/// Cada cuántos metros del recorrido hay un punto donde tomar la combi (en
/// Piura la combi para donde se le hace la seña, no solo en los paraderos).
const separacionPuntosMetros = 150.0;

/// Un punto del recorrido a menos de esto de un paradero conocido no se
/// agrega: se usa el paradero.
const puntoJuntoAParaderoMetros = 60.0;

/// Puntos (paraderos o del recorrido) más cercanos al origen y al destino
/// que se prueban por línea para elegir el mejor par (subida, bajada).
const puntosCandidatos = 12;

/// Un lugar conocido a esto o menos da nombre a un punto del recorrido
/// ("la esquina cerca de Open Plaza").
const lugarParaNombrarMetros = 600.0;

/// Un tramo en bus más largo que la línea recta por esto (más
/// [desvioExtraMetros]) es dar la vuelta a la línea: no se ofrece.
const factorDesvioMaximo = 2.0;
const desvioExtraMetros = 1000.0;

/// Densidad con la que se recorre el trazado para medir distancias.
const _pasoTrazadoMetros = 50.0;

/// Un recorrido largo que termina donde empieza es un circuito de ida y
/// vuelta (como los de PiuraTransporta): tiene sentido.
bool _esIdaYVuelta(List<LatLng> trazado, double largo) =>
    largo > 5000 && distanciaMetros(trazado.first, trazado.last) < 1500;

/// La parte del [trazado] que recorre la combi de [sube] a [baja], para
/// dibujar en el mapa solo el camino del viaje y no la línea entera. En un
/// circuito de ida y vuelta va siempre hacia adelante (si la bajada queda
/// atrás, pasa por el terminal); en un trazado de un solo sentido, un viaje
/// al revés recorre las mismas calles de vuelta. Vacío sin trazado.
List<LatLng> tramoDelTrazado(List<LatLng> trazado, LatLng sube, LatLng baja) {
  final denso = _densificar(trazado);
  if (denso.length < 2) return const [];
  int cercano(LatLng p) {
    var indice = 0;
    var mejor = double.infinity;
    for (final (i, q) in denso.indexed) {
      final d = distanciaMetros(p, q);
      if (d < mejor) {
        mejor = d;
        indice = i;
      }
    }
    return indice;
  }

  var largo = 0.0;
  for (var k = 1; k < denso.length; k++) {
    largo += distanciaMetros(denso[k - 1], denso[k]);
  }
  final i = cercano(sube);
  final j = cercano(baja);
  final List<LatLng> medio;
  if (j >= i) {
    medio = denso.sublist(i, j + 1);
  } else if (_esIdaYVuelta(denso, largo)) {
    medio = [...denso.sublist(i), ...denso.sublist(0, j + 1)];
  } else {
    medio = denso.sublist(j, i + 1).reversed.toList();
  }
  return [sube, ...medio, baja];
}

/// El trazado con puntos cada [_pasoTrazadoMetros] como mucho: así el punto
/// del trazado más cercano a un paradero está de verdad cerca.
List<LatLng> _densificar(List<LatLng> trazado) {
  if (trazado.length < 2) return trazado;
  final denso = <LatLng>[trazado.first];
  for (var i = 1; i < trazado.length; i++) {
    final a = trazado[i - 1];
    final b = trazado[i];
    final partes = (distanciaMetros(a, b) / _pasoTrazadoMetros).ceil();
    for (var k = 1; k <= partes; k++) {
      final t = k / partes;
      denso.add(
        LatLng(
          a.latitude + (b.latitude - a.latitude) * t,
          a.longitude + (b.longitude - a.longitude) * t,
        ),
      );
    }
  }
  return denso;
}

/// Una línea preparada para la búsqueda: sus paraderos conocidos, los
/// puntos de su recorrido donde se puede tomar la combi, el punto del
/// trazado más cercano a cada uno y los metros acumulados del trazado.
///
/// Con un recorrido de ida y vuelta (empieza y termina en el mismo lugar,
/// como los de PiuraTransporta) se respeta el sentido: si la bajada queda
/// "atrás" de la subida, el tramo da la vuelta completa.
class _Linea {
  _Linea(
    this.ruta,
    this.reales,
    List<LatLng> trazado,
    this.velocidad, {
    List<Paradero> lugares = const [],
  }) : trazado = _densificar(trazado) {
    if (this.trazado.length >= 2) {
      var suma = 0.0;
      _acumulado.add(0);
      for (var i = 1; i < this.trazado.length; i++) {
        suma += distanciaMetros(this.trazado[i - 1], this.trazado[i]);
        _acumulado.add(suma);
      }
      idaYVuelta = _esIdaYVuelta(this.trazado, suma);
      var lejos = 0.0;
      for (final (i, q) in this.trazado.indexed) {
        final d = distanciaMetros(this.trazado.first, q);
        if (d > lejos) {
          lejos = d;
          _vuelta = i;
        }
      }
    }
    // Con recorrido, solo sirven los paraderos que están sobre él.
    paraderos = [
      for (final p in reales)
        if (_acumulado.isEmpty || indiceEnTrazado(p) != null) p,
      ..._puntosDelRecorrido(lugares),
    ];
  }

  final Ruta ruta;

  /// Paraderos conocidos (del backend o de los datos locales).
  final List<Paradero> reales;

  /// Paraderos conocidos más los puntos del recorrido.
  late final List<Paradero> paraderos;
  final List<LatLng> trazado;
  final VelocidadLinea? velocidad;
  final _acumulado = <double>[];
  final _indiceEnTrazado = <int, int?>{};
  bool idaYVuelta = false;

  /// Índice del punto más lejano del inicio: ahí la combi da la vuelta.
  int _vuelta = 0;

  List<Paradero> _puntosDelRecorrido(List<Paradero> lugares) {
    if (_acumulado.isEmpty) return const [];
    final puntos = <Paradero>[];
    var siguiente = 0.0;
    for (final (i, q) in trazado.indexed) {
      if (_acumulado[i] < siguiente) continue;
      siguiente = _acumulado[i] + separacionPuntosMetros;
      final junto = reales.any(
        (p) => distanciaMetros(posicionDe(p), q) < puntoJuntoAParaderoMetros,
      );
      if (junto) continue;
      final id = -(ruta.idRuta * 100000 + i);
      _indiceEnTrazado[id] = i;
      puntos.add(
        Paradero(
          idParadero: id,
          nombre: _nombreDelPunto(q, lugares),
          latitud: q.latitude,
          longitud: q.longitude,
          ordenSecuencial: i,
          esPuntoDelRecorrido: true,
        ),
      );
    }
    return puntos;
  }

  String _nombreDelPunto(LatLng q, List<Paradero> lugares) {
    Paradero? cerca;
    var mejor = lugarParaNombrarMetros;
    for (final l in lugares) {
      final d = distanciaMetros(q, posicionDe(l));
      if (d <= mejor) {
        mejor = d;
        cerca = l;
      }
    }
    return cerca == null
        ? 'un punto del recorrido de la ${ruta.codigo ?? ruta.nombre}'
        : 'la esquina cerca de ${cerca.nombre}';
  }

  /// Índice del punto del trazado más cercano a [p], o null si no hay
  /// trazado o queda a más de [paraderoFueraDelTrazadoMetros].
  int? indiceEnTrazado(Paradero p) =>
      _indiceEnTrazado.putIfAbsent(p.idParadero, () {
        if (_acumulado.isEmpty) return null;
        final punto = posicionDe(p);
        var indice = 0;
        var mejor = double.infinity;
        for (final (i, q) in trazado.indexed) {
          final d = distanciaMetros(punto, q);
          if (d < mejor) {
            mejor = d;
            indice = i;
          }
        }
        return mejor <= paraderoFueraDelTrazadoMetros ? indice : null;
      });

  /// Metros sobre el trazado entre dos paraderos (ver [metrosSobreTrazado]).
  /// En un recorrido de ida y vuelta va siempre hacia adelante.
  double? metrosPorTrazado(Paradero a, Paradero b) {
    final i = indiceEnTrazado(a);
    final j = indiceEnTrazado(b);
    if (i == null || j == null) return null;
    if (!idaYVuelta) return (_acumulado[j] - _acumulado[i]).abs();
    return j >= i
        ? _acumulado[j] - _acumulado[i]
        : _acumulado.last - _acumulado[i] + _acumulado[j];
  }

  /// true si ir de [a] a [b] en esta línea es un desvío enorme (por ejemplo,
  /// dar la vuelta entera) comparado con la distancia en línea recta.
  bool esDesvio(Paradero a, Paradero b) {
    final metros = metrosPorTrazado(a, b);
    if (metros == null) return false;
    final recta = distanciaMetros(posicionDe(a), posicionDe(b));
    return metros > recta * factorDesvioMaximo + desvioExtraMetros;
  }

  /// Terminal hacia el que va la combi de [sube] a [baja]. En un recorrido
  /// de ida y vuelta, antes de la vuelta va hacia el final de la línea. Los
  /// trazados oficiales son de un solo sentido, así que un viaje "al revés"
  /// es la vuelta, no un error; sin trazado, manda el orden de los
  /// paraderos.
  String? haciaDonde(Paradero sube, Paradero baja) {
    final i = indiceEnTrazado(sube);
    final j = indiceEnTrazado(baja);
    if (idaYVuelta && i != null) {
      return i < _vuelta ? ruta.puntoFinal : ruta.puntoInicio;
    }
    final haciaElFinal = i != null && j != null && i != j
        ? i < j
        : sube.ordenSecuencial <= baja.ordenSecuencial;
    return haciaElFinal ? ruta.puntoFinal : ruta.puntoInicio;
  }

  /// El paradero conocido más cercano a un punto del recorrido; el mismo si
  /// ya es un paradero conocido.
  Paradero _real(Paradero p) {
    if (!p.esPuntoDelRecorrido || reales.isEmpty) return p;
    return reales.reduce(
      (a, b) =>
          distanciaMetros(posicionDe(a), posicionDe(p)) <=
              distanciaMetros(posicionDe(b), posicionDe(p))
          ? a
          : b,
    );
  }

  /// Paraderos conocidos por los que pasa la combi entre [sube] y [baja].
  List<Paradero> _intermedios(Paradero sube, Paradero baja) {
    if (!sube.esPuntoDelRecorrido && !baja.esPuntoDelRecorrido) {
      return paraderosEntre(reales, sube, baja);
    }
    final i = indiceEnTrazado(sube);
    final j = indiceEnTrazado(baja);
    if (i == null || j == null) return const [];
    final daLaVuelta = idaYVuelta && j < i;
    bool entre(int k) =>
        daLaVuelta ? k > i || k < j : k > math.min(i, j) && k < math.max(i, j);
    int orden(int k) => daLaVuelta && k < j ? k + trazado.length : k;
    final conIndice = [
      for (final p in reales)
        if (indiceEnTrazado(p) case final k? when entre(k)) (p, k),
    ]..sort((a, b) => orden(a.$2).compareTo(orden(b.$2)));
    final lista = [for (final (p, _) in conIndice) p];
    return !idaYVuelta && j < i ? lista.reversed.toList() : lista;
  }

  TramoBus tramo(Paradero sube, Paradero baja) {
    final trafico = _traficoDelViaje(
      velocidad,
      reales,
      _real(sube),
      _real(baja),
    );
    return TramoBus(
      ruta: ruta,
      sube: sube,
      baja: baja,
      metrosPorTrazado: metrosPorTrazado(sube, baja),
      paraderosIntermedios: _intermedios(sube, baja),
      haciaDonde: haciaDonde(sube, baja),
      velocidadKmh: trafico?.kmh,
      nivelTrafico: trafico?.nivel,
      tramoMasLento: trafico?.tramoMasLento,
    );
  }

  /// Los [puntosCandidatos] puntos más cercanos a [punto] a los que se llega
  /// caminando [maximo] metros o menos, con esa caminata.
  List<(Paradero, double)> cercanos(LatLng punto, double maximo) {
    final candidatos = [
      for (final p in paraderos)
        if (metrosAPie(punto, posicionDe(p)) case final m when m <= maximo)
          (p, m),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return candidatos.take(puntosCandidatos).toList();
  }
}

/// Opción directa con [tramo] armado como primera (y única) línea.
OpcionViaje _opcion(
  TramoBus tramo, {
  required double metrosSubida,
  required double metrosBajada,
  required bool fueraDeHorario,
  TramoBus? segundo,
  double metrosTransbordo = 0,
}) => OpcionViaje(
  ruta: tramo.ruta,
  sube: tramo.sube,
  baja: tramo.baja,
  metrosSubida: metrosSubida,
  metrosBajada: metrosBajada,
  metrosPorTrazado: tramo.metrosPorTrazado,
  paraderosIntermedios: tramo.paraderosIntermedios,
  haciaDonde: tramo.haciaDonde,
  fueraDeHorario: fueraDeHorario,
  velocidadKmh: tramo.velocidadKmh,
  nivelTrafico: tramo.nivelTrafico,
  tramoMasLento: tramo.tramoMasLento,
  segundoTramo: segundo,
  metrosTransbordo: metrosTransbordo,
);

/// El mejor par (sube, baja) de la línea entre los [puntosCandidatos]
/// más cercanos al origen y al destino: el que minimiza caminata más bus.
OpcionViaje? _mejorDirecta(
  _Linea linea,
  LatLng origen,
  LatLng destino,
  double caminataMaxima,
  bool fueraDeHorario,
) {
  OpcionViaje? mejor;
  int costo(OpcionViaje o) =>
      o.minutosSubida + o.minutosEnBus + o.minutosBajada;
  for (final (sube, metrosSubida) in linea.cercanos(origen, caminataMaxima)) {
    for (final (baja, metrosBajada) in linea.cercanos(
      destino,
      caminataMaxima,
    )) {
      if (sube.idParadero == baja.idParadero) continue;
      if (linea.esDesvio(sube, baja)) continue;
      final o = _opcion(
        linea.tramo(sube, baja),
        metrosSubida: metrosSubida,
        metrosBajada: metrosBajada,
        fueraDeHorario: fueraDeHorario,
      );
      final actual = mejor;
      if (actual == null ||
          costo(o) < costo(actual) ||
          costo(o) == costo(actual) && o.metrosTotales < actual.metrosTotales) {
        mejor = o;
      }
    }
  }
  return mejor;
}

/// Índice espacial de paraderos en celdas de unos
/// [distanciaTransbordoMetros] de lado: los vecinos de un punto están en su
/// celda o en las 8 de alrededor.
class _IndiceParaderos {
  _IndiceParaderos(Iterable<(_Linea, Paradero)> entradas) {
    for (final e in entradas) {
      _celdas.putIfAbsent(_clave(posicionDe(e.$2)), () => []).add(e);
    }
  }

  /// Grados de latitud de una celda (1° son unos 111 km).
  static const _grados = distanciaTransbordoMetros / 111000;
  final _celdas = <(int, int), List<(_Linea, Paradero)>>{};

  static (int, int) _clave(LatLng p) =>
      ((p.latitude / _grados).floor(), (p.longitude / _grados).floor());

  /// Paraderos a [distanciaTransbordoMetros] o menos (en línea recta) de [p].
  Iterable<(_Linea, Paradero)> cerca(LatLng p) sync* {
    final (fila, columna) = _clave(p);
    for (var df = -1; df <= 1; df++) {
      for (var dc = -1; dc <= 1; dc++) {
        for (final e in _celdas[(fila + df, columna + dc)] ?? const []) {
          if (distanciaMetros(p, posicionDe(e.$2)) <=
              distanciaTransbordoMetros) {
            yield e;
          }
        }
      }
    }
  }
}

/// Opciones con un transbordo: se sube a una línea A cerca del origen, se
/// baja en un paradero a [distanciaTransbordoMetros] o menos de uno de la
/// línea B y se baja de B cerca del destino. Por cada par (A, B) se queda
/// la combinación más rápida; se devuelven las [maximoOpcionesConTransbordo]
/// mejores.
List<OpcionViaje> _conTransbordo(
  List<_Linea> lineas,
  LatLng origen,
  LatLng destino,
  bool Function(Ruta) fueraDeHorario, {
  double caminataMaxima = caminataMaximaMetros,
}) {
  final subidas = <_Linea, (Paradero, double)>{
    for (final l in lineas) l: ?l.cercanos(origen, caminataMaxima).firstOrNull,
  };
  final bajadas = <_Linea, (Paradero, double)>{
    for (final l in lineas) l: ?l.cercanos(destino, caminataMaxima).firstOrNull,
  };
  if (subidas.isEmpty || bajadas.isEmpty) return const [];
  final indice = _IndiceParaderos([
    for (final l in bajadas.keys)
      for (final p in l.paraderos) (l, p),
  ]);

  final mejores = <(int, int), OpcionViaje>{};
  for (final MapEntry(key: a, value: (sube, metrosSubida)) in subidas.entries) {
    for (final bajaA in a.paraderos) {
      if (bajaA.idParadero == sube.idParadero) continue;
      if (a.esDesvio(sube, bajaA)) continue;
      for (final (b, subeB) in indice.cerca(posicionDe(bajaA))) {
        if (identical(a, b)) continue;
        final (bajaB, metrosBajada) = bajadas[b]!;
        if (subeB.idParadero == bajaB.idParadero) continue;
        if (b.esDesvio(subeB, bajaB)) continue;
        final o = _opcion(
          a.tramo(sube, bajaA),
          metrosSubida: metrosSubida,
          metrosBajada: metrosBajada,
          fueraDeHorario: fueraDeHorario(a.ruta) || fueraDeHorario(b.ruta),
          segundo: b.tramo(subeB, bajaB),
          metrosTransbordo: metrosAPie(posicionDe(bajaA), posicionDe(subeB)),
        );
        final clave = (a.ruta.idRuta, b.ruta.idRuta);
        final actual = mejores[clave];
        if (actual == null || compararOpciones(o, actual) < 0) {
          mejores[clave] = o;
        }
      }
    }
  }
  return (mejores.values.toList()..sort(compararOpciones))
      .take(maximoOpcionesConTransbordo)
      .toList();
}

/// Velocidad para el viaje de [sube] a [baja] en la [linea]: la de los
/// tramos medidos dentro del recorrido (promedio armónico: es el que da el
/// tiempo total cuando los tramos miden parecido) o, si no hay, la de la
/// línea completa; limitada entre [velocidadBusMinimaKmh] y
/// [velocidadBusMaximaKmh].
({double kmh, NivelCongestion? nivel, String? tramoMasLento})? _traficoDelViaje(
  VelocidadLinea? linea,
  List<Paradero> paraderos,
  Paradero sube,
  Paradero baja,
) {
  if (linea == null) return null;
  final desde = math.min(sube.ordenSecuencial, baja.ordenSecuencial);
  final hasta = math.max(sube.ordenSecuencial, baja.ordenSecuencial);
  final ordenDe = {for (final p in paraderos) p.idParadero: p.ordenSecuencial};
  final tramos = [
    for (final t in linea.tramos)
      if (ordenDe[t.idParaderoDesde] case final orden?
          when orden >= desde && orden < hasta && t.velocidadKmh > 0)
        t,
  ];
  double kmh;
  NivelCongestion? nivel = linea.nivel;
  String? tramoMasLento;
  if (tramos.isEmpty) {
    kmh = linea.velocidadKmh;
  } else {
    kmh = tramos.length / tramos.fold(0.0, (s, t) => s + 1 / t.velocidadKmh);
    nivel = kmh < 10
        ? NivelCongestion.alta
        : kmh < velocidadBusPorDefectoKmh
        ? NivelCongestion.media
        : NivelCongestion.baja;
    final lento = tramos.reduce(
      (a, b) => a.velocidadKmh <= b.velocidadKmh ? a : b,
    );
    if (lento.nivel == NivelCongestion.alta) tramoMasLento = lento.desde;
  }
  return (
    kmh: kmh.clamp(velocidadBusMinimaKmh, velocidadBusMaximaKmh),
    nivel: nivel,
    tramoMasLento: tramoMasLento,
  );
}

/// Marca la primera opción si gana por el tráfico: sin los datos de
/// congestión, otra que también atiende habría sido más rápida.
List<OpcionViaje> _marcarSiGanaPorTrafico(List<OpcionViaje> opciones) {
  if (opciones.length < 2) return opciones;
  final primera = opciones.first;
  if (primera.fueraDeHorario || primera.tiempoEnBusEstimado) return opciones;
  final otraGanabaSinTrafico = opciones
      .skip(1)
      .where((o) => !o.fueraDeHorario)
      .any(
        (o) =>
            o._minutosParaOrdenarSinDatos < primera._minutosParaOrdenarSinDatos,
      );
  if (!otraGanabaSinTrafico) return opciones;
  return [
    primera._copia(eta: primera.eta, masRapidaPorMenosTrafico: true),
    ...opciones.skip(1),
  ];
}

/// Tiempo con el que se ordena: [OpcionViaje.minutosParaOrdenar] y, con
/// transbordo, lo que falta para que solo le gane a una directa si es al
/// menos [ventajaMinimaTransbordoMinutos] más rápida.
int _claveDeOrden(OpcionViaje o) =>
    o.minutosParaOrdenar +
    (o.esTransbordo
        ? ventajaMinimaTransbordoMinutos - penalizacionTransbordoMinutos
        : 0);

/// Orden de las opciones: primero las que atienden a esta hora; luego la
/// más rápida de puerta a puerta ([_claveDeOrden]) y, a
/// igual tiempo, la de menos caminata, la más frecuente, la más barata (los
/// datos que faltan van al final) y por nombre.
int compararOpciones(OpcionViaje a, OpcionViaje b) {
  if (a.fueraDeHorario != b.fueraDeHorario) return a.fueraDeHorario ? 1 : -1;
  final porTiempo = _claveDeOrden(a).compareTo(_claveDeOrden(b));
  if (porTiempo != 0) return porTiempo;
  // A igual tiempo, mejor sin transbordo.
  if (a.esTransbordo != b.esTransbordo) return a.esTransbordo ? 1 : -1;
  final porCaminata = a.metrosTotales.compareTo(b.metrosTotales);
  if (porCaminata != 0) return porCaminata;
  final porFrecuencia = _compararNulosAlFinal(
    a.frecuenciaMinutos,
    b.frecuenciaMinutos,
  );
  if (porFrecuencia != 0) return porFrecuencia;
  final porPasaje = _compararNulosAlFinal(a.pasaje, b.pasaje);
  if (porPasaje != 0) return porPasaje;
  return a.ruta.nombre.compareTo(b.ruta.nombre);
}

int _compararNulosAlFinal(num? a, num? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return a.compareTo(b);
}

/// Metros que recorre la línea por su [trazado] entre los puntos del
/// trazado más cercanos a [desde] y a [hasta]. Las líneas son de ida y
/// vuelta y no se conoce el sentido, así que se mide el tramo entre esos
/// dos puntos. Devuelve null si no hay trazado o si alguno de los paraderos
/// queda a más de [paraderoFueraDelTrazadoMetros] de él.
double? metrosSobreTrazado(List<LatLng> trazado, LatLng desde, LatLng hasta) {
  if (trazado.length < 2) return null;
  int? masCercano(LatLng punto) {
    var indice = 0;
    var mejor = double.infinity;
    for (final (i, p) in trazado.indexed) {
      final d = distanciaMetros(punto, p);
      if (d < mejor) {
        mejor = d;
        indice = i;
      }
    }
    return mejor <= paraderoFueraDelTrazadoMetros ? indice : null;
  }

  final a = masCercano(desde);
  final b = masCercano(hasta);
  if (a == null || b == null) return null;
  final inicio = math.min(a, b);
  final fin = math.max(a, b);
  var metros = 0.0;
  for (var i = inicio; i < fin; i++) {
    metros += distanciaMetros(trazado[i], trazado[i + 1]);
  }
  return metros;
}

/// Paraderos de [paraderos] entre [sube] y [baja] (sin incluirlos), según
/// su orden en la línea y en el sentido del viaje: si se sube después de
/// donde se baja, se recorren al revés.
List<Paradero> paraderosEntre(
  List<Paradero> paraderos,
  Paradero sube,
  Paradero baja,
) {
  final ordenados = [...paraderos]
    ..sort((a, b) => a.ordenSecuencial.compareTo(b.ordenSecuencial));
  final i = ordenados.indexWhere((p) => p.idParadero == sube.idParadero);
  final j = ordenados.indexWhere((p) => p.idParadero == baja.idParadero);
  if (i < 0 || j < 0) return const [];
  return i < j
      ? ordenados.sublist(i + 1, j)
      : ordenados.sublist(j + 1, i).reversed.toList();
}

/// Si [ruta] atiende a la hora de [ahora], según su horario ("06:00–21:00",
/// con raya o guion; si el cierre es antes que la apertura, pasa la
/// medianoche). Devuelve null si no tiene horario o no se entiende.
bool? enServicio(Ruta ruta, DateTime ahora) {
  final horario = ruta.horario;
  if (horario == null) return null;
  final partes = RegExp(
    r'^\s*(\d{1,2}):(\d{2})\s*[–—-]\s*(\d{1,2}):(\d{2})\s*$',
  ).firstMatch(horario);
  if (partes == null) return null;
  int minutos(int grupo) =>
      int.parse(partes.group(grupo)!) * 60 +
      int.parse(partes.group(grupo + 1)!);
  final abre = minutos(1);
  final cierra = minutos(3);
  final hora = ahora.hour * 60 + ahora.minute;
  return abre <= cierra
      ? hora >= abre && hora <= cierra
      : hora >= abre || hora <= cierra;
}
