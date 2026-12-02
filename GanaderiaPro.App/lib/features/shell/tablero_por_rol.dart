import 'package:flutter/material.dart';

import '../../core/animal.dart';
import '../../core/api_client.dart';
import '../../core/corral.dart';
import '../../core/formato.dart';
import '../../core/pendientes.dart';
import '../../core/sanidad.dart';
import '../../core/tablero.dart';
import '../../core/widgets/componentes.dart';
import '../ganado/ficha_animal_screen.dart';

// Tablero propio de cada colaborador: muestra primero lo que le toca hacer
// según su rol, en lugar del resumen general del propietario.
class TableroPorRol extends StatelessWidget {
  const TableroPorRol({super.key, required this.rol});

  // Veterinario, EncargadoCorrales o EncargadoIngreso.
  final String rol;

  static bool tieneTableroPropio(String? rol) =>
      rol == 'Veterinario' || rol == 'EncargadoCorrales' || rol == 'EncargadoIngreso';

  static String subtitulo(String? rol) => switch (rol) {
    'Veterinario' => 'Vacunas, tratamientos y partos que requieren tu atención.',
    'EncargadoCorrales' => 'Ocupación de los corrales y animales por ubicar.',
    'EncargadoIngreso' => 'Altas recientes y animales con datos por completar.',
    _ => 'Resumen de tu rancho y accesos rápidos.',
  };

  @override
  Widget build(BuildContext context) => switch (rol) {
    'Veterinario' => const _TableroVeterinario(),
    'EncargadoCorrales' => const _TableroCorrales(),
    'EncargadoIngreso' => const _TableroIngreso(),
    _ => const SizedBox.shrink(),
  };
}

// ---------------- Veterinario ----------------

class _TableroVeterinario extends StatefulWidget {
  const _TableroVeterinario();

  @override
  State<_TableroVeterinario> createState() => _TableroVeterinarioState();
}

class _TableroVeterinarioState extends State<_TableroVeterinario> {
  final _api = ApiClient();
  late final _pendientes = _api.listarPendientes();
  late final _tratamientos = _api.listarTratamientosDelRancho(terminados: false);
  late final _partos = _api.listarProximasAParir();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.wait([_pendientes, _tratamientos, _partos]),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const _ErrorCarga();
        final listo = snapshot.connectionState == ConnectionState.done;
        final pendientes = listo ? (snapshot.data![0] as List<Pendiente>) : const <Pendiente>[];
        final tratamientos = listo ? (snapshot.data![1] as List<Tratamiento>) : const <Tratamiento>[];
        final partos = listo ? (snapshot.data![2] as List<ProximaAParir>) : const <ProximaAParir>[];
        final vencidas = pendientes.where((p) => p.vencida).length;
        final ordenadas = [...pendientes]..sort((a, b) => a.fechaProximaDosis.compareTo(b.fechaProximaDosis));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Indicadores([
              TarjetaIndicador(etiqueta: 'Vacunas vencidas', valor: listo ? vencidas : null, icono: Icons.event_busy),
              TarjetaIndicador(
                etiqueta: 'Vacunas por aplicar',
                valor: listo ? pendientes.length - vencidas : null,
                icono: Icons.vaccines_outlined,
              ),
              TarjetaIndicador(
                etiqueta: 'Tratamientos en curso',
                valor: listo ? tratamientos.length : null,
                icono: Icons.medication_outlined,
              ),
              TarjetaIndicador(
                etiqueta: 'Próximas a parir',
                valor: listo ? partos.length : null,
                icono: Icons.child_friendly,
              ),
            ]),
            const SizedBox(height: 16),
            _Columnas([
              _Lista(
                titulo: 'Vacunas por aplicar',
                icono: Icons.vaccines_outlined,
                cargando: !listo,
                vacio: 'No hay dosis pendientes.',
                ruta: '/sanidad',
                textoRuta: 'Ir a Sanidad',
                filas: [
                  for (final p in ordenadas.take(6))
                    _Fila(
                      animalId: p.animalId,
                      titulo: '${_animal(p.arete, p.nombreAnimal)} — ${p.vacuna}',
                      subtitulo: 'Próxima dosis ${formatearFecha(p.fechaProximaDosis)}',
                      etiqueta: p.vencida ? 'Vencida' : _enDias(p.fechaProximaDosis),
                      alerta: p.vencida,
                    ),
                ],
              ),
              _Lista(
                titulo: 'Tratamientos en curso',
                icono: Icons.medication_outlined,
                cargando: !listo,
                vacio: 'No hay tratamientos en curso.',
                ruta: '/sanidad',
                textoRuta: 'Ir a Sanidad',
                filas: [
                  for (final t in tratamientos.take(6))
                    _Fila(
                      animalId: t.animalId,
                      titulo: '${t.animal} — ${t.diagnostico}',
                      subtitulo: '${t.medicamento} · ${t.dosis}',
                      etiqueta: t.avance,
                    ),
                ],
              ),
              _Lista(
                titulo: 'Próximas a parir (30 días)',
                icono: Icons.child_friendly,
                cargando: !listo,
                vacio: 'No hay partos previstos en los próximos 30 días.',
                filas: [
                  for (final p in partos.take(6))
                    _Fila(
                      animalId: p.animalId,
                      titulo: _animal(p.arete, p.nombre),
                      subtitulo: 'Parto probable ${formatearFecha(p.fechaProbableParto)}',
                      etiqueta: p.diasRestantes < 0
                          ? 'Atrasado ${-p.diasRestantes} d'
                          : p.diasRestantes == 0
                          ? 'Hoy'
                          : 'En ${p.diasRestantes} d',
                      alerta: p.diasRestantes <= 7,
                    ),
                ],
              ),
            ]),
          ],
        );
      },
    );
  }
}

// ---------------- Encargado de corrales ----------------

class _TableroCorrales extends StatefulWidget {
  const _TableroCorrales();

  @override
  State<_TableroCorrales> createState() => _TableroCorralesState();
}

class _TableroCorralesState extends State<_TableroCorrales> {
  final _api = ApiClient();
  late final _corrales = _api.listarCorrales();
  late final _animales = _api.buscarAnimales(estado: 'Activo');

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FutureBuilder(
      future: Future.wait([_corrales, _animales]),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const _ErrorCarga();
        final listo = snapshot.connectionState == ConnectionState.done;
        final corrales = listo ? (snapshot.data![0] as List<Corral>) : const <Corral>[];
        final animales = listo ? (snapshot.data![1] as List<Animal>) : const <Animal>[];
        final sinCorral = animales.where((a) => a.corralId == null).toList();
        final ocupados = corrales.fold<int>(0, (t, c) => t + c.animalesActivos);
        final llenos = corrales.where((c) => c.animalesActivos >= c.capacidad).length;
        final ordenados = [...corrales]..sort((a, b) => b.porcentajeOcupacion.compareTo(a.porcentajeOcupacion));

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Indicadores([
              TarjetaIndicador(etiqueta: 'Corrales activos', valor: listo ? corrales.length : null, icono: Icons.fence),
              TarjetaIndicador(etiqueta: 'Animales en corrales', valor: listo ? ocupados : null, icono: Icons.pets_outlined),
              TarjetaIndicador(
                etiqueta: 'Animales sin corral',
                valor: listo ? sinCorral.length : null,
                icono: Icons.wrong_location_outlined,
              ),
              TarjetaIndicador(etiqueta: 'Corrales llenos', valor: listo ? llenos : null, icono: Icons.block),
            ]),
            const SizedBox(height: 16),
            _Columnas([
              _Lista(
                titulo: 'Ocupación de los corrales',
                icono: Icons.fence,
                cargando: !listo,
                vacio: 'No hay corrales activos.',
                ruta: '/corrales',
                textoRuta: 'Ir a Corrales',
                filas: [
                  for (final c in ordenados)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(c.nombre, style: tema.textTheme.titleSmall)),
                              Text(
                                '${c.animalesActivos} / ${c.capacidad} · ${c.porcentajeOcupacion} %',
                                style: tema.textTheme.bodySmall?.copyWith(
                                  color: c.animalesActivos >= c.capacidad ? tema.colorScheme.error : null,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (c.porcentajeOcupacion / 100).clamp(0, 1).toDouble(),
                              minHeight: 8,
                              color: c.animalesActivos >= c.capacidad ? tema.colorScheme.error : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            c.animalesActivos >= c.capacidad
                                ? 'Lleno'
                                : '${c.capacidad - c.animalesActivos} lugares libres',
                            style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              _Lista(
                titulo: 'Animales sin corral',
                icono: Icons.wrong_location_outlined,
                cargando: !listo,
                vacio: 'Todos los animales activos tienen corral.',
                ruta: '/corrales',
                textoRuta: 'Asignar en Corrales',
                filas: [
                  for (final a in sinCorral.take(8))
                    _Fila(
                      animalId: a.id,
                      titulo: _animal(a.arete, a.nombre),
                      subtitulo: '${a.categoria ?? a.sexo} · ${a.raza}',
                    ),
                  if (sinCorral.length > 8) _Mas(sinCorral.length - 8),
                ],
              ),
            ]),
          ],
        );
      },
    );
  }
}

// ---------------- Encargado de ingreso ----------------

class _TableroIngreso extends StatefulWidget {
  const _TableroIngreso();

  @override
  State<_TableroIngreso> createState() => _TableroIngresoState();
}

class _TableroIngresoState extends State<_TableroIngreso> {
  late final _animales = ApiClient().buscarAnimales(estado: 'Activo');

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Animal>>(
      future: _animales,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const _ErrorCarga();
        final listo = snapshot.connectionState == ConnectionState.done;
        final animales = snapshot.data ?? const <Animal>[];
        final hoy = DateTime.now();
        bool esteMes(DateTime? f) => f != null && f.year == hoy.year && f.month == hoy.month;
        final ingresos = animales.where((a) => !a.nacidoEnElRancho && esteMes(a.fechaIngreso)).length;
        final nacimientos = animales.where((a) => a.nacidoEnElRancho && esteMes(a.fechaNacimiento)).length;
        final sinPeso = animales.where((a) => a.peso == null).toList();
        final recientes = [...animales]..sort((a, b) => b.fechaRegistro.compareTo(a.fechaRegistro));
        final pendientes = RegistrosPendientes.instancia.animales.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (pendientes > 0) ...[
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.cloud_upload_outlined),
                  title: Text(
                    pendientes == 1
                        ? '1 animal registrado sin conexión espera sincronizarse.'
                        : '$pendientes animales registrados sin conexión esperan sincronizarse.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            _Indicadores([
              TarjetaIndicador(etiqueta: 'Animales activos', valor: listo ? animales.length : null, icono: Icons.pets_outlined),
              TarjetaIndicador(etiqueta: 'Ingresos del mes', valor: listo ? ingresos : null, icono: Icons.local_shipping_outlined),
              TarjetaIndicador(etiqueta: 'Nacimientos del mes', valor: listo ? nacimientos : null, icono: Icons.child_friendly),
              TarjetaIndicador(etiqueta: 'Sin peso registrado', valor: listo ? sinPeso.length : null, icono: Icons.scale_outlined),
            ]),
            const SizedBox(height: 16),
            _Columnas([
              _Lista(
                titulo: 'Últimos registrados',
                icono: Icons.history,
                cargando: !listo,
                vacio: 'Todavía no hay animales registrados.',
                ruta: '/ganado',
                textoRuta: 'Registrar ingreso o nacimiento',
                filas: [
                  for (final a in recientes.take(6))
                    _Fila(
                      animalId: a.id,
                      titulo: _animal(a.arete, a.nombre),
                      subtitulo: 'Registrado el ${formatearFecha(a.fechaRegistro.toLocal())} · ${a.raza}',
                      etiqueta: a.nacidoEnElRancho ? 'Nacimiento' : 'Ingreso',
                    ),
                ],
              ),
              _Lista(
                titulo: 'Sin peso registrado',
                icono: Icons.scale_outlined,
                cargando: !listo,
                vacio: 'Todos los animales tienen un peso registrado.',
                ruta: '/ganado',
                textoRuta: 'Ir a Animales',
                filas: [
                  for (final a in sinPeso.take(8))
                    _Fila(
                      animalId: a.id,
                      titulo: _animal(a.arete, a.nombre),
                      subtitulo: '${a.categoria ?? a.sexo} · ${a.corral ?? 'Sin corral'}',
                    ),
                  if (sinPeso.length > 8) _Mas(sinPeso.length - 8),
                ],
              ),
            ]),
          ],
        );
      },
    );
  }
}

// ---------------- Piezas comunes ----------------

String _animal(String arete, String? nombre) => nombre == null ? arete : '$arete · $nombre';

String _enDias(DateTime fecha) {
  final hoy = DateTime.now();
  final dias = DateTime(fecha.year, fecha.month, fecha.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
  return dias == 0 ? 'Hoy' : 'En $dias d';
}

class _Indicadores extends StatelessWidget {
  const _Indicadores(this.tarjetas);

  final List<Widget> tarjetas;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, restricciones) {
      const espacio = 12.0;
      final columnas = restricciones.maxWidth >= 600 ? 4 : 2;
      final ancho = (restricciones.maxWidth - espacio * (columnas - 1)) / columnas;
      return Wrap(
        spacing: espacio,
        runSpacing: espacio,
        children: [for (final t in tarjetas) SizedBox(width: ancho, child: t)],
      );
    },
  );
}

// Dos o tres listas lado a lado en pantallas anchas; una debajo de otra en el celular.
class _Columnas extends StatelessWidget {
  const _Columnas(this.hijos);

  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, restricciones) {
      const espacio = 16.0;
      final columnas = restricciones.maxWidth >= 1100 ? hijos.length : (restricciones.maxWidth >= 700 ? 2 : 1);
      final ancho = (restricciones.maxWidth - espacio * (columnas - 1)) / columnas;
      return Wrap(
        spacing: espacio,
        runSpacing: espacio,
        children: [for (final h in hijos) SizedBox(width: ancho, child: h)],
      );
    },
  );
}

class _Lista extends StatelessWidget {
  const _Lista({
    required this.titulo,
    required this.icono,
    required this.filas,
    required this.vacio,
    required this.cargando,
    this.ruta,
    this.textoRuta,
  });

  final String titulo;
  final IconData icono;
  final List<Widget> filas;
  final String vacio;
  final bool cargando;
  final String? ruta;
  final String? textoRuta;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icono, size: 20, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(titulo, style: tema.textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 8),
            if (cargando)
              const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: LinearProgressIndicator())
            else if (filas.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(vacio, style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
              )
            else
              ...filas,
            if (ruta != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(ruta!, (r) => false),
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: Text(textoRuta ?? 'Ver todo'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.animalId, required this.titulo, required this.subtitulo, this.etiqueta, this.alerta = false});

  final String animalId;
  final String titulo;
  final String subtitulo;
  final String? etiqueta;
  final bool alerta;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitulo, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: etiqueta == null
          ? null
          : Text(
              etiqueta!,
              style: tema.textTheme.labelMedium?.copyWith(
                color: alerta ? tema.colorScheme.error : tema.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FichaAnimalScreen(animalId: animalId))),
    );
  }
}

class _Mas extends StatelessWidget {
  const _Mas(this.cantidad);

  final int cantidad;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      cantidad == 1 ? 'y 1 más' : 'y $cantidad más',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _ErrorCarga extends StatelessWidget {
  const _ErrorCarga();

  @override
  Widget build(BuildContext context) => const Card(
    margin: EdgeInsets.zero,
    child: Padding(padding: EdgeInsets.all(20), child: Text('No se pudo cargar el tablero. Volvé a intentar en un momento.')),
  );
}
