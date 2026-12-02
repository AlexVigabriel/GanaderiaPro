import 'package:flutter_test/flutter_test.dart';
import 'package:ganaderia_pro_app/core/animal.dart';

void main() {
  test('Lee la categoría y la castración que manda el servidor', () {
    final animal = Animal.fromJson({
      'id': '1',
      'arete': 'AR-001',
      'sexo': 'Macho',
      'raza': 'Nelore',
      'peso': null,
      'estado': 'Activo',
      'fechaRegistro': '2026-10-02T12:00:00Z',
      'fechaNacimiento': '2025-06-01',
      'castrado': true,
      'categoria': 'Novillo',
    });

    expect(animal.castrado, isTrue);
    expect(animal.categoria, 'Novillo');
  });

  test('Una hembra nunca se envía como castrada', () {
    const datos = DatosAnimal(arete: 'AR-002', sexo: 'Hembra', raza: 'Gyr', castrado: true);

    expect(datos.toJson()['castrado'], isFalse);
  });

  test('Distingue un ingreso por compra de un nacido en el rancho', () {
    Map<String, dynamic> base(Map<String, dynamic> extra) => {
      'id': '1',
      'arete': 'AR-009',
      'sexo': 'Macho',
      'raza': 'Brahman',
      'peso': null,
      'estado': 'Activo',
      'fechaRegistro': '2026-12-02T12:00:00Z',
      ...extra,
    };

    final comprado = Animal.fromJson(base({'origen': 'Ingreso', 'fechaIngreso': '2026-11-20', 'procedencia': 'Feria'}));
    final nacido = Animal.fromJson(base({'origen': 'Nacimiento', 'madreId': 'm1', 'madreArete': 'AR-006'}));
    // Respuestas de un servidor anterior, sin el origen: se toman como ingreso.
    final anterior = Animal.fromJson(base({}));

    expect(comprado.nacidoEnElRancho, isFalse);
    expect(comprado.fechaIngreso, DateTime(2026, 11, 20));
    expect(comprado.procedencia, 'Feria');
    expect(nacido.nacidoEnElRancho, isTrue);
    expect(nacido.madreArete, 'AR-006');
    expect(anterior.origen, 'Ingreso');
  });

  test('El ingreso se envía con su fecha y procedencia, también al guardarse sin conexión', () {
    final datos = DatosAnimal(
      arete: 'AR-020',
      sexo: 'Hembra',
      raza: 'Nelore',
      fechaIngreso: DateTime(2026, 11, 28),
      procedencia: 'Estancia San José',
    );

    final json = datos.toJson();
    expect(json['fechaIngreso'], '2026-11-28');
    expect(json['procedencia'], 'Estancia San José');

    final leido = DatosAnimal.fromJson(json);
    expect(leido.fechaIngreso, DateTime(2026, 11, 28));
    expect(leido.procedencia, 'Estancia San José');
  });
}
