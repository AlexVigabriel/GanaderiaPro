using GanaderiaPro.Api.Permisos;
using GanaderiaPro.Application.DTOs;
using GanaderiaPro.Application.Interfaces;
using GanaderiaPro.Domain.Permisos;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace GanaderiaPro.Api.Controllers;

// HU-12: indicadores generales del rancho. Todos los roles lo ven (lectura).
[ApiController]
[Route("api/tablero")]
[Authorize]
[Modulo(Modulo.Tablero)]
public class TableroController : ControllerBase
{
    private readonly ITableroService _tableroService;
    private readonly IPrenezService _prenezService;

    public TableroController(ITableroService tableroService, IPrenezService prenezService)
    {
        _tableroService = tableroService;
        _prenezService = prenezService;
    }

    [HttpGet("resumen")]
    public async Task<ActionResult<TableroResumenResponse>> ObtenerResumen() =>
        Ok(await _tableroService.ObtenerResumenAsync());

    // Hembras con parto probable en los próximos días (RN-10), para el tablero del veterinario.
    [HttpGet("proximas-a-parir")]
    public async Task<ActionResult<IReadOnlyList<ProximaAParirResponse>>> ListarProximasAParir([FromQuery] int dias = 30) =>
        Ok(await _prenezService.ListarProximasAParirAsync(Math.Clamp(dias, 1, 120)));
}
