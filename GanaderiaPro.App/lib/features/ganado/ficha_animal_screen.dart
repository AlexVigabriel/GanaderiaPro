import 'package:flutter/material.dart';

import '../../core/animal.dart';
import '../../core/api_client.dart';
import '../../core/conexion.dart';
import '../../core/formato.dart';
import '../../core/permisos.dart';
import '../../core/sesion_actual.dart';
import '../../core/widgets/componentes.dart';
import '../shell/app_shell.dart';
import 'baja_animal_dialog.dart';
import 'editar_animal_screen.dart';
import 'listado_animales_screen.dart';
import '../corrales/cambiar_corral_dialog.dart';
import '../sanidad/vacunaciones_widgets.dart';
import 'historial_animal.dart';
import 'pesajes_animal.dart';
import 'reproduccion_animal.dart';

// HU-19: ficha completa del animal.
class FichaAnimalScreen extends StatefulWidget {
  const FichaAnimalScreen({super.key, required this.animalId});

  final String animalId;

  @override
  State<FichaAnimalScreen> createState() => _FichaAnimalScreenState();
}

class _FichaAnimalScreenState extends State<FichaAnimalScreen> {
  final _api = ApiClient();
  late Future<Animal> _futuroAnimal;
  bool _eliminando = false;

  @override
  void initState() {
    super.initState();
    _futuroAnimal = _api.obtenerAnimal(widget.animalId);
    EstadoConexion.instancia.addListener(_cambioConexion);
  }

  @override
  void dispose() {
    EstadoConexion.instancia.removeListener(_cambioConexion);
    super.dispose();
  }

  void _cambioConexion() {
    if (mounted) setState(() {});
  }

  // RN-13: sin conexión no se edita, ni se da de baja, ni se elimina.
  bool get _enLinea => EstadoConexion.instancia.enLinea;
  String _ayuda(String accion) => _enLinea ? accion : '$accion · Requiere conexión';
  VoidCallback? _accion(VoidCallback accion) => _eliminando || !_enLinea ? null : accion;

  // Con llaves: si setState recibe "() => x = futuro", devuelve ese Future y
  // Flutter corta la recarga (la pantalla quedaba sin actualizar).
  void _recargar() => setState(() {
    _futuroAnimal = _api.obtenerAnimal(widget.animalId);
  });

  void _avisar(String mensaje) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));

  Future<void> _editar(Animal animal) async {
    final guardado = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => EditarAnimalScreen(animal: animal)));
    if (guardado == true && mounted) {
      _avisar('Cambios guardados.');
      _recargar();
    }
  }

  Future<void> _darDeBaja(Animal animal) async {
    final actualizado = await abrirRegistroBaja(context, animal);
    if (actualizado == null || !mounted) return;
    _avisar('${animal.arete} quedó como ${actualizado.estado}.');
    _recargar();
  }

  bool _puede(String modulo) => SesionActual.instancia.puedeEditar(modulo);

  Future<void> _cambiarCorral(Animal animal) async {
    final guardado = await abrirCambioCorral(context, animal);
    if (guardado != true || !mounted) return;
    _avisar('Corral actualizado.');
    _recargar();
  }

  // HU-21: eliminar, solo para corregir registros cargados por error.
  Future<void> _eliminar(Animal animal) async {
    if (!await confirmarEliminacion(context, animal) || !mounted) return;

    setState(() => _eliminando = true);
    try {
      await _api.eliminarAnimal(animal.id);
      if (!mounted) return;
      _avisar('Animal ${animal.arete} eliminado.');
      // El listado se refresca solo al volver a quedar visible (RouteAware).
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) _avisar(e.mensaje);
    } catch (_) {
      if (mounted) _avisar('No se pudo conectar con el servidor.');
    } finally {
      if (mounted) setState(() => _eliminando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      seccionActiva: '/ganado',
      body: FutureBuilder<Animal>(
        future: _futuroAnimal,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final mensaje = snapshot.error is ApiException
                ? (snapshot.error as ApiException).mensaje
                : 'No se pudo conectar con el servidor.';
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(mensaje),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: _recargar, child: const Text('Reintentar')),
                ],
              ),
            );
          }
          return _ficha(snapshot.data!);
        },
      ),
    );
  }

  Widget _ficha(Animal animal) {
    final tema = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Volver a Animales'),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(animal.arete, style: tema.textTheme.headlineMedium),
                            EtiquetaCategoria(animal.categoria),
                            EtiquetaEstado(animal.estado),
                          ],
                        ),
                        if (animal.nombre != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            animal.nombre!,
                            style: tema.textTheme.titleMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_puede(Modulos.ganado)) ...[
                    BotonAccion(
                      icono: Icons.edit_outlined,
                      tooltip: _ayuda('Editar'),
                      onPressed: _accion(() => _editar(animal)),
                    ),
                    const SizedBox(width: 8),
                  ],
                  // HU-34: mover de corral es del módulo Corrales.
                  if (animal.activo && _puede(Modulos.corrales)) ...[
                    BotonAccion(
                      icono: Icons.fence,
                      tooltip: _ayuda('Cambiar corral'),
                      onPressed: _accion(() => _cambiarCorral(animal)),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (animal.activo && _puede(Modulos.ganado)) ...[
                    BotonAccion(
                      tooltip: _ayuda('Registrar baja'),
                      peligro: true,
                      dibujo: (color) => IconoCalavera(color: color),
                      onPressed: _accion(() => _darDeBaja(animal)),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (_puede(Modulos.ganado))
                    BotonAccion(
                      icono: Icons.delete_outline,
                      tooltip: _ayuda('Eliminar'),
                      peligro: true,
                      onPressed: _accion(() => _eliminar(animal)),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Datos del animal', style: tema.textTheme.titleMedium),
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (context, restricciones) {
                          final columnas = restricciones.maxWidth >= 720 ? 3 : (restricciones.maxWidth >= 440 ? 2 : 1);
                          final ancho = (restricciones.maxWidth - 24 * (columnas - 1)) / columnas;
                          final nacimiento = animal.fechaNacimiento;
                          final datos = <(String, String)>[
                            ('Sexo', animal.sexo),
                            if (animal.sexo == 'Macho') ('Castrado', animal.castrado ? 'Sí' : 'No'),
                            ('Raza', animal.raza),
                            ('Corral', animal.corral ?? 'Sin corral'),
                            ('Color', animal.color ?? '—'),
                            (
                              'Fecha de nacimiento',
                              nacimiento == null ? '—' : '${formatearFecha(nacimiento)} (${describirEdad(nacimiento)})',
                            ),
                            ('Peso al nacer', formatearPeso(animal.pesoNacimiento)),
                            ('Peso actual', formatearPeso(animal.peso)),
                            // Origen: nacido en el rancho (con su madre) o ingreso por compra o traslado.
                            if (animal.nacidoEnElRancho) ...[
                              ('Origen', 'Nacido en el rancho'),
                              ('Madre', animal.madreArete ?? '—'),
                            ] else ...[
                              ('Origen', 'Ingreso (compra o traslado)'),
                              (
                                'Fecha de ingreso',
                                animal.fechaIngreso == null ? '—' : formatearFecha(animal.fechaIngreso!),
                              ),
                              if (animal.procedencia != null) ('Procedencia', animal.procedencia!),
                            ],
                            ('Registrado el', formatearFecha(animal.fechaRegistro.toLocal())),
                          ];
                          return Wrap(
                            spacing: 24,
                            runSpacing: 20,
                            children: [
                              for (final (etiqueta, valor) in datos)
                                SizedBox(
                                  width: ancho,
                                  child: etiqueta == 'Madre' && animal.madreId != null
                                      ? _Dato(
                                          etiqueta: etiqueta,
                                          valor: valor,
                                          onTap: () => Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => FichaAnimalScreen(animalId: animal.madreId!),
                                            ),
                                          ),
                                        )
                                      : _Dato(etiqueta: etiqueta, valor: valor),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TarjetaPesajes(animal: animal, onPesoActualizado: _recargar),
              const SizedBox(height: 16),
              TarjetaHistorialSanitario(animal: animal),
              // HU-56: solo hembras, y solo si el rol puede ver Reproducción.
              if (animal.sexo == 'Hembra' && SesionActual.instancia.puedeVer(Modulos.reproduccion)) ...[
                const SizedBox(height: 16),
                TarjetaReproduccion(animal: animal),
              ],
              if (!animal.activo) ...[
                const SizedBox(height: 16),
                _tarjetaBaja(animal, tema),
              ],
              const SizedBox(height: 16),
              TarjetaHistorial(animal: animal),
              if (animal.observaciones != null) ...[
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Observaciones', style: tema.textTheme.titleMedium),
                        const SizedBox(height: 12),
                        Text(animal.observaciones!),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// HU-54: datos de la venta o el fallecimiento.
Widget _tarjetaBaja(Animal animal, ThemeData tema) {
  final color = tema.colorScheme.error;
  return Card(
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: color.withValues(alpha: 0.35)),
    ),
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconoCalavera(color: color, tamano: 22),
              const SizedBox(width: 10),
              Text('Baja registrada', style: tema.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 48,
            runSpacing: 16,
            children: [
              _Dato(etiqueta: 'Motivo', valor: animal.estado == 'Vendido' ? 'Venta' : 'Fallecimiento'),
              _Dato(etiqueta: 'Fecha', valor: animal.fechaBaja == null ? '—' : formatearFecha(animal.fechaBaja!)),
              if (animal.textoCausaMuerte != null) _Dato(etiqueta: 'Causa de muerte', valor: animal.textoCausaMuerte!),
              if (animal.fechaNacimiento != null && animal.fechaBaja != null && animal.estado == 'Fallecido')
                _Dato(
                  etiqueta: 'Edad al morir',
                  valor: describirEdad(animal.fechaNacimiento!, hasta: animal.fechaBaja),
                ),
            ],
          ),
          if (animal.observacionBaja != null) ...[
            const SizedBox(height: 16),
            _Dato(etiqueta: 'Notas', valor: animal.observacionBaja!),
          ],
        ],
      ),
    ),
  );
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor, this.onTap});

  final String etiqueta;
  final String valor;
  // Si tiene, el valor se muestra como enlace (por ejemplo, a la ficha de la madre).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta.toUpperCase(),
          style: tema.textTheme.labelSmall?.copyWith(
            letterSpacing: 1,
            fontWeight: FontWeight.w600,
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        if (onTap == null)
          Text(valor, style: tema.textTheme.bodyLarge)
        else
          InkWell(
            onTap: onTap,
            child: Text(
              valor,
              style: tema.textTheme.bodyLarge?.copyWith(
                color: tema.colorScheme.primary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
      ],
    );
  }
}
