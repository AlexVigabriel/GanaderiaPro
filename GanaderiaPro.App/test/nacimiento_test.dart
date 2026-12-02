import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ganaderia_pro_app/core/app_theme.dart';
import 'package:ganaderia_pro_app/core/sesion_actual.dart';
import 'package:ganaderia_pro_app/features/ganado/parto_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// El nacimiento en el rancho se registra aparte del ingreso: se elige la madre
// entre las hembras activas y se cargan las crías.
void main() {
  Map<String, dynamic> hembra(String id, String arete, {String? nombre}) => {
    'id': id,
    'arete': arete,
    'nombre': nombre,
    'sexo': 'Hembra',
    'raza': 'Brahman',
    'peso': null,
    'estado': 'Activo',
    'fechaRegistro': '2026-01-10T12:00:00Z',
    'fechaNacimiento': '2022-03-15',
    'corral': 'Corral Sur',
  };

  final pedidos = <String>[];
  Future<http.Response> responder(http.Request request) async {
    pedidos.add('${request.method} ${request.url.path}?${request.url.query}');
    if (request.url.path == '/api/animales') {
      return http.Response(jsonEncode([hembra('m1', 'AR-006', nombre: 'Pinta'), hembra('m2', 'AR-008')]), 200);
    }
    // Sin preñeces registradas.
    return http.Response('[]', 200);
  }

  DatosNacimiento? resultado;

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.claro,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => resultado = await pedirDatosNacimiento(context),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  setUp(() {
    pedidos.clear();
    resultado = null;
    SesionActual.instancia.guardar(token: 't', nombreRancho: 'R', nombreUsuario: 'Ana');
  });

  testWidgets('Pide la madre entre las hembras activas y devuelve la cría', (tester) async {
    await http.runWithClient(() async {
      await abrir(tester);

      expect(find.text('Registrar nacimiento'), findsWidgets);
      expect(pedidos.first, contains('estado=Activo'));
      expect(pedidos.first, contains('sexo=Hembra'));

      await tester.tap(find.text('Elegir la madre'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AR-006 · Pinta · Brahman · Corral Sur').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.widgetWithText(TextField, 'Identificación *'), 'ar-012');
      await tester.tap(find.text('Hembra'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Registrar nacimiento'));
      await tester.pumpAndSettle();
    }, () => MockClient(responder));

    expect(resultado, isNotNull);
    expect(resultado!.madre.id, 'm1');
    expect(resultado!.crias.single.arete, 'AR-012');
    expect(resultado!.crias.single.sexo, 'Hembra');
  });

  testWidgets('Sin madre o sin crías no se puede registrar', (tester) async {
    await http.runWithClient(() async {
      await abrir(tester);

      await tester.tap(find.byTooltip('Quitar cría'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Registrar nacimiento'));
      await tester.pump();

      expect(find.text('Elegí la madre'), findsOneWidget);
      expect(find.text('Cargá al menos una cría.'), findsOneWidget);
    }, () => MockClient(responder));

    expect(resultado, isNull);
  });
}
