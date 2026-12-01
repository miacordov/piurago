import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'almacen_sesion.dart';

/// Servicio de autenticación con el backend de PiuraGo.
/// Administra tokens JWT tanto para usuarios anónimos (por device UUID) como
/// para usuarios registrados (email y contraseña).
///
/// La sesión (token, correo e identificador del dispositivo) se guarda en un
/// [AlmacenSesion]: al volver a abrir la app, [restaurarSesion] la recupera y
/// no se crea un usuario anónimo nuevo en cada apertura.
///
/// Avisa a sus oyentes (el avatar de la cuenta) cada vez que cambia la sesión.
class AuthService extends ChangeNotifier {
  AuthService({
    http.Client? cliente,
    Uri? baseUrl,
    String? deviceUuidInicial,
    AlmacenSesion? almacen,
    DateTime Function()? reloj,
  }) : _cliente = cliente ?? http.Client(),
       _reloj = reloj ?? DateTime.now,
       _baseUrl = baseUrl ?? Uri.parse('http://localhost:8080'),
       _almacen = almacen ?? AlmacenSesionMemoria(),
       _deviceUuid = deviceUuidInicial ?? _generarDeviceUuid();

  static const _claveToken = 'piurago.token';
  static const _claveEmail = 'piurago.email';
  static const _claveDispositivo = 'piurago.deviceUuid';

  /// Tras no conseguir el token anónimo, cuánto se espera antes de volver
  /// a pedirlo: sin servidor, cada consulta de la app lo pediría de nuevo.
  static const esperaTrasFallo = Duration(seconds: 30);

  final DateTime Function() _reloj;
  final http.Client _cliente;
  final Uri _baseUrl;
  final AlmacenSesion _almacen;
  String _deviceUuid;

  String? _token;
  String? _email;
  bool _ultimoFalloFueDeRed = false;
  Future<String?>? _pidiendoToken;
  DateTime? _reintentarDesde;

  bool get estaAutenticado => _token != null;

  /// Hay una sesión de usuario registrado (no solo el token anónimo).
  bool get esRegistrado => _token != null && _email != null;
  String? get emailActual => _email;
  String? get tokenActual => _token;
  String get deviceUuid => _deviceUuid;

  /// El último login o registro falló por la red (servidor caído o sin
  /// conexión), no por los datos que se enviaron.
  bool get ultimoFalloFueDeRed => _ultimoFalloFueDeRed;

  /// Motivo del último login o registro rechazado, para mostrarlo tal cual:
  /// el que manda el servidor ("El email ya está registrado", el de un campo
  /// inválido) o el de demasiados intentos. Null si no hay uno que mostrar
  /// (por ejemplo, credenciales incorrectas, que la pantalla explica sola).
  String? get ultimoMotivo => _ultimoMotivo;
  String? _ultimoMotivo;

  static const motivoDemasiadosIntentos =
      'Demasiados intentos. Espera un minuto e inténtalo de nuevo.';

  static String? _motivoDe(http.Response respuesta) {
    if (respuesta.statusCode == 429) return motivoDemasiadosIntentos;
    if (respuesta.statusCode == 401 || respuesta.statusCode >= 500) {
      return null;
    }
    try {
      final datos = jsonDecode(utf8.decode(respuesta.bodyBytes));
      if (datos is! Map) return null;
      final error = datos['error'];
      if (error is String && error.trim().isNotEmpty) return error.trim();
      // Errores de validación: {"campo": "motivo"}.
      for (final valor in datos.values) {
        if (valor is String && valor.trim().isNotEmpty) return valor.trim();
      }
    } catch (_) {
      // Cuerpo vacío o que no es JSON: sin motivo.
    }
    return null;
  }

  /// Recupera la sesión guardada. Si es la primera apertura, guarda el
  /// identificador del dispositivo para reutilizarlo después.
  Future<void> restaurarSesion() async {
    final dispositivo = await _almacen.leer(_claveDispositivo);
    if (dispositivo != null) {
      _deviceUuid = dispositivo;
    } else {
      await _almacen.guardar(_claveDispositivo, _deviceUuid);
    }
    _token = await _almacen.leer(_claveToken);
    _email = await _almacen.leer(_claveEmail);
  }

  /// Obtiene el token JWT actual o solicita uno anónimo si no existe. Los
  /// pedidos simultáneos comparten la misma petición, y si falla no se
  /// vuelve a intentar hasta pasado [esperaTrasFallo] (devuelve null).
  Future<String?> obtenerToken() async {
    if (_token != null) return _token;
    final pendiente = _pidiendoToken;
    if (pendiente != null) return pendiente;
    final desde = _reintentarDesde;
    if (desde != null && _reloj().isBefore(desde)) return null;

    final pedido = _pedirTokenAnonimo();
    _pidiendoToken = pedido;
    try {
      final token = await pedido;
      _reintentarDesde = token == null ? _reloj().add(esperaTrasFallo) : null;
      return token;
    } finally {
      _pidiendoToken = null;
    }
  }

  Future<String?> _pedirTokenAnonimo() async {
    try {
      final url = _baseUrl.replace(path: '/api/usuarios/anonimo');
      final respuesta = await _cliente.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'deviceUuid': _deviceUuid, 'tipoDispositivo': 'WEB'}),
      );

      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body) as Map<String, dynamic>;
        await _guardarSesion(datos['token'] as String?, null);
        return _token;
      }
    } catch (_) {
      // Si el backend no está disponible, se maneja como offline.
    }
    return null;
  }

  /// Inicia sesión con credenciales registradas.
  Future<bool> login(String email, String password) => _acceder(
    '/api/auth/login',
    {'email': email, 'password': password},
    email,
  );

  /// Registra un nuevo usuario en el sistema.
  Future<bool> registrar(String nombre, String email, String password) =>
      _acceder('/api/auth/registro', {
        'nombre': nombre,
        'email': email,
        'password': password,
      }, email);

  Future<bool> _acceder(
    String ruta,
    Map<String, String> cuerpo,
    String email,
  ) async {
    _ultimoFalloFueDeRed = false;
    _ultimoMotivo = null;
    try {
      final respuesta = await _cliente.post(
        _baseUrl.replace(path: ruta),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(cuerpo),
      );

      if (respuesta.statusCode == 200) {
        final datos = jsonDecode(respuesta.body) as Map<String, dynamic>;
        await _guardarSesion(
          datos['token'] as String?,
          datos['email'] as String? ?? email,
        );
        return true;
      }
      // 5xx: el servidor no pudo atender, no es culpa de los datos.
      _ultimoFalloFueDeRed = respuesta.statusCode >= 500;
      _ultimoMotivo = _motivoDe(respuesta);
    } catch (_) {
      _ultimoFalloFueDeRed = true;
    }
    return false;
  }

  Future<void> _guardarSesion(String? token, String? email) async {
    _token = token;
    _email = email;
    notifyListeners();
    if (token == null) return;
    await _almacen.guardar(_claveToken, token);
    if (email != null) {
      await _almacen.guardar(_claveEmail, email);
    } else {
      await _almacen.borrar(_claveEmail);
    }
  }

  /// Cierra la sesión: borra el token y el correo (también los guardados),
  /// pero conserva el identificador del dispositivo.
  Future<void> cerrarSesion() async {
    _token = null;
    _email = null;
    // Al salir, el token anónimo vuelve a ser necesario: se reinicia la espera
    // tras un fallo para no dejar a la app sin token hasta que esta venza.
    _reintentarDesde = null;
    notifyListeners();
    await _almacen.borrar(_claveToken);
    await _almacen.borrar(_claveEmail);
  }

  /// Cierra la sesión activa y elimina el token en memoria.
  void logout() {
    cerrarSesion();
  }

  /// Permite establecer el token directamente (útil para pruebas o restaurar sesión).
  void establecerTokenManualmente(String token, {String? email}) {
    _token = token;
    _email = email;
    notifyListeners();
  }

  static String _generarDeviceUuid() => nuevoDeviceUuid();

  /// Identificador del dispositivo del pasajero anónimo. Funciona como su
  /// credencial (con él, el backend entrega su token), así que se generan 128
  /// bits con el generador criptográfico del sistema: no depende de la hora
  /// ni se puede adivinar. Antes usaba la hora y `Random()`, que es predecible.
  static String nuevoDeviceUuid() {
    final rand = Random.secure();
    final hex = List.generate(
      16,
      (_) => rand.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return 'piurago-dev-$hex';
  }
}
