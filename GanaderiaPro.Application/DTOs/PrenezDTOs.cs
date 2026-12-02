using GanaderiaPro.Domain.Entities;

namespace GanaderiaPro.Application.DTOs;

// HU-56
public record RegistrarServicioRequest(DateOnly FechaServicio, string? Observacion = null);

// El parto puede traer sus crías: cada una se registra como animal nacido en el
// rancho, hijo de la madre. Sin crías (por ejemplo, si nació muerta) solo se cierra la preñez.
public record RegistrarPartoRequest(DateOnly FechaParto, IReadOnlyList<CriaRequest>? Crias = null);

// Nacimiento registrado desde Animales: se elige la madre y se cargan las crías.
// Si la madre tiene una preñez abierta, se registra como su parto y la cierra.
public record RegistrarNacimientoRequest(DateOnly FechaNacimiento, IReadOnlyList<CriaRequest> Crias);

public record NacimientoResponse(IReadOnlyList<AnimalResponse> Crias, bool CerroPrenez, string? Aviso);

public record CriaRequest(
    string Arete,
    SexoAnimal Sexo,
    decimal? PesoNacimiento = null,
    string? Nombre = null,
    string? Color = null);

// RC-10
public record RegistrarDiagnosticoPrenezRequest(DateOnly Fecha, DiagnosticoPrenez Resultado);

public record RegistrarAbortoRequest(DateOnly Fecha);

public record PrenezResponse(
    Guid Id,
    DateOnly FechaServicio,
    DateOnly FechaProbableParto,
    DateOnly? FechaParto,
    bool Abierta,
    string? Observacion,
    EstadoPrenez Estado,
    DiagnosticoPrenez? Diagnostico,
    DateOnly? FechaDiagnostico,
    DateOnly? FechaAborto,
    // Solo al registrar el parto: las crías creadas y, si hizo falta, un aviso
    // (por ejemplo, que el corral de la madre estaba lleno).
    IReadOnlyList<AnimalResponse>? Crias = null,
    string? Aviso = null);

// RN-10: hembras con parto probable dentro de los próximos días (o ya
// vencido sin registrar). La usan el tablero (HU-12) y las alertas (HU-40).
public record ProximaAParirResponse(Guid AnimalId, string Arete, string? Nombre, DateOnly FechaProbableParto, int DiasRestantes);
