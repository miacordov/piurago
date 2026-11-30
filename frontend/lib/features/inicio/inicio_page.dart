import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../data/viajes/aporte.dart';
import '../../data/viajes/historial_viajes.dart';
import '../../data/viajes/mi_mes.dart';
import '../../data/viajes/mi_trayecto.dart';
import '../shell/app_shell.dart';
import '../shell/navegacion_app.dart';
import '../shell/shell_scaffold.dart';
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
  const InicioPage({super.key, this.reloj = DateTime.now});

  final DateTime Function() reloj;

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
    final escritorio =
        MediaQuery.sizeOf(context).width >= ShellScaffold.anchoMinimoEscritorio;
    return ColoredBox(
      color: AppColors.background,
      child: ListView(
        key: const ValueKey('inicio'),
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          _Encabezado(
            saludo: saludoPara(widget.reloj()),
            nombre: registrado ? nombreDesdeCorreo(auth.emailActual ?? '') : '',
            conAvatar: !escritorio,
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
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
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
  });

  final String saludo;
  final String nombre;
  final bool conAvatar;

  @override
  Widget build(BuildContext context) {
    final arriba = MediaQuery.paddingOf(context).top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: AppColors.primary,
          child: CustomPaint(
            painter: const _TrazosRuta(),
            child: Padding(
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
          ),
        ),
        // El buscador queda montado a medias sobre el encabezado.
        Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 56,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
              ),
            ),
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

/// Trazos de rutas de fondo del encabezado (una línea ámbar y una punteada).
class _TrazosRuta extends CustomPainter {
  const _TrazosRuta();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ambar = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final camino = Path()
      ..moveTo(w * 0.35, h * 1.1)
      ..cubicTo(w * 0.55, h * 0.75, w * 0.6, h * 0.2, w * 0.82, h * 0.3)
      ..cubicTo(w * 0.95, h * 0.36, w * 1.0, h * 0.1, w * 1.05, -h * 0.05);
    canvas.drawPath(camino, ambar);
    canvas.drawCircle(
      Offset(w * 0.82, h * 0.3),
      5,
      Paint()..color = AppColors.accent.withValues(alpha: 0.6),
    );
    final blanca = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = w * 0.45; x < w; x += 14) {
      final y = h * 0.95 - (x - w * 0.45) * 0.35;
      canvas.drawLine(Offset(x, y), Offset(x + 2, y - 0.7), blanca);
    }
  }

  @override
  bool shouldRepaint(covariant _TrazosRuta oldDelegate) => false;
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
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: AppColors.onAccent,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'MI TRAYECTO',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onAccent,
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
  const _Acceso(this.nombre, this.icono, this.fondo, this.color, this.alTocar);

  final String nombre;
  final IconData icono;
  final Color fondo;
  final Color color;
  final void Function(BuildContext context) alTocar;
}

/// Accesos rápidos en baldosas, como en las apps de viaje.
class _Accesos extends StatelessWidget {
  const _Accesos({required this.registrado});

  final bool registrado;

  @override
  Widget build(BuildContext context) {
    final accesos = [
      _Acceso(
        'Planificar',
        Icons.near_me_rounded,
        AppColors.indigoTile,
        AppColors.primary,
        (c) => abrirMapa(c),
      ),
      _Acceso(
        'Líneas',
        Icons.directions_bus_rounded,
        const Color(0xFFDDF1F2),
        AppColors.teal,
        (c) => irASeccion(c, SeccionApp.rutas),
      ),
      _Acceso(
        'Congestión',
        Icons.traffic_rounded,
        AppColors.dangerSoft,
        const Color(0xFFB3261E),
        (c) => irASeccion(c, SeccionApp.congestion),
      ),
      _Acceso(
        'Insignias',
        Icons.emoji_events_rounded,
        AppColors.accentTile,
        const Color(0xFF9A5B00),
        (c) => mostrarMisInsignias(c, esRegistrado: registrado),
      ),
    ];
    return Row(
      children: [
        for (final (i, a) in accesos.indexed) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                key: ValueKey('acceso-${a.nombre}'),
                borderRadius: BorderRadius.circular(20),
                onTap: () => a.alTocar(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: sombraTarjeta,
                  ),
                  child: Column(
                    children: [
                      BaldosaIcono(
                        icono: a.icono,
                        fondo: a.fondo,
                        color: a.color,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        a.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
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
                fondo: AppColors.accent,
                color: AppColors.onAccent,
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
    return _Tarjeta(
      key: const ValueKey('inicio-tu-mes'),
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
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Tu mes hasta hoy',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.outlined(
                tooltip: 'Ver y compartir tu mes',
                onPressed: () => mostrarTuMes(context, esRegistrado: true),
                style: IconButton.styleFrom(
                  side: const BorderSide(color: AppColors.border),
                  minimumSize: const Size(44, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(
                  Icons.ios_share_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Dato(valor: '${m.viajes}', etiqueta: 'viajes'),
              const SizedBox(width: 10),
              _Dato(valor: textoDuracion(m.minutosABordo), etiqueta: 'a bordo'),
              const SizedBox(width: 10),
              _Dato(
                valor: '${m.puntos}',
                etiqueta: 'puntos',
                fondo: AppColors.accentTile,
                color: AppColors.accentText,
              ),
            ],
          ),
          if (comparacion != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  diferencia >= 0
                      ? Icons.trending_up_rounded
                      : Icons.trending_down_rounded,
                  size: 18,
                  color: diferencia >= 0
                      ? const Color(0xFF00703A)
                      : AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    comparacion,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: diferencia >= 0
                          ? const Color(0xFF00703A)
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    required this.valor,
    required this.etiqueta,
    this.fondo = AppColors.background,
    this.color = AppColors.primary,
  });

  final String valor;
  final String etiqueta;
  final Color fondo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color == AppColors.primary ? AppColors.textMuted : color,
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
              const Expanded(
                child: Text(
                  'Tus insignias',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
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

class _FilaInsignia extends StatelessWidget {
  const _FilaInsignia({required this.insignia});

  final Insignia insignia;

  @override
  Widget build(BuildContext context) {
    final i = insignia;
    final avance = i.meta <= 0 ? 1.0 : (i.progreso / i.meta).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: i.obtenida ? AppColors.accent : AppColors.indigoTile,
              shape: BoxShape.circle,
              border: i.obtenida
                  ? Border.all(color: AppColors.accentTile, width: 4)
                  : null,
            ),
            child: Icon(
              i.obtenida
                  ? Icons.emoji_events_rounded
                  : Icons.military_tech_rounded,
              size: 22,
              color: i.obtenida ? AppColors.onAccent : AppColors.primary,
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
                    Text(
                      '${i.progreso}/${i.meta}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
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
                    backgroundColor: const Color(0xFFE6ECF4),
                    color: i.obtenida ? AppColors.accent : AppColors.primary,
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
