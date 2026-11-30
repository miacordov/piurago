import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'data/api/almacen_sesion.dart';
import 'data/api/auth_service.dart';
import 'data/api/http_rutas_repository.dart';
import 'data/lugares/buscador_lugares.dart';
import 'data/lugares/buscador_lugares_prueba.dart';
import 'data/lugares/lugares_corregidos.dart';
import 'data/lugares/mis_lugares.dart';
import 'data/lugares/photon_buscador_lugares.dart';
import 'data/rutas_repository.dart';
import 'data/viajes/comparto_mi_viaje.dart';
import 'data/viajes/historial_viajes.dart';
import 'features/viaje/avisame.dart';

/// Con --dart-define=DATOS_PRUEBA=true el buscador de lugares y rutas no usa la red.
const _datosPrueba = bool.fromEnvironment('DATOS_PRUEBA');

/// URL del backend Spring Boot de PiuraGo:
/// --dart-define=API_URL=http://localhost:8080
const _urlApi = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:8080',
);

/// Dirección del buscador de lugares (un servicio compatible con Photon):
/// --dart-define=GEOCODER_URL=https://...
const _urlBuscador = String.fromEnvironment(
  'GEOCODER_URL',
  defaultValue: PhotonBuscadorLugares.urlPublica,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final BuscadorLugares buscador = _datosPrueba
      ? const BuscadorLugaresPrueba()
      : PhotonBuscadorLugares(url: Uri.parse(_urlBuscador));

  // La sesión se guarda cifrada en el dispositivo y se recupera al abrir.
  final authService = AuthService(
    baseUrl: Uri.parse(_urlApi),
    almacen: AlmacenSesionSegura(),
  );
  await authService.restaurarSesion();
  final RutasRepository rutasRepo = _datosPrueba
      ? const FakeRutasRepository()
      : HttpRutasRepository(
          baseUrl: Uri.parse(_urlApi),
          authService: authService,
          fallback: const FakeRutasRepository(),
        );

  // "Mis lugares": en el dispositivo para el anónimo, en la cuenta para el
  // registrado (en modo demostración, solo en el dispositivo).
  final misLugares = MisLugares(
    local: MisLugaresLocales(AlmacenSesionSegura()),
    cuenta: _datosPrueba
        ? null
        : MisLugaresEnCuenta(
            baseUrl: Uri.parse(_urlApi),
            authService: authService,
          ),
    authService: _datosPrueba ? null : authService,
  );
  unawaited(misLugares.cargar());
  final historialViajes = _datosPrueba
      ? null
      : HistorialViajes(baseUrl: Uri.parse(_urlApi), authService: authService);

  // "Avísame cuando llegue mi combi": solo con el backend (hay ETA).
  final avisame = rutasRepo is FuenteEta
      ? Avisame(fuente: rutasRepo as FuenteEta, avisador: avisarEnElDispositivo)
      : null;

  // "Comparto mi viaje": el enlace abre una página que sirve el backend.
  final comparteMiViaje = _datosPrueba
      ? null
      : ComparteMiViaje(baseUrl: Uri.parse(_urlApi), authService: authService);

  runApp(
    PiuraGoApp(
      rutasRepository: rutasRepo,
      authService: _datosPrueba ? null : authService,
      buscadorLugares: buscador,
      lugaresConocidos: lugaresDePiura,
      almacen: AlmacenSesionSegura(),
      misLugares: misLugares,
      historialViajes: historialViajes,
      avisame: avisame,
      comparteMiViaje: comparteMiViaje,
    ),
  );
}
