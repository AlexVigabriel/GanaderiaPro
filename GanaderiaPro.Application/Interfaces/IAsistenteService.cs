using GanaderiaPro.Application.DTOs;

namespace GanaderiaPro.Application.Interfaces;

public interface IAsistenteService
{
    Task<RespuestaAsistenteResponse> ConsultarAsync(string? pregunta);

    // Preguntas sugeridas para el rol de quien consulta (hasta 4).
    IReadOnlyList<string> EjemplosDelUsuario();
}
