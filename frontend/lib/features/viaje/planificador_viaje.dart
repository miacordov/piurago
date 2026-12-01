import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../data/api/almacen_sesion.dart';
import '../../data/viajes/historial_viajes.dart';
import '../../data/models/eta.dart';
import '../../data/models/paradero.dart';
import '../../data/models/ruta.dart';
import '../../data/models/velocidades_congestion.dart';
import '../../data/rutas_repository.dart';
import 'busqueda_viaje.dart';
import 'reportador_gps.dart';

/// Campo del buscador que recibe el lugar elegido o el punto tocado en el mapa.
enum CampoViaje { desde, hasta }

/// Estados de la pantalla Planificar viaje.
enum EstadoViaje {
  /// Se están pidiendo las rutas y sus paraderos.
  cargando,

  /// Falta el origen o el destino.
  vacio,
  conResultados,

  /// Ninguna línea sirve, o el destino está tan cerca que conviene caminar
  /// (ver [PlanificadorViaje.muyCerca]).
  sinResultados,
  error,
}

/// Pasos de la guía de viaje. El pasajero avanza cada paso a mano: no se usa
/// el GPS ni se comparte la ubicación.
///
/// Con transbordo, después del primer "a bordo" viene [caminarAlTransbordo]
/// ("Baja en X", "Camina a Y") y se repiten [esperarBus] ("Sube a la línea
/// B") y [aBordo] con la segunda línea (ver [PlanificadorViaje.tramoEnCurso]).
enum PasoViaje {
  caminarAlParadero,
  esperarBus,
  aBordo,
  caminarAlTransbordo,
  caminarAlDestino,
  llegaste,
}

/// Aviso de la guía cuando el pasajero va a bordo y hay GPS.
enum AvisoBajada {
  /// El próximo paradero es donde se baja.
  proxima,

  /// Está a menos de [distanciaParaBajarseMetros] del paradero de bajada.
  aqui,
}

/// Distancia al paradero de bajada a la que se avisa "Bájate aquí" y se
/// marca solo "Ya llegué" a bordo.
const distanciaParaBajarseMetros = 150.0;

/// Distancia a la parada o al destino a la que el GPS marca "Ya llegué".
const distanciaLlegadaMetros = 60.0;

/// Velocidad desde la que se considera que el pasajero va en un vehículo
/// (unos 11 km/h; caminando se va a unos 5 km/h).
const velocidadBusMetrosPorSegundo = 3.0;

/// Estado del buscador "¿A dónde vas?". Pide las rutas y los paraderos de
/// todas ellas una sola vez (en paralelo) y los guarda en memoria. Primero se
/// pide el destino y luego el origen (si hay GPS, el origen es la ubicación
/// actual); con los dos, busca sola y elige la mejor línea. Solo depende de la interfaz RutasRepository.
class PlanificadorViaje extends ChangeNotifier {
  PlanificadorViaje(
    this._repository, {
    this.lugaresConocidos = const [],
    DateTime Function()? reloj,
    AlmacenSesion? almacen,
  }) : _reloj = reloj ?? relojPorDefecto,
       _almacen = almacen ?? AlmacenSesionMemoria(),
       _calles = [
         for (final l in lugaresConocidos)
           if (l.tipo == TipoLugar.calle) l,
       ];

  /// Dónde se recuerda si el pasajero eligió compartir su ubicación.
  final AlmacenSesion _almacen;
  static const _claveCompartir = 'piurago.compartirUbicacion';

  /// Base propia de calles y lugares de Piura que se suma a los paraderos
  /// en las sugerencias (lib/data/lugares/lugares_piura.dart).
  final List<Lugar> lugaresConocidos;
  final List<Lugar> _calles;

  final RutasRepository _repository;

  /// Hora actual, para saber qué líneas atienden.
  final DateTime Function() _reloj;

  /// Reloj que usan los planificadores creados sin uno propio. Las pruebas
  /// lo fijan (test/flutter_test_config.dart) para no depender de la hora
  /// en que se corren.
  static DateTime Function() relojPorDefecto = DateTime.now;

  List<Ruta> _rutas = const [];
  Map<int, List<Paradero>> _paraderos = const {};
  Map<int, List<LatLng>> _trazados = const {};

  /// Velocidades de congestión de la franja, pedidas una vez al cargar; null
  /// si el repositorio no las da o el backend no respondió (se usa 18 km/h).
  VelocidadesCongestion? _velocidades;
  List<Lugar> _catalogo = const [];
  IndiceLugares _indice = IndiceLugares(const []);
  List<Lugar> _frecuentes = const [];
  bool _cargado = false;

  EstadoViaje _estado = EstadoViaje.cargando;
  Lugar? _origen;
  Lugar? _destino;
  CampoViaje _campoActivo = CampoViaje.hasta;
  List<OpcionViaje> _opciones = const [];
  bool _muyCerca = false;
  OpcionViaje? _elegida;

  /// Próxima unidad de cada línea ya pedida (null si el backend no la dio)
  /// y las que se están pidiendo.
  final Map<int, Eta?> _etas = {};
  final Set<int> _pidiendoEta = {};

  /// El mapa se cerró: lo que llegue después ya no se muestra.
  bool _descartado = false;

  @override
  void dispose() {
    _descartado = true;
    _detenerCompartir();
    super.dispose();
  }

  /// Última posición del GPS del pasajero (null si no hay permiso o señal).
  LatLng? _ubicacionActual;

  /// true si el pasajero tocó el origen (lo eligió, lo borró o lo cambió):
  /// desde entonces el GPS ya no lo reemplaza, hasta [limpiar].
  bool _origenManual = false;
  PasoViaje? _paso;
  int? _restantes;
  AvisoBajada? _aviso;

  /// El pasajero eligió compartir su ubicación (opt-in). Apagado por defecto.
  bool _compartiendo = false;

  /// Reporta la posición al backend mientras se va a bordo y se comparte.
  ReportadorGpsColaborativo? _reportador;

  /// Se mostró/ debe mostrarse el agradecimiento al terminar de compartir.
  bool _agradecerCompartir = false;
  bool _pareceOtraLinea = false;

  /// Se llama una vez cada vez que aparece un aviso nuevo para bajarse (el
  /// mapa lo usa para vibrar y sonar).
  void Function(AvisoBajada aviso)? alAvisar;

  /// Se llama una sola vez al llegar al destino (el mapa muestra el modal
  /// "Viaje finalizado").
  void Function()? alLlegar;

  /// Último punto del GPS mientras se espera el bus, para saber si ya va
  /// dentro de la unidad (avanza por la ruta a velocidad de vehículo).
  ({LatLng punto, DateTime momento})? _ultimoPunto;

  /// Hay posición del GPS: la guía avanza sola al llegar.
  bool get tieneUbicacion => _ubicacionActual != null;

  /// Se llama al bajarse de cada bus (un tramo por línea), para el historial
  /// de viajes del registrado. No se llama si se sale del viaje a bordo.
  void Function(TramoTerminado tramo)? alTerminarTramo;

  EstadoViaje get estado => _estado;
  Lugar? get origen => _origen;
  Lugar? get destino => _destino;
  CampoViaje get campoActivo => _campoActivo;
  List<Lugar> get catalogo => _catalogo;

  /// Rutas ya cargadas (para elegir la línea al reportar un cambio).
  List<Ruta> get rutas => _rutas;

  /// Lugares por los que pasan más líneas, para elegirlos con un clic.
  List<Lugar> get frecuentes => _frecuentes;
  List<OpcionViaje> get opciones => _opciones;
  bool get muyCerca => _muyCerca;
  OpcionViaje? get elegida => _elegida;

  /// Paso actual de la guía, o null si no hay un viaje iniciado.
  PasoViaje? get paso => _paso;

  /// En qué línea va la guía: 0 la primera, 1 la segunda (con transbordo).
  int _tramo = 0;
  int get indiceTramo => _tramo;

  /// La línea de la guía en curso (la que se espera o en la que se va), o
  /// null si no hay línea elegida.
  TramoBus? get tramoEnCurso => _elegida?.tramos[_tramo];

  /// Pasos con número de la guía ("Llegaste" no cuenta): 4 en un viaje
  /// directo y 7 con transbordo.
  int get totalPasos => _elegida?.esTransbordo == true ? 7 : 4;

  /// Número del paso actual (1 a [totalPasos]); null sin viaje iniciado.
  int? get numeroPaso {
    final paso = _paso;
    if (paso == null) return null;
    if (_elegida?.esTransbordo != true) {
      return switch (paso) {
        PasoViaje.caminarAlParadero => 1,
        PasoViaje.esperarBus => 2,
        PasoViaje.aBordo => 3,
        PasoViaje.caminarAlTransbordo || PasoViaje.caminarAlDestino => 4,
        PasoViaje.llegaste => 5,
      };
    }
    final segundo = _tramo == 1 ? 3 : 0;
    return switch (paso) {
      PasoViaje.caminarAlParadero => 1,
      PasoViaje.esperarBus => 2 + segundo,
      PasoViaje.aBordo => 3 + segundo,
      PasoViaje.caminarAlTransbordo => 4,
      PasoViaje.caminarAlDestino => 7,
      PasoViaje.llegaste => 8,
    };
  }

  /// A bordo y con GPS: paraderos que faltan hasta el de bajada. Null si no
  /// se va a bordo o no hay ubicación.
  int? get paraderosRestantes => _restantes;

  /// A bordo y con GPS: aviso para bajarse, o null si todavía falta.
  AvisoBajada? get avisoBajada => _aviso;

  /// El pasajero está compartiendo su ubicación (opt-in).
  bool get compartiendo => _compartiendo;

  /// Compartió durante el viaje y conviene agradecérselo al terminar.
  bool get agradecerCompartir => _agradecerCompartir;

  /// true si el backend rechazó varios reportes seguidos por implausibles:
  /// la guía le pregunta al pasajero si cambió de línea.
  bool get pareceOtraLinea => _pareceOtraLinea;

  /// Enciende o apaga el compartir la ubicación (opt-in). Recuerda la elección
  /// en el almacenamiento. Si se apaga, deja de reportar; si se enciende a
  /// bordo y ya hay posición, reporta enseguida.
  void activarCompartir(bool valor) {
    _compartiendo = valor;
    _pareceOtraLinea = false;
    _almacen.guardar(_claveCompartir, valor ? '1' : '0');
    if (!valor) {
      _detenerCompartir();
    } else if (_paso == PasoViaje.aBordo) {
      final punto = _ubicacionActual;
      if (punto != null) _reportarUbicacion(punto);
    }
    notifyListeners();
  }

  /// Crea el reportador si corresponde (se comparte, hay línea elegida y el
  /// repositorio sabe enviar al backend).
  void _asegurarReportador() {
    if (_reportador != null) return;
    final repo = _repository;
    final tramo = tramoEnCurso;
    if (!_compartiendo || tramo == null) return;
    // Con los datos locales de respaldo (el backend no respondió) los idRuta no
    // son los del backend: no se envía nada para no ensuciar otra ruta.
    if (repo is! FuenteReportesGps || repo.esDemostracion) return;
    // Con transbordo se reporta con la línea en la que se va ahora.
    _reportador = ReportadorGpsColaborativo(
      repositorio: repo as FuenteReportesGps,
      idRuta: tramo.ruta.idRuta,
      reloj: _reloj,
      alParecerOtraLinea: () {
        _pareceOtraLinea = true;
        notifyListeners();
      },
    );
  }

  void _reportarUbicacion(LatLng punto) {
    _asegurarReportador();
    _reportador?.reportar(punto.latitude, punto.longitude);
  }

  /// Corta el reporte GPS. [agradecer] marca que hay que agradecer al pasajero
  /// (al bajar o llegar, no al apagar el interruptor ni al salir).
  void _detenerCompartir({bool agradecer = false}) {
    _pareceOtraLinea = false;
    final teniaReportador = _reportador != null;
    _reportador?.detener();
    _reportador = null;
    if (agradecer && teniaReportador) _agradecerCompartir = true;
  }

  /// Paraderos de una ruta ya cargados en memoria.
  List<Paradero> paraderosDe(int idRuta) =>
      _paraderos[idRuta] ?? const <Paradero>[];

  /// Recorrido por las calles de una ruta (vacío si no se conoce).
  List<LatLng> trazadoDe(int idRuta) => _trazados[idRuta] ?? const <LatLng>[];

  /// Lo que la combi recorre en [tramo]: de la subida a la bajada por su
  /// trazado o, si la línea no tiene trazado, en línea recta.
  List<LatLng> recorridoDe(TramoBus tramo) {
    final sube = posicionDe(tramo.sube);
    final baja = posicionDe(tramo.baja);
    final puntos = tramoDelTrazado(trazadoDe(tramo.ruta.idRuta), sube, baja);
    return puntos.isEmpty ? [sube, baja] : puntos;
  }

  List<Lugar> sugerencias(String consulta) => _indice.sugerir(consulta);

  /// Pide las rutas y los paraderos de todas ellas. Si ya se cargaron, no
  /// vuelve a pedirlos.
  Future<void> cargar() async {
    if (_cargado) return;
    _estado = EstadoViaje.cargando;
    notifyListeners();
    try {
      final rutas = await _repository.listar();
      final (listas, trazados, velocidades) = await (
        Future.wait(rutas.map((r) => _repository.paraderos(r.idRuta))),
        Future.wait(rutas.map((r) => _repository.trazado(r.idRuta))),
        _pedirVelocidades(),
      ).wait;
      _rutas = rutas;
      _velocidades = velocidades;
      _paraderos = {
        for (final (i, ruta) in rutas.indexed) ruta.idRuta: listas[i],
      };
      _trazados = {
        for (final (i, ruta) in rutas.indexed) ruta.idRuta: trazados[i],
      };
      // Primero los paraderos (por ahí pasan las líneas) y luego la base de
      // Piura, sin repetir un nombre que ya es paradero. El índice de la
      // base se arma una sola vez y se reutiliza al volver al mapa.
      final paraderos = construirCatalogo(_rutas, _paraderos);
      final nombres = {for (final l in paraderos) normalizar(l.nombre)};
      _indice = IndiceLugares.unir(
        IndiceLugares(paraderos),
        IndiceLugares.de(lugaresConocidos),
        excluir: (l) => nombres.contains(normalizar(l.nombre)),
      );
      _catalogo = _indice.lugares;
      _frecuentes = lugaresFrecuentes(_rutas, _paraderos);
      _cargado = true;
      // Recuerda si el pasajero ya había elegido compartir su ubicación.
      _compartiendo = await _almacen.leer(_claveCompartir) == '1';
      _estado = EstadoViaje.vacio;
      // Un viaje pedido antes de terminar de cargar (ver [planificar]).
      if (_origen != null && _destino != null) _actualizar();
    } catch (_) {
      _estado = EstadoViaje.error;
    }
    notifyListeners();
  }

  Future<void> reintentar() => cargar();

  void activarCampo(CampoViaje campo) {
    if (_campoActivo == campo) return;
    _campoActivo = campo;
    notifyListeners();
  }

  void fijarOrigen(Lugar? lugar) {
    _origenManual = true;
    _origen = lugar;
    _actualizar();
  }

  /// Recibe la posición del GPS. Mientras el pasajero no elija otro origen,
  /// se usa como "Tu ubicación": así basta con escribir el destino. Con el
  /// destino ya elegido solo se guarda: el viaje buscado, la línea elegida
  /// y la guía no cambian mientras el pasajero camina.
  void usarUbicacionActual(LatLng punto) {
    _ubicacionActual = punto;
    if (_paso != null) {
      _guiarConGps(punto);
      notifyListeners();
      return;
    }
    if (_origenManual || _destino != null && _origen != null) return;
    final origen = _origen;
    if (origen != null && origen.posicion == punto) return;
    _origen = Lugar(nombreUbicacionActual, punto);
    _actualizar();
  }

  /// Busca el viaje de [origen] a [destino] de una vez (por ejemplo, "Ver
  /// alternativas" a un tramo congestionado). Si los datos todavía se están
  /// cargando, la búsqueda se hace al terminar.
  void planificar(Lugar origen, Lugar destino) {
    _origenManual = true;
    _origen = origen;
    _destino = destino;
    _actualizar();
  }

  void fijarDestino(Lugar? lugar) {
    _destino = lugar;
    _actualizar();
  }

  /// Asigna un punto tocado en el mapa al campo activo.
  void fijarPunto(LatLng punto) {
    final lugar = _nombrarPunto(punto);
    if (_campoActivo == CampoViaje.hasta) {
      _destino = lugar;
    } else {
      _origenManual = true;
      _origen = lugar;
    }
    _actualizar();
  }

  /// Nombre de un punto tocado: la calle conocida más cercana (a menos de
  /// [distanciaNombreCalleMetros]) o "Punto en el mapa". No usa la red.
  Lugar _nombrarPunto(LatLng punto) {
    Lugar? cercana;
    var mejor = distanciaNombreCalleMetros;
    for (final calle in _calles) {
      final d = distanciaMetros(punto, calle.posicion);
      if (d < mejor) {
        mejor = d;
        cercana = calle;
      }
    }
    if (cercana == null) return Lugar(nombrePuntoEnMapa, punto);
    return Lugar(
      'Cerca de ${cercana.nombre}',
      punto,
      tipo: TipoLugar.calle,
      detalle: cercana.detalle,
    );
  }

  void intercambiar() {
    _origenManual = true;
    final origen = _origen;
    _origen = _destino;
    _destino = origen;
    _actualizar();
  }

  /// Deja todo como al inicio: sin destino y, si se conoce, con la
  /// ubicación actual como origen.
  void limpiar() {
    _origenManual = false;
    final aqui = _ubicacionActual;
    _origen = aqui == null ? null : Lugar(nombreUbicacionActual, aqui);
    _destino = null;
    _actualizar();
  }

  void elegir(OpcionViaje opcion) {
    _elegida = opcion;
    notifyListeners();
  }

  /// Empieza la guía con la línea elegida.
  void iniciarViaje() {
    if (_elegida == null) return;
    _paso = PasoViaje.caminarAlParadero;
    _tramo = 0;
    _limpiarABordo();
    _agradecerCompartir = false;
    _inicioViaje = _reloj();
    _detenerCompartir();
    notifyListeners();
  }

  /// Momento en que arrancó el viaje, para la duración real del resumen.
  DateTime? _inicioViaje;

  /// Momento en que subió al bus del tramo en curso.
  DateTime? _inicioABordo;

  void _terminarTramo(TramoBus tramo) {
    final inicio = _inicioABordo;
    _inicioABordo = null;
    final aviso = alTerminarTramo;
    if (inicio == null || aviso == null) return;
    final minutos = _reloj().difference(inicio).inMinutes;
    aviso(
      TramoTerminado(
        idRuta: tramo.ruta.idRuta,
        idParaderoSubida: tramo.sube.idEnElBackend,
        idParaderoBajada: tramo.baja.idEnElBackend,
        partida: _origen,
        llegada: _destino,
        minutos: minutos < 1 ? 1 : minutos,
      ),
    );
  }

  /// Minutos transcurridos desde que arrancó el viaje (null si no hay viaje).
  int? get duracionMinutos {
    final inicio = _inicioViaje;
    if (inicio == null) return null;
    final m = _reloj().difference(inicio).inMinutes;
    return m < 1 ? 1 : m;
  }

  /// Arranca la guía directamente en el paso "a bordo" para [ruta], como cuando
  /// se entra por Empresas > Ver en mapa y el pasajero ya está en la combi. El
  /// paradero de subida es el primero y el de bajada el elegido (o el último).
  void iniciarABordoDeLinea(
    Ruta ruta,
    List<Paradero> paraderos, {
    Paradero? bajada,
  }) {
    if (paraderos.isEmpty) return;
    final sube = paraderos.first;
    final baja = bajada ?? paraderos.last;
    final iBaja = paraderos.indexOf(baja);
    final intermedios = iBaja > 1
        ? paraderos.sublist(1, iBaja)
        : const <Paradero>[];
    _paraderos = {..._paraderos, ruta.idRuta: paraderos};
    // Origen y destino aproximados (subida y bajada) para que la guía muestre
    // nombres aunque se entre directamente a bordo, sin planificar.
    _origen = Lugar(sube.nombre, LatLng(sube.latitud, sube.longitud));
    _destino = Lugar(baja.nombre, LatLng(baja.latitud, baja.longitud));
    _elegida = OpcionViaje(
      ruta: ruta,
      sube: sube,
      baja: baja,
      metrosSubida: 0,
      metrosBajada: 0,
      paraderosIntermedios: intermedios,
    );
    _opciones = [_elegida!];
    _paso = PasoViaje.aBordo;
    _tramo = 0;
    _agradecerCompartir = false;
    _inicioViaje = _reloj();
    _inicioABordo = _inicioViaje;
    _limpiarABordo();
    _detenerCompartir();
    final aqui = _ubicacionActual;
    if (aqui != null) {
      _seguirABordo(aqui);
      if (_compartiendo) _reportarUbicacion(aqui);
    }
    notifyListeners();
  }

  /// Durante el viaje, el GPS avanza la guía solo: "Ya llegué" al llegar a
  /// la parada, a la bajada o al destino, y "Ya subí" cuando avanza por la
  /// ruta a velocidad de vehículo. Encadena pasos (por ejemplo, si la bajada
  /// ya es el destino, termina el viaje).
  void _guiarConGps(LatLng punto) {
    for (var vuelta = 0; vuelta < 4; vuelta++) {
      final paso = _paso;
      final tramo = tramoEnCurso;
      final elegida = _elegida;
      if (paso == null || tramo == null || elegida == null) return;
      final avanzar = switch (paso) {
        PasoViaje.caminarAlParadero => _llego(punto, posicionDe(tramo.sube)),
        PasoViaje.caminarAlTransbordo => _llego(
          punto,
          posicionDe(elegida.tramos[1].sube),
        ),
        PasoViaje.esperarBus => _vaEnElBus(punto, tramo),
        PasoViaje.aBordo => _llegoABordo(punto, reportar: vuelta == 0),
        PasoViaje.caminarAlDestino =>
          _destino != null && _llego(punto, _destino!.posicion),
        PasoViaje.llegaste => false,
      };
      if (!avanzar) return;
      avanzarPaso();
    }
  }

  bool _llego(LatLng punto, LatLng lugar) =>
      distanciaMetros(punto, lugar) <= distanciaLlegadaMetros;

  /// A bordo: cuenta los paraderos y avisa; true al llegar a la bajada.
  bool _llegoABordo(LatLng punto, {required bool reportar}) {
    _seguirABordo(punto);
    if (reportar && _compartiendo) _reportarUbicacion(punto);
    return _aviso == AvisoBajada.aqui;
  }

  /// true si, desde el punto anterior, el pasajero avanzó hacia su bajada,
  /// cerca de la línea y a velocidad de vehículo: ya va dentro de la unidad.
  bool _vaEnElBus(LatLng punto, TramoBus tramo) {
    final ahora = _reloj();
    final previo = _ultimoPunto;
    _ultimoPunto = (punto: punto, momento: ahora);
    if (previo == null) return false;
    final segundos = ahora.difference(previo.momento).inMilliseconds / 1000;
    if (segundos <= 0) return false;
    final baja = posicionDe(tramo.baja);
    final seAcerca =
        distanciaMetros(punto, baja) < distanciaMetros(previo.punto, baja) - 50;
    final rapido =
        distanciaMetros(previo.punto, punto) / segundos >=
        velocidadBusMetrosPorSegundo;
    return seAcerca && rapido && _cercaDeLaLinea(punto, tramo);
  }

  bool _cercaDeLaLinea(LatLng punto, TramoBus tramo) {
    for (final p in [tramo.sube, ...tramo.paraderosIntermedios, tramo.baja]) {
      if (distanciaMetros(punto, posicionDe(p)) <= 200) return true;
    }
    for (final p in recorridoDe(tramo)) {
      if (distanciaMetros(punto, p) <= 80) return true;
    }
    return false;
  }

  void avanzarPaso() {
    final paso = _paso;
    if (paso == null || paso == PasoViaje.llegaste) return;
    _ultimoPunto = null;
    final tramoAntes = tramoEnCurso;
    final transbordo = _elegida?.esTransbordo == true;
    _paso = switch (paso) {
      PasoViaje.caminarAlParadero => PasoViaje.esperarBus,
      PasoViaje.esperarBus => PasoViaje.aBordo,
      PasoViaje.aBordo when transbordo && _tramo == 0 =>
        PasoViaje.caminarAlTransbordo,
      PasoViaje.aBordo => PasoViaje.caminarAlDestino,
      PasoViaje.caminarAlTransbordo => PasoViaje.esperarBus,
      PasoViaje.caminarAlDestino => PasoViaje.llegaste,
      PasoViaje.llegaste => PasoViaje.llegaste,
    };
    if (paso == PasoViaje.caminarAlTransbordo) _tramo = 1;
    _limpiarABordo();
    // Al bajar (se deja el paso "a bordo") se detiene el reporte y se agradece.
    if (paso == PasoViaje.aBordo && _paso != PasoViaje.aBordo) {
      _detenerCompartir(agradecer: true);
      if (tramoAntes != null) _terminarTramo(tramoAntes);
    }
    if (paso != PasoViaje.aBordo && _paso == PasoViaje.aBordo) {
      _inicioABordo = _reloj();
    }
    final aqui = _ubicacionActual;
    if (_paso == PasoViaje.aBordo && aqui != null) {
      _seguirABordo(aqui);
      if (_compartiendo) _reportarUbicacion(aqui);
    }
    notifyListeners();
    if (_paso == PasoViaje.llegaste) alLlegar?.call();
  }

  void salirDelViaje() {
    _ultimoPunto = null;
    _paso = null;
    _limpiarABordo();
    _detenerCompartir();
    notifyListeners();
  }

  void _limpiarABordo() {
    _restantes = null;
    _aviso = null;
  }

  /// A bordo: el paradero de la línea más cercano a [punto] dice cuántos
  /// faltan. Avisa "en la próxima" cuando falta uno y "aquí" cerca del de
  /// bajada; cada aviso se da una sola vez y no vuelve atrás.
  void _seguirABordo(LatLng punto) {
    final o = tramoEnCurso;
    if (o == null) return;
    final camino = [o.sube, ...o.paraderosIntermedios, o.baja];
    var cercano = 0;
    var mejor = double.infinity;
    for (final (i, p) in camino.indexed) {
      final d = distanciaMetros(punto, posicionDe(p));
      if (d < mejor) {
        mejor = d;
        cercano = i;
      }
    }
    final cerca =
        distanciaMetros(punto, posicionDe(o.baja)) <=
        distanciaParaBajarseMetros;
    final restantes = cerca ? 0 : camino.length - 1 - cercano;
    _restantes = restantes;
    final aviso = cerca
        ? AvisoBajada.aqui
        : restantes <= 1
        ? AvisoBajada.proxima
        : null;
    final anterior = _aviso;
    if (aviso == null || (anterior != null && aviso.index <= anterior.index)) {
      return;
    }
    _aviso = aviso;
    alAvisar?.call(aviso);
  }

  /// Después de cualquier cambio de origen o destino: pasa al campo que
  /// falta (primero el destino) y, si están los dos, busca y elige la mejor
  /// línea.
  void _actualizar() {
    _paso = null;
    _limpiarABordo();
    if (_destino == null) {
      _campoActivo = CampoViaje.hasta;
    } else if (_origen == null) {
      _campoActivo = CampoViaje.desde;
    }
    final origen = _origen;
    final destino = _destino;
    if (!_cargado || origen == null || destino == null) {
      _opciones = const [];
      _muyCerca = false;
      _elegida = null;
      if (_cargado) _estado = EstadoViaje.vacio;
    } else {
      final resultado = buscarOpciones(
        origen: origen.posicion,
        destino: destino.posicion,
        rutas: _rutas,
        paraderos: _paraderos,
        trazados: _trazados,
        ahora: _reloj(),
        velocidades: _velocidades,
      );
      _opciones = [
        for (final o in resultado.opciones) o.conEta(_etas[o.ruta.idRuta]),
      ];
      _muyCerca = resultado.muyCerca;
      _elegida = _opciones.firstOrNull;
      _pedirEtas();
      _estado = _opciones.isEmpty
          ? EstadoViaje.sinResultados
          : EstadoViaje.conResultados;
    }
    notifyListeners();
  }

  /// Velocidades de la franja de ahora, en un solo pedido. Si fallan, la
  /// búsqueda sigue con la velocidad por defecto.
  Future<VelocidadesCongestion?> _pedirVelocidades() async {
    final repo = _repository;
    if (repo is! FuenteCongestion) return null;
    try {
      return await (repo as FuenteCongestion).velocidadesCongestion();
    } catch (_) {
      return null;
    }
  }

  /// Pide al backend la próxima unidad de las líneas que sirven y que aún no
  /// se pidieron; al llegar, se suma a la espera de cada opción.
  Future<void> _pedirEtas() async {
    final repo = _repository;
    if (repo is! FuenteEta) return;
    final fuente = repo as FuenteEta;
    final ids = [
      for (final o in _opciones)
        if (!_etas.containsKey(o.ruta.idRuta) &&
            _pidiendoEta.add(o.ruta.idRuta))
          o.ruta.idRuta,
    ];
    if (ids.isEmpty) return;
    // Un pedido que falla no se guarda: se vuelve a pedir en la próxima
    // búsqueda.
    final etas = await Future.wait(
      ids.map(
        (id) => fuente
            .eta(id)
            .then<(bool, Eta?)>((eta) => (true, eta))
            .catchError((Object _) => (false, null)),
      ),
    );
    for (final (i, id) in ids.indexed) {
      final (llego, eta) = etas[i];
      if (llego) _etas[id] = eta;
      _pidiendoEta.remove(id);
    }
    if (_descartado) return;
    // Con la espera real el orden puede cambiar; la elegida se mantiene para
    // no mover lo que el pasajero está mirando.
    final elegida = _elegida?.ruta.idRuta;
    _opciones = [for (final o in _opciones) o.conEta(_etas[o.ruta.idRuta])]
      ..sort(compararOpciones);
    _elegida = _opciones.where((o) => o.ruta.idRuta == elegida).firstOrNull;
    notifyListeners();
  }
}
