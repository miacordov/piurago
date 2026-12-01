import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/compartir_o_copiar.dart';

const texto = 'Sigue mi viaje: https://piurago.pe/v/abc';
const aviso = 'Lo copiamos: pégalo en WhatsApp o donde quieras.';

/// Toca "Compartir" con [abrirMenu] como menú del sistema y devuelve lo que
/// se copió al portapapeles.
Future<List<String>> compartir(
  WidgetTester tester,
  Future<void> Function(String) abrirMenu,
) async {
  final copiado = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (llamada) async {
      if (llamada.method == 'Clipboard.setData') {
        copiado.add((llamada.arguments as Map)['text'] as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                compartirOCopiar(context, texto, abrirMenu: abrirMenu),
            child: const Text('Compartir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Compartir'));
  await tester.pumpAndSettle();
  return copiado;
}

void main() {
  testWidgets('sin menú de compartir, copia el texto y avisa que se copió', (
    tester,
  ) async {
    final copiado = await compartir(
      tester,
      (_) async => throw Exception('Navigator.canShare() is unavailable'),
    );

    expect(copiado, [texto]);
    expect(find.text(aviso), findsOneWidget);
  });

  testWidgets('con menú de compartir, lo abre y no copia nada', (tester) async {
    final menu = <String>[];
    final copiado = await compartir(tester, (t) async => menu.add(t));

    expect(menu, [texto]);
    expect(copiado, isEmpty);
    expect(find.text(aviso), findsNothing);
  });
}
