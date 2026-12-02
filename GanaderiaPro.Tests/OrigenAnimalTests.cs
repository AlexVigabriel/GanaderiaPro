using GanaderiaPro.Application.Common;
using GanaderiaPro.Application.DTOs;
using GanaderiaPro.Application.Exceptions;
using GanaderiaPro.Application.Interfaces;
using GanaderiaPro.Application.Services;
using GanaderiaPro.Domain.Entities;
using Moq;
using Xunit;

namespace GanaderiaPro.Tests;

// El ingreso de un animal comprado y el nacimiento de un ternero en el rancho
// se registran por separado: el primero desde Animales y el segundo desde el parto de la madre.
public class OrigenAnimalTests
{
    private static readonly Guid RanchoId = Guid.NewGuid();
    private static readonly DateOnly Hoy = FechaRancho.Hoy();

    // ---------- Ingreso desde Animales ----------

    private static (AnimalService Servicio, Mock<IAnimalRepository> Repo) ServicioAnimales()
    {
        var repo = new Mock<IAnimalRepository>();
        var usuario = new Mock<ICurrentUserContext>();
        usuario.Setup(u => u.RanchoId).Returns(RanchoId);
        return (new AnimalService(repo.Object, usuario.Object, new Mock<IUnitOfWork>().Object, SinLimites.Plan()), repo);
    }

    [Fact]
    public async Task Registrar_EsUnIngreso_ConFechaDeHoyPorDefecto()
    {
        var (servicio, repo) = ServicioAnimales();
        Animal? guardado = null;
        repo.Setup(r => r.Agregar(It.IsAny<Animal>())).Callback<Animal>(a => guardado = a);

        var r = await servicio.RegistrarAsync(
            new RegistrarAnimalRequest("AR-100", SexoAnimal.Hembra, "Nelore", 380, FechaNacimiento: Hoy.AddYears(-3)));

        Assert.Equal(OrigenAnimal.Ingreso, guardado!.Origen);
        Assert.Equal(Hoy, guardado.FechaIngreso);
        Assert.Null(guardado.MadreId);
        Assert.Equal(OrigenAnimal.Ingreso, r.Origen);
    }

    [Fact]
    public async Task Registrar_GuardaLaFechaYLaProcedenciaDelIngreso()
    {
        var (servicio, _) = ServicioAnimales();

        var r = await servicio.RegistrarAsync(new RegistrarAnimalRequest(
            "AR-101", SexoAnimal.Macho, "Brahman", null, FechaNacimiento: Hoy.AddYears(-2),
            FechaIngreso: Hoy.AddDays(-3), Procedencia: "  Feria ganadera de Montero "));

        Assert.Equal(Hoy.AddDays(-3), r.FechaIngreso);
        Assert.Equal("Feria ganadera de Montero", r.Procedencia);
    }

    [Fact]
    public async Task Registrar_ConIngresoFuturo_SeRechaza()
    {
        var (servicio, repo) = ServicioAnimales();

        var ex = await Assert.ThrowsAsync<ReglaDeNegocioException>(() => servicio.RegistrarAsync(new RegistrarAnimalRequest(
            "AR-102", SexoAnimal.Hembra, "Nelore", null, FechaNacimiento: Hoy.AddYears(-2), FechaIngreso: Hoy.AddDays(1))));

        Assert.Contains("ingreso no puede ser futura", ex.Message);
        repo.Verify(r => r.Agregar(It.IsAny<Animal>()), Times.Never);
    }

    [Fact]
    public async Task Registrar_ConIngresoAnteriorAlNacimiento_SeRechaza()
    {
        var (servicio, _) = ServicioAnimales();

        var ex = await Assert.ThrowsAsync<ReglaDeNegocioException>(() => servicio.RegistrarAsync(new RegistrarAnimalRequest(
            "AR-103", SexoAnimal.Hembra, "Nelore", null, FechaNacimiento: Hoy.AddYears(-1), FechaIngreso: Hoy.AddYears(-2))));

        Assert.Contains("anterior al nacimiento", ex.Message);
    }

    [Fact]
    public async Task Editar_UnNacidoEnElRancho_NoLeAgregaDatosDeIngreso()
    {
        var (servicio, repo) = ServicioAnimales();
        var cria = new Animal
        {
            Id = Guid.NewGuid(), RanchoId = RanchoId, Arete = "AR-200", Sexo = SexoAnimal.Macho, Raza = "Nelore",
            FechaNacimiento = Hoy.AddDays(-20), Origen = OrigenAnimal.Nacimiento, MadreId = Guid.NewGuid(),
        };
        repo.Setup(r => r.ObtenerPorIdAsync(RanchoId, cria.Id)).ReturnsAsync(cria);

        await servicio.EditarAsync(cria.Id, new RegistrarAnimalRequest(
            "AR-200", SexoAnimal.Macho, "Nelore", null, Nombre: "Lucero", FechaNacimiento: Hoy.AddDays(-20),
            FechaIngreso: Hoy, Procedencia: "Otra estancia"));

        Assert.Equal(OrigenAnimal.Nacimiento, cria.Origen);
        Assert.Null(cria.FechaIngreso);
        Assert.Null(cria.Procedencia);
        Assert.Equal("Lucero", cria.Nombre);
    }

    // ---------- Nacimiento desde el parto ----------

    private static Animal Madre(Guid? corralId = null) => new()
    {
        Id = Guid.NewGuid(),
        RanchoId = RanchoId,
        Arete = "AR-006",
        Nombre = "Pinta",
        Sexo = SexoAnimal.Hembra,
        Raza = "Brahman",
        Estado = EstadoAnimal.Activo,
        FechaNacimiento = Hoy.AddYears(-4),
        CorralId = corralId,
    };

    private sealed record Contexto(
        PrenezService Servicio,
        Prenez Prenez,
        Mock<IAnimalRepository> Animales,
        Mock<IMovimientoCorralRepository> Movimientos,
        Mock<IUnitOfWork> Uow,
        List<Animal> Agregados);

    private static Contexto Crear(Animal madre, Corral? corral = null, int ocupados = 0, bool conPrenez = true)
    {
        var prenez = new Prenez
        {
            Id = Guid.NewGuid(),
            AnimalId = madre.Id,
            Animal = madre,
            FechaServicio = Hoy.AddDays(-280),
            FechaProbableParto = Prenez.CalcularFechaProbableParto(Hoy.AddDays(-280)),
        };
        var animales = new Mock<IAnimalRepository>();
        animales.Setup(r => r.ObtenerPorIdAsync(RanchoId, madre.Id)).ReturnsAsync(madre);
        var agregados = new List<Animal>();
        animales.Setup(r => r.Agregar(It.IsAny<Animal>())).Callback<Animal>(agregados.Add);
        var preneces = new Mock<IPrenezRepository>();
        preneces.Setup(r => r.ObtenerPorIdAsync(madre.Id, prenez.Id)).ReturnsAsync(prenez);
        preneces.Setup(r => r.ListarPorAnimalAsync(madre.Id)).ReturnsAsync(conPrenez ? new List<Prenez> { prenez } : new List<Prenez>());
        var corrales = new Mock<ICorralRepository>();
        if (corral is not null)
        {
            corrales.Setup(r => r.ObtenerPorIdAsync(RanchoId, corral.Id)).ReturnsAsync(corral);
            corrales.Setup(r => r.ListarAnimalesActivosAsync(corral.Id))
                .ReturnsAsync(Enumerable.Range(0, ocupados).Select(_ => new Animal()).ToList());
        }
        var movimientos = new Mock<IMovimientoCorralRepository>();
        var usuario = new Mock<ICurrentUserContext>();
        usuario.Setup(u => u.RanchoId).Returns(RanchoId);
        var uow = new Mock<IUnitOfWork>();
        var servicio = new PrenezService(preneces.Object, animales.Object, usuario.Object, uow.Object,
            SinLimites.Plan(), corrales.Object, movimientos.Object);
        return new Contexto(servicio, prenez, animales, movimientos, uow, agregados);
    }

    [Fact]
    public async Task Parto_ConCria_RegistraUnNacidoEnElRanchoHijoDeLaMadre()
    {
        var madre = Madre();
        var c = Crear(madre);

        var r = await c.Servicio.RegistrarPartoAsync(madre.Id, c.Prenez.Id, new RegistrarPartoRequest(
            Hoy, [new CriaRequest("ar-009", SexoAnimal.Macho, 34, "Lucero")]));

        var cria = Assert.Single(c.Agregados);
        Assert.Equal("AR-009", cria.Arete);
        Assert.Equal(OrigenAnimal.Nacimiento, cria.Origen);
        Assert.Equal(madre.Id, cria.MadreId);
        Assert.Equal("Brahman", cria.Raza);
        Assert.Equal(Hoy, cria.FechaNacimiento);
        Assert.Equal(34m, cria.PesoNacimiento);
        Assert.Null(cria.FechaIngreso);
        Assert.Equal(EstadoAnimal.Activo, cria.Estado);
        Assert.False(r.Abierta);
        Assert.Equal("AR-006", Assert.Single(r.Crias!).MadreArete);
        c.Uow.Verify(x => x.GuardarCambiosAsync(), Times.Once);
    }

    [Fact]
    public async Task Parto_SinCrias_SoloCierraLaPrenez()
    {
        var madre = Madre();
        var c = Crear(madre);

        var r = await c.Servicio.RegistrarPartoAsync(madre.Id, c.Prenez.Id, new RegistrarPartoRequest(Hoy));

        Assert.Empty(c.Agregados);
        Assert.Empty(r.Crias!);
        Assert.Equal(Hoy, r.FechaParto);
    }

    [Fact]
    public async Task Parto_ConMellizos_RegistraLasDosCrias()
    {
        var madre = Madre();
        var c = Crear(madre);

        await c.Servicio.RegistrarPartoAsync(madre.Id, c.Prenez.Id, new RegistrarPartoRequest(
            Hoy, [new CriaRequest("AR-010", SexoAnimal.Hembra, 28), new CriaRequest("AR-011", SexoAnimal.Macho, 30)]));

        Assert.Equal(2, c.Agregados.Count);
        Assert.All(c.Agregados, a => Assert.Equal(madre.Id, a.MadreId));
    }

    [Fact]
    public async Task Parto_ConIdentificacionExistente_NoGuardaNada()
    {
        var madre = Madre();
        var c = Crear(madre);
        c.Animales.Setup(r => r.ExisteAreteAsync(RanchoId, "AR-001", null)).ReturnsAsync(true);

        var ex = await Assert.ThrowsAsync<ReglaDeNegocioException>(() => c.Servicio.RegistrarPartoAsync(
            madre.Id, c.Prenez.Id, new RegistrarPartoRequest(Hoy, [new CriaRequest("AR-001", SexoAnimal.Hembra)])));

        Assert.Contains("AR-001", ex.Message);
        Assert.Empty(c.Agregados);
        Assert.Null(c.Prenez.FechaParto);
        c.Uow.Verify(x => x.GuardarCambiosAsync(), Times.Never);
    }

    [Fact]
    public async Task Parto_ConIdentificacionRepetidaEntreCrias_SeRechaza()
    {
        var madre = Madre();
        var c = Crear(madre);

        await Assert.ThrowsAsync<ReglaDeNegocioException>(() => c.Servicio.RegistrarPartoAsync(madre.Id, c.Prenez.Id,
            new RegistrarPartoRequest(Hoy, [new CriaRequest("AR-020", SexoAnimal.Hembra), new CriaRequest("ar-020", SexoAnimal.Macho)])));

        Assert.Null(c.Prenez.FechaParto);
    }

    [Fact]
    public async Task Parto_ConPesoAlNacerFueraDeRango_SeRechaza()
    {
        var madre = Madre();
        var c = Crear(madre);

        var ex = await Assert.ThrowsAsync<ReglaDeNegocioException>(() => c.Servicio.RegistrarPartoAsync(madre.Id, c.Prenez.Id,
            new RegistrarPartoRequest(Hoy, [new CriaRequest("AR-021", SexoAnimal.Hembra, 120)])));

        Assert.StartsWith("Cría:", ex.Message);
    }

    [Fact]
    public async Task Parto_ConMasDeTresCrias_SeRechaza()
    {
        var madre = Madre();
        var c = Crear(madre);
        var crias = Enumerable.Range(1, 4).Select(i => new CriaRequest($"AR-03{i}", SexoAnimal.Hembra)).ToList();

        await Assert.ThrowsAsync<ReglaDeNegocioException>(
            () => c.Servicio.RegistrarPartoAsync(madre.Id, c.Prenez.Id, new RegistrarPartoRequest(Hoy, crias)));
    }

    [Fact]
    public async Task Parto_LaCriaQuedaEnElCorralDeLaMadre()
    {
        var corral = new Corral { Id = Guid.NewGuid(), RanchoId = RanchoId, Nombre = "Corral Sur", Capacidad = 8 };
        var madre = Madre(corral.Id);
        var c = Crear(madre, corral, ocupados: 5);

        var r = await c.Servicio.RegistrarPartoAsync(madre.Id, c.Prenez.Id,
            new RegistrarPartoRequest(Hoy, [new CriaRequest("AR-040", SexoAnimal.Hembra, 30)]));

        Assert.Equal(corral.Id, Assert.Single(c.Agregados).CorralId);
        Assert.Null(r.Aviso);
        c.Movimientos.Verify(m => m.Agregar(It.Is<MovimientoCorral>(x => x.CorralDestinoId == corral.Id)), Times.Once);
    }

    [Fact]
    public async Task Parto_ConElCorralDeLaMadreLleno_LaCriaQuedaSinCorralYSeAvisa()
    {
        var corral = new Corral { Id = Guid.NewGuid(), RanchoId = RanchoId, Nombre = "Corral Sur", Capacidad = 8 };
        var madre = Madre(corral.Id);
        var c = Crear(madre, corral, ocupados: 8);

        var r = await c.Servicio.RegistrarPartoAsync(madre.Id, c.Prenez.Id,
            new RegistrarPartoRequest(Hoy, [new CriaRequest("AR-041", SexoAnimal.Macho, 33)]));

        Assert.Null(Assert.Single(c.Agregados).CorralId);
        Assert.Contains("Corral Sur", r.Aviso);
        c.Movimientos.Verify(m => m.Agregar(It.IsAny<MovimientoCorral>()), Times.Never);
    }

    // ---------- Nacimiento registrado desde Animales ----------

    [Fact]
    public async Task Nacimiento_SinPrenezRegistrada_SoloRegistraLasCrias()
    {
        var madre = Madre();
        var c = Crear(madre, conPrenez: false);

        var r = await c.Servicio.RegistrarNacimientoAsync(madre.Id, new RegistrarNacimientoRequest(
            Hoy.AddDays(-2), [new CriaRequest("AR-050", SexoAnimal.Hembra, 29)]));

        var cria = Assert.Single(c.Agregados);
        Assert.Equal(OrigenAnimal.Nacimiento, cria.Origen);
        Assert.Equal(madre.Id, cria.MadreId);
        Assert.Equal(Hoy.AddDays(-2), cria.FechaNacimiento);
        Assert.False(r.CerroPrenez);
        Assert.Null(c.Prenez.FechaParto);
        c.Uow.Verify(x => x.GuardarCambiosAsync(), Times.Once);
    }

    [Fact]
    public async Task Nacimiento_ConPrenezAbierta_SeRegistraComoSuParto()
    {
        var madre = Madre();
        var c = Crear(madre);

        var r = await c.Servicio.RegistrarNacimientoAsync(madre.Id, new RegistrarNacimientoRequest(
            Hoy, [new CriaRequest("AR-051", SexoAnimal.Macho, 33)]));

        Assert.True(r.CerroPrenez);
        Assert.Equal(Hoy, c.Prenez.FechaParto);
        Assert.Equal("AR-051", Assert.Single(r.Crias).Arete);
    }

    [Fact]
    public async Task Nacimiento_SinCrias_SeRechaza()
    {
        var madre = Madre();
        var c = Crear(madre, conPrenez: false);

        var ex = await Assert.ThrowsAsync<ReglaDeNegocioException>(
            () => c.Servicio.RegistrarNacimientoAsync(madre.Id, new RegistrarNacimientoRequest(Hoy, [])));

        Assert.Contains("al menos una cría", ex.Message);
    }

    [Fact]
    public async Task Nacimiento_ConFechaFutura_SeRechaza()
    {
        var madre = Madre();
        var c = Crear(madre, conPrenez: false);

        await Assert.ThrowsAsync<ReglaDeNegocioException>(() => c.Servicio.RegistrarNacimientoAsync(madre.Id,
            new RegistrarNacimientoRequest(Hoy.AddDays(1), [new CriaRequest("AR-052", SexoAnimal.Hembra)])));

        Assert.Empty(c.Agregados);
    }

    [Fact]
    public async Task Nacimiento_DeUnMacho_SeRechaza()
    {
        var padre = Madre();
        padre.Sexo = SexoAnimal.Macho;
        var c = Crear(padre, conPrenez: false);

        await Assert.ThrowsAsync<ReglaDeNegocioException>(() => c.Servicio.RegistrarNacimientoAsync(padre.Id,
            new RegistrarNacimientoRequest(Hoy, [new CriaRequest("AR-053", SexoAnimal.Hembra)])));
    }
}
