import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<void> pedirPermiso() async {
  try {
    if (web.Notification.permission == 'default') {
      await web.Notification.requestPermission().toDart;
    }
  } catch (_) {
    // Navegador sin notificaciones: queda el banner de la app.
  }
}

void notificar(String titulo, String cuerpo) {
  try {
    if (web.Notification.permission == 'granted') {
      web.Notification(titulo, web.NotificationOptions(body: cuerpo));
    }
  } catch (_) {}
}
