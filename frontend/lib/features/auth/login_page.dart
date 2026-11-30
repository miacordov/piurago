import 'package:flutter/material.dart';

import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_text.dart';
import '../../data/api/auth_service.dart';
import 'auth_shell.dart';

/// Pantalla de acceso: inicia sesión o crea una cuenta contra el backend
/// (AuthService), o entra como pasajero anónimo. Sin [authService] (pruebas
/// y modo demo) solo comprueba el formato de los campos y avanza.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.authService, this.mostrarMapa = true});

  final AuthService? authService;

  /// false en las pruebas: el bloque morado se dibuja sin teselas ni
  /// movimiento.
  final bool mostrarMapa;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();

  /// true: formulario de registro; false: inicio de sesión.
  bool _registrando = false;
  bool _enviando = false;

  /// La contraseña se ve en claro (el ojo del campo).
  bool _verContrasena = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  /// Después del acceso se va a Inicio, donde está "¿A dónde vas?" y lo que
  /// la cuenta guarda. Si se llegó desde el avatar o desde Inicio, vuelve a
  /// la pantalla de antes en lugar de apilar otra. El permiso de ubicación lo
  /// pide el sistema desde el mapa.
  void _avanzar() {
    final navegador = Navigator.of(context);
    if (navegador.canPop()) {
      navegador.pop();
    } else {
      navegador.pushReplacementNamed(AppRoutes.inicio);
    }
  }

  Future<void> _entrar() async {
    if (_enviando || !(_formKey.currentState?.validate() ?? false)) return;
    final auth = widget.authService;
    if (auth == null) return _avanzar();

    setState(() {
      _enviando = true;
      _error = null;
    });
    final correo = _correo.text.trim();
    final ok = _registrando
        ? await auth.registrar(_nombre.text.trim(), correo, _contrasena.text)
        : await auth.login(correo, _contrasena.text);
    if (!mounted) return;
    if (ok) return _avanzar();
    setState(() {
      _enviando = false;
      _error = auth.ultimoFalloFueDeRed
          ? 'No pudimos conectar con el servidor. Revisa tu conexión e '
                'inténtalo de nuevo.'
          : _registrando
          ? 'No pudimos crear la cuenta. Puede que ese correo ya esté '
                'registrado.'
          : 'Correo o contraseña incorrectos.';
    });
  }

  /// Pide el token anónimo; si el servidor no responde, entra igual (la app
  /// funciona con datos de demostración).
  Future<void> _continuarComoAnonimo() async {
    if (_enviando) return;
    setState(() => _enviando = true);
    await widget.authService?.obtenerToken();
    if (mounted) _avanzar();
  }

  void _cambiarModo() {
    setState(() {
      _registrando = !_registrando;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      mostrarMapa: widget.mostrarMapa,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Encabezado centrado: la bienvenida y el título.
            Center(
              child: Container(
                key: const ValueKey('bienvenida'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.indigoTile,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.waving_hand_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'BIENVENIDO A PIURAGO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: Text(
                _registrando ? 'Crea tu cuenta' : 'Inicia sesión',
                style: AppText.title,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 10),
            const SizedBox(
              width: double.infinity,
              child: Text(
                'Consulta cómo llegar y cuándo pasará tu próxima combi.',
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 28),
            if (_registrando) ...[
              const Text('Nombre', style: AppText.label),
              const SizedBox(height: 8),
              TextFormField(
                key: const ValueKey('campo-nombre'),
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                decoration: appInputDecoration(
                  hint: 'Tu nombre',
                  icon: Icons.person_outline,
                ),
                validator: (valor) =>
                    (valor ?? '').trim().isEmpty ? 'Ingresa tu nombre' : null,
              ),
              const SizedBox(height: 18),
            ],
            const Text('Correo electrónico', style: AppText.label),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey('campo-correo'),
              controller: _correo,
              keyboardType: TextInputType.emailAddress,
              decoration: appInputDecoration(
                hint: 'nombre@correo.com',
                icon: Icons.mail_outline,
              ),
              validator: (valor) {
                final texto = (valor ?? '').trim();
                if (!texto.contains('@') || !texto.contains('.')) {
                  return 'Ingresa un correo válido';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            const Text('Contraseña', style: AppText.label),
            const SizedBox(height: 8),
            TextFormField(
              key: const ValueKey('campo-contrasena'),
              controller: _contrasena,
              obscureText: !_verContrasena,
              decoration: appInputDecoration(
                hint: '••••••••',
                icon: Icons.lock_outline,
                suffix: IconButton(
                  key: const ValueKey('ver-contrasena'),
                  tooltip: _verContrasena
                      ? 'Ocultar contraseña'
                      : 'Mostrar contraseña',
                  onPressed: () =>
                      setState(() => _verContrasena = !_verContrasena),
                  icon: Icon(
                    _verContrasena
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              validator: (valor) {
                if ((valor ?? '').isEmpty) return 'Ingresa tu contraseña';
                return null;
              },
              onFieldSubmitted: (_) => _entrar(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _enviando ? null : _entrar,
              style: appFilledButtonStyle(),
              child: _enviando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            _registrando ? 'Crear cuenta' : 'Iniciar sesión',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        // La flecha en un círculo, como en las apps de viaje.
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 18),
            const Row(
              children: [
                Expanded(child: Divider(color: AppColors.border)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'o',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: AppColors.border)),
              ],
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _enviando ? null : _continuarComoAnonimo,
              style: appOutlinedButtonStyle(),
              icon: const Icon(Icons.person_outline_rounded, size: 20),
              // Con letra grande el texto baja de línea en vez de desbordarse.
              label: const Text(
                'Continuar como pasajero anónimo',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _registrando
                        ? '¿Ya tienes una cuenta? '
                        : '¿No tienes una cuenta? ',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textMuted,
                    ),
                  ),
                  InkWell(
                    onTap: _cambiarModo,
                    child: Text(
                      _registrando ? 'Inicia sesión aquí' : 'Regístrate aquí',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
