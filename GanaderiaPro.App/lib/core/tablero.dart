// HU-12: indicadores generales del rancho (GET /api/tablero/resumen).
class ResumenTablero {
  const ResumenTablero({
    required this.animalesActivos,
    required this.machosActivos,
    required this.hembrasActivas,
    required this.vacunados,
    required this.vacunacionesPendientes,
    required this.proximasAParir,
    required this.fallecidosDelAnio,
    required this.corralesActivos,
  });

  final int animalesActivos;
  final int machosActivos;
  final int hembrasActivas;
  final int vacunados;
  final int vacunacionesPendientes;
  final int proximasAParir;
  final int fallecidosDelAnio;
  final int corralesActivos;

  factory ResumenTablero.fromJson(Map<String, dynamic> json) => ResumenTablero(
        animalesActivos: json['animalesActivos'] as int,
        machosActivos: json['machosActivos'] as int,
        hembrasActivas: json['hembrasActivas'] as int,
        vacunados: json['vacunados'] as int,
        vacunacionesPendientes: json['vacunacionesPendientes'] as int,
        proximasAParir: json['proximasAParir'] as int,
        fallecidosDelAnio: json['fallecidosDelAnio'] as int,
        corralesActivos: json['corralesActivos'] as int,
      );
}

// Hembra con parto probable cercano (GET /api/tablero/proximas-a-parir).
class ProximaAParir {
  const ProximaAParir({
    required this.animalId,
    required this.arete,
    this.nombre,
    required this.fechaProbableParto,
    required this.diasRestantes,
  });

  final String animalId;
  final String arete;
  final String? nombre;
  final DateTime fechaProbableParto;
  // Negativo si la fecha probable ya pasó sin registrar el parto.
  final int diasRestantes;

  factory ProximaAParir.fromJson(Map<String, dynamic> json) => ProximaAParir(
    animalId: json['animalId'] as String,
    arete: json['arete'] as String,
    nombre: json['nombre'] as String?,
    fechaProbableParto: DateTime.parse(json['fechaProbableParto'] as String),
    diasRestantes: json['diasRestantes'] as int,
  );
}
