import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ganaderia_pro_app/core/app_theme.dart';
import 'package:ganaderia_pro_app/core/sesion_actual.dart';
import 'package:ganaderia_pro_app/core/widgets/componentes.dart';
import 'package:ganaderia_pro_app/features/shell/home_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Cada colaborador tiene su propio tablero: ve primero lo que le toca a su rol.
Map<String, dynamic> _animal(String id, String arete, {String? corral, num? peso, String origen = 'Ingreso'}) => {
  'id': id,
  'arete': arete,
  'sexo': 'Hembra',
  'raza': 'Nelore',
  'peso': peso,
  'estado': 'Activo',
  'fechaRegistro': DateTime.now().toUtc().toIso8601String(),
  'fechaNacimiento': '2023-01-10',
  'fechaIngreso': DateTime.now().toIso8601String().substring(0, 10),
  'origen': origen,
  'corralId': corral == null ? null : 'c-$corral',
  'corral': corral,
};

final _servidor = MockClient((request) async {
  final ruta = request.url.path;
  Object? cuerpo = switch (ruta) {
    '/api/vacunaciones/pendientes' => [
      {
        'animalId': 'a1',
        'arete': 'AR-006',
        'nombreAnimal': 'Pinta',
        'vacunaId': 'v1',
        'vacuna': 'Fiebre aftosa',
        'ultimaAplicacion': '2026-06-01',
        'fechaProximaDosis': '2026-01-01',
        'vencida': true,
      },
    ],
    '/api/tratamientos' => [],
    '/api/tablero/proximas-a-parir' => [
      {'animalId': 'a1', 'arete': 'AR-006', 'nombre': 'Pinta', 'fechaProbableParto': '2026-12-14', 'diasRestantes': 5},
    ],
    '/api/corrales' => [
      {'id': 'c-Norte', 'nombre': 'Corral Norte', 'capacidad': 4, 'activo': true, 'animalesActivos': 4, 'porcentajeOcupacion': 100},
    ],
    '/api/animales' => [
      _animal('a1', 'AR-001', corral: 'Norte', peso: 300),
      _animal('a2', 'AR-002'),
      _animal('a3', 'AR-003', origen: 'Nacimiento'),
    ],
    _ => null,
  };
  return cuerpo == null ? http.Response('{}', 404) : http.Response(jsonEncode(cuerpo), 200);
});

void main() {
  tearDown(SesionActual.instancia.cerrar);

  Future<void> abrirComo(WidgetTester tester, String rol) async {
    SesionActual.instancia.guardar(token: 't', nombreRancho: 'Estancia', nombreUsuario: 'Laura Rojas', rol: rol);
    tester.view.physicalSize = const Size(1400, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.claro, home: const HomeScreen()));
      await tester.pumpAndSettle();
    }, () => _servidor);
  }

  int valorDe(WidgetTester tester, String etiqueta) => tester
      .widget<TarjetaIndicador>(find.byWidgetPredicate((w) => w is TarjetaIndicador && w.etiqueta == etiqueta))
      .valor!;

  testWidgets('El veterinario ve vacunas, tratamientos y partos, no el resumen del propietario', (tester) async {
    await abrirComo(tester, 'Veterinario');

    expect(valorDe(tester, 'Vacunas vencidas'), 1);
    expect(valorDe(tester, 'Tratamientos en curso'), 0);
    expect(valorDe(tester, 'Próximas a parir'), 1);
    expect(find.text('AR-006 · Pinta — Fiebre aftosa'), findsOneWidget);
    expect(find.text('Machos activos'), findsNothing);
    expect(find.textContaining('Tu plan'), findsNothing);
  });

  testWidgets('El encargado de corrales ve la ocupación y los animales sin corral', (tester) async {
    await abrirComo(tester, 'EncargadoCorrales');

    expect(valorDe(tester, 'Corrales llenos'), 1);
    expect(valorDe(tester, 'Animales sin corral'), 2);
    expect(find.text('Corral Norte'), findsOneWidget);
    expect(find.text('Lleno'), findsOneWidget);
    expect(find.text('Vacunas vencidas'), findsNothing);
  });

  testWidgets('El encargado de ingreso ve las altas del mes y los animales sin peso', (tester) async {
    await abrirComo(tester, 'EncargadoIngreso');

    expect(valorDe(tester, 'Ingresos del mes'), 2);
    expect(valorDe(tester, 'Nacimientos del mes'), 0);
    expect(valorDe(tester, 'Sin peso registrado'), 2);
    expect(find.text('Últimos registrados'), findsOneWidget);
    expect(find.text('Corrales llenos'), findsNothing);
  });
}
