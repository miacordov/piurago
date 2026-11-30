import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Abre el menú de compartir del sistema con [texto]. Si no hay uno (Chrome
/// de escritorio en Linux, Firefox, Windows sin Web Share), copia el texto y lo
/// avisa, en vez de abrir el correo o no hacer nada.
///
/// [abrirMenu] se reemplaza en las pruebas; debe lanzar si no hay menú.
Future<void> compartirOCopiar(
  BuildContext context,
  String texto, {
  Future<void> Function(String texto) abrirMenu = _menuDelSistema,
}) async {
  final mensajes = ScaffoldMessenger.maybeOf(context);
  try {
    await abrirMenu(texto);
    return;
  } catch (_) {
    // Sin menú de compartir: se copia abajo.
  }
  await Clipboard.setData(ClipboardData(text: texto));
  mensajes?.showSnackBar(
    const SnackBar(
      content: Text('Lo copiamos: pégalo en WhatsApp o donde quieras.'),
    ),
  );
}

// Sin el respaldo de mailto: si no hay menú, share_plus lanza.
Future<void> _menuDelSistema(String texto) => SharePlus.instance.share(
  ShareParams(text: texto, mailToFallbackEnabled: false),
);
