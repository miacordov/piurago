import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piurago/core/compartir_o_copiar.dart';

void main() {
  testWidgets(
    'sin menú de compartir, copia el texto y avisa que se copió',
    (tester) async {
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
                onPressed: () => compartirOCopiar(
                  context,
                  'Sigue mi viaje: https://piurago.pe/v/abc',
                ),
                child: const Text('Compartir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Compartir'));
      await tester.pumpAndSettle();

      expect(copiado, ['Sigue mi viaje: https://piurago.pe/v/abc']);
      expect(
        find.text('Lo copiamos: pégalo en WhatsApp o donde quieras.'),
        findsOneWidget,
      );
    },
  );
}
