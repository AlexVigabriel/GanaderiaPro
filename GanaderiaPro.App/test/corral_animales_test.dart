import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ganaderia_pro_app/core/app_theme.dart';
import 'package:ganaderia_pro_app/features/corrales/corral_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _animal(String id, String arete, {String? corral}) => {
  'id': id,
  'arete': arete,
  'sexo': 'Hembra',
  'raza': 'Nelore',
  'peso': null,
  'estado': 'Activo',
  'fechaRegistro': '2026-10-01T12:00:00Z',
  'fechaNacimiento': '2024-01-10',
  'categoria': 'Vaquillona',
  'corralId': corral == null ? null : 'c-$corral',
  'corral': corral,
};

void main() {
  testWidgets('Al crear un corral no se ofrecen por defecto animales de otro corral, y moverlos pide confirmación', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    Map<String, dynamic>? enviado;

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.claro,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(onPressed: () => abrirFormularioCorral(context), child: const Text('abrir')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Ej. Corral Norte'), 'Corral Sur');
      await tester.enterText(find.widgetWithText(TextField, 'Ej. 25'), '10');

      await tester.tap(find.text('Elegir animales'));
      await tester.pumpAndSettle();
      // Solo el animal sin corral aparece al principio.
      expect(find.text('AR-001'), findsOneWidget);
      expect(find.text('AR-002'), findsNothing);

      await tester.tap(find.text('Incluir animales que ya están en otro corral'));
      await tester.pumpAndSettle();
      expect(find.text('AR-002'), findsOneWidget);
      await tester.tap(find.text('Todos los animales activos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Listo (2)'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Crear corral'));
      await tester.pumpAndSettle();
      expect(find.text('Mover animales de otro corral'), findsOneWidget);
      expect(find.textContaining('desde Corral Norte'), findsOneWidget);

      // Cancelar no crea nada.
      await tester.tap(find.text('Cancelar').last);
      await tester.pumpAndSettle();
      expect(enviado, isNull);

      await tester.tap(find.text('Crear corral'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mover y crear'));
      await tester.pumpAndSettle();
    }, () => MockClient((request) async {
      if (request.method == 'GET' && request.url.path.endsWith('/animales')) {
        return http.Response(
          jsonEncode([_animal('a1', 'AR-001'), _animal('a2', 'AR-002', corral: 'Corral Norte')]),
          200,
        );
      }
      enviado = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({'id': 'c1', 'nombre': 'Corral Sur', 'capacidad': 10, 'activo': true, 'animalesActivos': 2, 'porcentajeOcupacion': 20}),
        200,
      );
    }));

    expect(enviado, isNotNull);
    expect(enviado!['animalIds'], ['a1', 'a2']);
  });
}
