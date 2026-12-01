import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/banda_encabezado.dart';
import '../../data/ubicacion/servicio_ubicacion.dart';
import '../map/cabecera_mapa.dart';
import '../../data/viajes/aporte.dart';
import '../../data/viajes/historial_viajes.dart';
import '../../data/viajes/mi_mes.dart';
import '../../data/viajes/mi_trayecto.dart';
import '../shell/app_shell.dart';
import '../shell/navegacion_app.dart';
import '../viaje/mis_insignias.dart';
import '../viaje/tu_mes.dart';

/// "Buenos días", "Buenas tardes" o "Buenas noches" según la hora.
String saludoPara(DateTime hora) {
  if (hora.hour >= 5 && hora.hour < 12) return 'Buenos días';
  if (hora.hour >= 12 && hora.hour < 19) return 'Buenas tardes';
  return 'Buenas noches';
}

/// Nombre para el saludo a partir del correo: "carla.ruiz@…" → "Carla".
String nombreDesdeCorreo(String email) {
  final primero = email
      .split('@')
      .first
      .split(RegExp(r'[._+\-0-9]'))
      .firstWhere((p) => p.isNotEmpty, orElse: () => '');
  if (primero.isEmpty) return '';
  return primero[0].toUpperCase() + primero.substring(1).toLowerCase();
}

/// Nombre para el saludo: el primer nombre con el que se registró
/// ("maría josé Ruiz" → "María"); si no lo hay, se deduce del correo.
String nombreParaSaludo(String? nombre, String email) {
  final primero = (nombre ?? '').trim().split(RegExp(r'\s+')).first;
  if (primero.isEmpty) return nombreDesdeCorreo(email);
  return primero[0].toUpperCase() + primero.substring(1);
}

/// "07:10:00" → "7:10".
String horaCorta(String hora) {
  final partes = hora.split(':');
  if (partes.length < 2) return hora;
  final h = int.tryParse(partes[0]);
  return h == null ? hora : '$h:${partes[1]}';
}

/// Pantalla de inicio: el pasajero ve primero a dónde ir y lo que su cuenta
/// sabe de él (trayecto de siempre, su mes e insignias), no solo el mapa.
/// Cada bloque aparece solo si hay datos reales para él.
class InicioPage extends StatefulWidget {
  const InicioPage({
    super.key,
    this.reloj = DateTime.now,
    this.mostrarMapa = true,
    this.ubicacion,
  });

  final DateTime Function() reloj;

  /// false en las pruebas: la cabecera se dibuja sin teselas ni movimiento.
  final bool mostrarMapa;

  /// Para centrar el mapa de la cabecera en el usuario si ya dio permiso.
  final ServicioUbicacion? ubicacion;

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
  HistorialViajes? _historial;
  String? _cuenta;
  Future<MiTrayecto?>? _trayecto;
  Future<MiMes?>? _mes;
  Future<Aporte?>? _aporte;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = AlcanceCuenta.of(context);
    final historial = AlcanceHistorialViajes.of(context);
    final cuenta = auth != null && auth.esRegistrado ? auth.emailActual : null;
    // Se vuelve a pedir al entrar o salir de la cuenta.
    if (historial == _historial && cuenta == _cuenta && _trayecto != null) {
      return;
    }
    _historial = historial;
    _cuenta = cuenta;
    final conDatos = historial != null && cuenta != null;
    _trayecto = conDatos ? historial.miTrayecto() : Future.value();
    _mes = conDatos ? historial.miMes() : Future.value();
    _aporte = conDatos ? historial.aporte() : Future.value();
  }

  @override
  Widget build(BuildContext context) {
    final auth = AlcanceCuenta.of(context);
    final registrado = auth != null && auth.esRegistrado;
    return ColoredBox(
      color: AppColors.background,
      child: ListView(
        key: const ValueKey('inicio'),
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          _Encabezado(
            saludo: saludoPara(widget.reloj()),
            nombre: registrado
                ? nombreParaSaludo(auth.nombreActual, auth.emailActual ?? '')
                : '',
            conAvatar: true,
            mostrarMapa: widget.mostrarMapa,
            ubicacion: widget.ubicacion,
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Bloque<MiTrayecto?>(
                      futuro: _trayecto,
                      construir: (t) => _TarjetaTrayecto(trayecto: t),
                    ),
                    const _Titulo('Para tu viaje'),
                    _Accesos(registrado: registrado),
                    if (!registrado) ...[
                      const SizedBox(height: 20),
                      const _InvitacionCuenta(),
                    ],
                    _Bloque<MiMes?>(
                      futuro: _mes,
                      construir: (m) => _TarjetaMes(mes: m),
                    ),
                    _Bloque<Aporte?>(
                      futuro: _aporte,
                      construir: (a) => (a as Aporte).insignias.isEmpty
                          ? const SizedBox.shrink()
                          : _TarjetaInsignias(aporte: a),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Muestra [construir] solo cuando el futuro trae un dato.
class _Bloque<T> extends StatelessWidget {
  const _Bloque({required this.futuro, required this.construir});

  final Future<T>? futuro;
  final Widget Function(Object dato) construir;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: futuro,
      builder: (context, foto) {
        final dato = foto.data;
        if (dato == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 20),
          child: construir(dato),
        );
      },
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Encabezado índigo con el saludo y, debajo, el buscador flotante.
class _Encabezado extends StatelessWidget {
  const _Encabezado({
    required this.saludo,
    required this.nombre,
    required this.conAvatar,
    required this.mostrarMapa,
    required this.ubicacion,
  });

  final String saludo;
  final String nombre;
  final bool conAvatar;
  final bool mostrarMapa;
  final ServicioUbicacion? ubicacion;

  /// Lo que el fondo baja por detrás del buscador.
  static const _bajoBuscador = 56.0;

  @override
  Widget build(BuildContext context) {
    final arriba = MediaQuery.paddingOf(context).top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // El fondo (mapa) baja por detrás del borde del buscador, que se
        // dibuja después y queda encima.
        Stack(
          key: const ValueKey('cabecera-mapa'),
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              bottom: -_bajoBuscador,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
                child: FondoCabecera(
                  mostrarTeselas: mostrarMapa,
                  animar: mostrarMapa,
                  ubicacion: mostrarMapa ? ubicacion : null,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, arriba + 22, 12, 26),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          saludo,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primarySoft,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nombre.isEmpty ? '¡Hola!' : 'Hola, $nombre',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (conAvatar)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: const UserAvatar(),
                    ),
                ],
              ),
            ),
          ],
        ),
        // El buscador queda montado a medias sobre el encabezado.
        Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: _Buscador(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tarjeta flotante "¿A dónde vas?": abre Planificar viaje.
class _Buscador extends StatelessWidget {
  const _Buscador();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: sombraFlotante,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '¿A DÓNDE VAS?',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: AppColors.field,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: const ValueKey('buscar-destino'),
              borderRadius: BorderRadius.circular(16),
              onTap: () => abrirMapa(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Busca un lugar, calle o paradero',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mi trayecto en una tarjeta oscura con el acento ámbar.
class _TarjetaTrayecto extends StatelessWidget {
  const _TarjetaTrayecto({required this.trayecto});

  final Object trayecto;

  @override
  Widget build(BuildContext context) {
    final t = trayecto as MiTrayecto;
    final salida = t.salidaSugerida.isEmpty
        ? 'Tu trayecto de siempre'
        : 'Sal a las ${horaCorta(t.salidaSugerida)}';
    return Container(
      key: const ValueKey('inicio-mi-trayecto'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.night,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.ambar,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: AppColors.onAmbar,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'MI TRAYECTO',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onAmbar,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${t.partida.nombre} → ${t.llegada.nombre}',
                style: const TextStyle(fontSize: 13, color: Color(0xFFB8C4D6)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            salida,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.15,
            ),
          ),
          if (t.consejo.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              t.consejo,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: Color(0xFFD4DCEA),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              key: const ValueKey('inicio-ir-ahora'),
              style: appAccentButtonStyle(),
              onPressed: () => abrirMapa(
                context,
                viaje: PedidoViaje(origen: t.partida, destino: t.llegada),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Ir ahora'),
              iconAlignment: IconAlignment.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _Acceso {
  const _Acceso(
    this.nombre,
    this.detalle,
    this.icono,
    this.fondo,
    this.color,
    this.bloque,
    this.texto,
    this.alTocar,
  );

  final String nombre;
  final String detalle;
  final IconData icono;

  /// Colores de la baldosa del ícono.
  final Color fondo;
  final Color color;

  /// Colores del bloque del bento.
  final Color bloque;
  final Color texto;
  final void Function(BuildContext context) alTocar;
}

/// Accesos rápidos en bento: Planificar es el bloque grande, Líneas y
/// Congestión van apiladas a su lado e Insignias abajo a lo ancho.
class _Accesos extends StatelessWidget {
  const _Accesos({required this.registrado});

  final bool registrado;

  static const _separacion = 10.0;

  @override
  Widget build(BuildContext context) {
    // Los bloques crecen con la letra del sistema para no desbordarse.
    final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final altoChico = 84 * escala;
    final planificar = _Acceso(
      'Planificar',
      'Arma tu ruta',
      Icons.near_me_rounded,
      AppColors.ambar,
      AppColors.onAmbar,
      AppColors.night,
      Colors.white,
      (c) => abrirMapa(c),
    );
    final lineas = _Acceso(
      'Líneas',
      'Rutas y paraderos',
      Icons.directions_bus_rounded,
      AppColors.primaryDark,
      Colors.white,
      AppColors.surface,
      AppColors.text,
      (c) => irASeccion(c, SeccionApp.rutas),
    );
    final congestion = _Acceso(
      'Congestión',
      'Horas calientes',
      Icons.traffic_rounded,
      AppColors.accent,
      AppColors.onAccent,
      AppColors.ambarTile,
      AppColors.text,
      (c) => irASeccion(c, SeccionApp.congestion),
    );
    final insignias = _Acceso(
      'Insignias',
      'Gana puntos con cada viaje',
      Icons.emoji_events_rounded,
      AppColors.night,
      AppColors.ambar,
      AppColors.primarySoft,
      AppColors.text,
      (c) => mostrarMisInsignias(c, esRegistrado: registrado),
    );
    return Column(
      children: [
        SizedBox(
          height: altoChico * 2 + _separacion,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _BloqueBento(planificar, grande: true)),
              const SizedBox(width: _separacion),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _BloqueBento(lineas)),
                    const SizedBox(height: _separacion),
                    Expanded(child: _BloqueBento(congestion)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: _separacion),
        SizedBox(
          height: 68 * escala,
          width: double.infinity,
          child: _BloqueBento(insignias, ancho: true),
        ),
      ],
    );
  }
}

/// Un bloque del bento: color sólido, ícono en baldosa, nombre y detalle.
class _BloqueBento extends StatelessWidget {
  const _BloqueBento(this.acceso, {this.grande = false, this.ancho = false});

  final _Acceso acceso;
  final bool grande;
  final bool ancho;

  @override
  Widget build(BuildContext context) {
    final a = acceso;
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          a.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: grande ? 18 : 14,
            fontWeight: FontWeight.w800,
            color: a.texto,
          ),
        ),
        Text(
          a.detalle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: a.texto.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
    final icono = BaldosaIcono(
      icono: a.icono,
      fondo: a.fondo,
      color: a.color,
      tamano: grande ? 46 : 36,
    );
    // Los bloques claros llevan un borde fino para no fundirse con el fondo.
    final claro = a.bloque == AppColors.surface;
    return PresionSuave(
      child: Material(
        color: a.bloque,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: claro
              ? const BorderSide(color: AppColors.border)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('acceso-${a.nombre}'),
          onTap: () => a.alTocar(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: grande
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [icono, textos],
                  )
                : Row(
                    children: [
                      icono,
                      const SizedBox(width: 10),
                      Expanded(child: textos),
                      if (ancho)
                        Icon(Icons.chevron_right_rounded, color: a.texto),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Para el pasajero sin cuenta: lo que gana si crea una.
class _InvitacionCuenta extends StatelessWidget {
  const _InvitacionCuenta();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('inicio-crear-cuenta'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.indigoTile,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              BaldosaIcono(
                icono: Icons.workspace_premium_rounded,
                fondo: AppColors.ambar,
                color: AppColors.onAmbar,
                tamano: 42,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Guarda tus viajes y gana insignias',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Con una cuenta gratis ves tu trayecto de siempre, tu mes en '
            'PiuraGo y tus insignias.',
            style: TextStyle(fontSize: 14, height: 1.4, color: AppColors.text),
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: appCompactButtonStyle(),
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
            child: const Text('Crear cuenta gratis'),
          ),
        ],
      ),
    );
  }
}

/// Resumen del mes del registrado.
class _TarjetaMes extends StatelessWidget {
  const _TarjetaMes({required this.mes});

  final Object mes;

  @override
  Widget build(BuildContext context) {
    final m = mes as MiMes;
    final diferencia = m.viajes - m.viajesMesAnterior;
    final comparacion = m.viajesMesAnterior == 0
        ? null
        : diferencia == 0
        ? 'Igual que el mes pasado'
        : '${diferencia.abs()} ${diferencia.abs() == 1 ? 'viaje' : 'viajes'} '
              '${diferencia > 0 ? 'más' : 'menos'} que el mes pasado';
    final translucido = Colors.white.withValues(alpha: 0.14);
    return Container(
      key: const ValueKey('inicio-tu-mes'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: CustomPaint(
        painter: const TrazosRuta(),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TU ${nombreDelMes(m.mes).toUpperCase()}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: AppColors.ambar,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Tu mes hasta hoy',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ver y compartir tu mes',
                    onPressed: () => mostrarTuMes(context, esRegistrado: true),
                    style: IconButton.styleFrom(
                      backgroundColor: translucido,
                      minimumSize: const Size(44, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.ios_share_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _Dato(
                    valor: '${m.viajes}',
                    etiqueta: 'viajes',
                    icono: Icons.directions_bus_rounded,
                    fondo: translucido,
                  ),
                  const SizedBox(width: 10),
                  _Dato(
                    valor: textoDuracion(m.minutosABordo),
                    etiqueta: 'a bordo',
                    icono: Icons.schedule_rounded,
                    fondo: translucido,
                  ),
                  const SizedBox(width: 10),
                  _Dato(
                    clave: const ValueKey('dato-puntos'),
                    valor: '${m.puntos}',
                    etiqueta: 'puntos',
                    icono: Icons.star_rounded,
                    fondo: AppColors.ambar,
                    color: AppColors.onAmbar,
                  ),
                ],
              ),
              if (comparacion != null) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: translucido,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          diferencia >= 0
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                          size: 16,
                          color: AppColors.ambar,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            comparacion,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    this.clave,
    required this.valor,
    required this.etiqueta,
    required this.icono,
    required this.fondo,
    this.color = Colors.white,
  });

  /// Clave del recuadro, para ubicarlo en las pruebas.
  final Key? clave;
  final String valor;
  final String etiqueta;
  final IconData icono;
  final Color fondo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        key: clave,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icono, size: 18, color: color.withValues(alpha: 0.85)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                valor,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Las insignias con su barra de avance (hasta tres).
class _TarjetaInsignias extends StatelessWidget {
  const _TarjetaInsignias({required this.aporte});

  final Aporte aporte;

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      key: const ValueKey('inicio-insignias'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const BaldosaIcono(
                icono: Icons.emoji_events_rounded,
                fondo: AppColors.night,
                color: AppColors.ambar,
                tamano: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tus insignias',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    Text(
                      '${ganadas(aporte)} de ${aporte.insignias.length} ganadas',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ambarTexto,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () =>
                    mostrarMisInsignias(context, esRegistrado: true),
                child: const Text('Ver todas'),
              ),
            ],
          ),
          for (final i in aporte.insignias.take(3)) _FilaInsignia(insignia: i),
        ],
      ),
    );
  }
}

int ganadas(Aporte aporte) => aporte.insignias.where((i) => i.obtenida).length;

class _FilaInsignia extends StatelessWidget {
  const _FilaInsignia({required this.insignia});

  final Insignia insignia;

  @override
  Widget build(BuildContext context) {
    final i = insignia;
    final avance = i.meta <= 0 ? 1.0 : (i.progreso / i.meta).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: i.obtenida ? AppColors.ambarTile : AppColors.background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: i.obtenida ? AppColors.ambar : AppColors.indigoTile,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Icon(
              i.obtenida
                  ? Icons.emoji_events_rounded
                  : Icons.military_tech_rounded,
              size: 22,
              color: i.obtenida ? AppColors.onAmbar : AppColors.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        i.nombre,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${i.progreso}/${i.meta}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: i.obtenida
                              ? AppColors.ambarTexto
                              : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: avance,
                    minHeight: 8,
                    backgroundColor: AppColors.surface,
                    color: i.obtenida
                        ? AppColors.primaryDark
                        : AppColors.primary,
                    semanticsLabel: '${i.nombre}: ${i.progreso} de ${i.meta}',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: sombraTarjeta,
      ),
      child: child,
    );
  }
}
