import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/permisos.dart';
import '../../core/plan.dart';
import '../../core/route_observer.dart';
import '../../core/sesion_actual.dart';
import '../../core/tablero.dart';
import '../../core/widgets/componentes.dart';
import '../../core/widgets/plan_widgets.dart';
import '../../core/colaborador.dart';
import 'app_shell.dart';
import 'tablero_por_rol.dart';

// HU-12: tablero con los indicadores generales del rancho. Se recargan cada
// vez que la pantalla vuelve a quedar visible, sin recargar la aplicación.
// Los gráficos (HU-13) quedan para la Release 2.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  // Cada colaborador tiene su propio tablero; el propietario y los socios ven el resumen general.
  final String? _rol = SesionActual.instancia.rol;
  bool get _tableroPropio => TableroPorRol.tieneTableroPropio(_rol);
  int _version = 0;

  late Future<ResumenTablero> _resumen = ApiClient().obtenerResumenTablero();

  // Estado del equipo, solo para el propietario.
  late final Future<(List<Colaborador>, List<Colaborador>)?>? _equipo = SesionActual.instancia.esPropietario
      ? Future.wait([ApiClient().listarColaboradores(), ApiClient().listarSocios()])
            .then<(List<Colaborador>, List<Colaborador>)?>((l) => (l[0], l[1]))
            .catchError((_) => null)
      : null;

  // HU-58: "Tu plan" solo para el propietario (módulo Configuración).
  final Future<UsoPlan?>? _usoPlan = SesionActual.instancia.puedeVer(Modulos.configuracion)
      ? ApiClient().obtenerUsoPlan().then<UsoPlan?>((u) => u).catchError((_) => null)
      : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ruta = ModalRoute.of(context);
    if (ruta is PageRoute) routeObserver.subscribe(this, ruta);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  // Al volver de registrar o dar de baja un animal, los indicadores se
  // actualizan solos.
  @override
  void didPopNext() => _recargar();

  void _recargar() => setState(() {
        _version++;
        if (!_tableroPropio) _resumen = ApiClient().obtenerResumenTablero();
      });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final nombre = SesionActual.instancia.nombreUsuario?.split(' ').first;

    return AppShell(
      seccionActiva: '/',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EncabezadoPantalla(
              titulo: nombre == null ? 'Tablero' : 'Hola, $nombre',
              subtitulo: _rol == 'Socio'
                  ? 'Resumen de tu rancho. Como socio, podés consultar todo y exportarlo a Excel desde Animales.'
                  : TableroPorRol.subtitulo(_rol),
            ),
            const SizedBox(height: 28),
            if (_tableroPropio)
              TableroPorRol(key: ValueKey(_version), rol: _rol!)
            else ...[
            _IndicadoresTablero(resumen: _resumen, alReintentar: _recargar),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).pushNamedAndRemoveUntil('/ganado', (r) => false),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: tema.colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.pets_outlined, color: tema.colorScheme.primary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Animales', style: tema.textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(
                              'Cargá tu ganado y consultá la ficha de cada animal.',
                              style: tema.textTheme.bodyMedium?.copyWith(
                                color: tema.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_forward, color: tema.colorScheme.primary),
                    ],
                  ),
                ),
              ),
            ),
            if (_equipo != null) ...[
              const SizedBox(height: 16),
              _TarjetaEquipo(equipo: _equipo),
            ],
            if (_usoPlan != null) ...[
              const SizedBox(height: 16),
              FutureBuilder<UsoPlan?>(
                future: _usoPlan,
                builder: (context, snapshot) {
                  final uso = snapshot.data;
                  if (uso == null) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AvisoLimitePlan(uso: uso, recurso: 'Animales'),
                      AvisoLimitePlan(uso: uso, recurso: 'Colaboradores'),
                      TarjetaPlan(uso: uso),
                    ],
                  );
                },
              ),
            ],
            ],
          ],
        ),
      ),
    );
  }
}

// Resumen del equipo para el propietario: colaboradores activos, invitaciones pendientes y socios.
class _TarjetaEquipo extends StatelessWidget {
  const _TarjetaEquipo({required this.equipo});

  final Future<(List<Colaborador>, List<Colaborador>)?> equipo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FutureBuilder(
      future: equipo,
      builder: (context, snapshot) {
        final datos = snapshot.data;
        if (datos == null) return const SizedBox.shrink();
        final (colaboradores, socios) = datos;
        final activos = colaboradores.where((c) => c.estado == 'Activo').length;
        final pendientes = [...colaboradores, ...socios].where((c) => c.pendiente).length;
        final sociosActivos = socios.where((s) => s.estado == 'Activo').length;
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Icon(Icons.groups_outlined, color: tema.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tu equipo', style: tema.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        '$activos colaboradores activos · $sociosActivos socios · '
                        '${pendientes == 1 ? '1 invitación pendiente' : '$pendientes invitaciones pendientes'}',
                        style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/colaboradores', (r) => false),
                  child: const Text('Gestionar'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _IndicadoresTablero extends StatelessWidget {
  const _IndicadoresTablero({required this.resumen, required this.alReintentar});

  final Future<ResumenTablero> resumen;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ResumenTablero>(
      future: resumen,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final tema = Theme.of(context);
          return Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: tema.colorScheme.error),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('No se pudieron cargar los indicadores.')),
                  TextButton(onPressed: alReintentar, child: const Text('Reintentar')),
                ],
              ),
            ),
          );
        }

        // Mientras carga, las tarjetas muestran «—».
        final r = snapshot.data;
        final tarjetas = [
          TarjetaIndicador(etiqueta: 'Animales activos', valor: r?.animalesActivos, icono: Icons.pets_outlined),
          TarjetaIndicador(etiqueta: 'Machos activos', valor: r?.machosActivos, icono: Icons.male),
          TarjetaIndicador(etiqueta: 'Hembras activas', valor: r?.hembrasActivas, icono: Icons.female),
          TarjetaIndicador(etiqueta: 'Vacunados', valor: r?.vacunados, icono: Icons.verified_outlined),
          TarjetaIndicador(
            etiqueta: 'Vacunaciones pendientes',
            valor: r?.vacunacionesPendientes,
            icono: Icons.event_outlined,
          ),
          TarjetaIndicador(etiqueta: 'Próximas a parir', valor: r?.proximasAParir, icono: Icons.child_friendly),
          TarjetaIndicador(
            etiqueta: 'Fallecidos del año',
            valor: r?.fallecidosDelAnio,
            icono: Icons.heart_broken,
          ),
          TarjetaIndicador(etiqueta: 'Corrales activos', valor: r?.corralesActivos, icono: Icons.fence),
        ];

        return LayoutBuilder(
          builder: (context, restricciones) {
            // Como en el diseño: todas las tarjetas en una fila en pantallas
            // anchas, 4 por fila en tablet y 2 en celular.
            const espacio = 12.0;
            final columnas = restricciones.maxWidth >= 1080
                ? 8
                : restricciones.maxWidth >= 600
                    ? 4
                    : 2;
            final ancho = (restricciones.maxWidth - espacio * (columnas - 1)) / columnas;
            return Wrap(
              spacing: espacio,
              runSpacing: espacio,
              children: [for (final t in tarjetas) SizedBox(width: ancho, child: t)],
            );
          },
        );
      },
    );
  }
}
