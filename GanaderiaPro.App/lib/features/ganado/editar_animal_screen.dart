import 'package:flutter/material.dart';

import '../../core/animal.dart';
import '../../core/api_client.dart';
import '../../core/catalogos.dart';
import '../../core/validaciones_animal.dart';
import '../../core/widgets/componentes.dart';
import '../shell/app_shell.dart';
import 'baja_animal_dialog.dart';

// HU-20: edición de un animal. Devuelve true al guardar.
class EditarAnimalScreen extends StatefulWidget {
  const EditarAnimalScreen({super.key, required this.animal});

  final Animal animal;

  @override
  State<EditarAnimalScreen> createState() => _EditarAnimalScreenState();
}

class _EditarAnimalScreenState extends State<EditarAnimalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _api = ApiClient();

  late final _arete = TextEditingController(text: widget.animal.arete);
  late final _nombre = TextEditingController(text: widget.animal.nombre ?? '');
  late final _pesoNacimiento = TextEditingController(text: _textoPeso(widget.animal.pesoNacimiento));
  late final _peso = TextEditingController(text: _textoPeso(widget.animal.peso));
  late final _observaciones = TextEditingController(text: widget.animal.observaciones ?? '');
  late final _procedencia = TextEditingController(text: widget.animal.procedencia ?? '');
  late DateTime? _ingreso = widget.animal.fechaIngreso;
  String? _errorIngreso;
  late String _sexo = widget.animal.sexo;
  late String _raza = widget.animal.raza;
  late String? _color = widget.animal.color;
  late DateTime? _nacimiento = widget.animal.fechaNacimiento;
  late bool _castrado = widget.animal.castrado;
  // HU-54: estado y, si está de baja, sus datos (fecha, causa, notas).
  late String _estado = widget.animal.estado;
  late final _baja = DatosBajaFormulario.desde(widget.animal);
  String? _errorNacimiento;
  bool _guardando = false;

  static String _textoPeso(double? peso) => peso == null ? '' : peso.toString();

  @override
  void dispose() {
    for (final c in [_arete, _nombre, _pesoNacimiento, _peso, _observaciones, _procedencia]) {
      c.dispose();
    }
    _baja.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final errorFecha = validarFechaNacimiento(_nacimiento);
    final errorIngreso = widget.animal.nacidoEnElRancho ? null : validarFechaIngreso(_ingreso, _nacimiento);
    setState(() {
      _errorNacimiento = errorFecha;
      _errorIngreso = errorIngreso;
    });
    final formularioValido = _formKey.currentState!.validate();
    final bajaValida = _estado == 'Activo' || _baja.validar(_estado, _nacimiento);
    setState(() {});
    if (!formularioValido || errorFecha != null || errorIngreso != null || !bajaValida) return;

    setState(() => _guardando = true);
    try {
      await _api.editarAnimal(
        widget.animal.id,
        DatosAnimal(
          arete: normalizarIdentificacion(_arete.text),
          sexo: _sexo,
          raza: _raza,
          nombre: _nombre.text.trim().isEmpty ? null : _nombre.text.trim(),
          fechaNacimiento: _nacimiento,
          pesoNacimiento: leerPeso(_pesoNacimiento.text),
          peso: leerPeso(_peso.text),
          color: _color,
          observaciones: _observaciones.text.trim().isEmpty ? null : _observaciones.text.trim(),
          castrado: _castrado,
          fechaIngreso: _ingreso,
          procedencia: _procedencia.text.trim().isEmpty ? null : _procedencia.text.trim(),
        ),
      );
      // El estado se guarda aparte: cambia a Vendido/Fallecido con sus datos,
      // o vuelve a Activo y borra los datos de la baja.
      if (_estado != widget.animal.estado || _estado != 'Activo') {
        await _api.cambiarEstado(widget.animal.id, _baja.aDatos(_estado));
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No se pudo conectar con el servidor.')));
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return AppShell(
      seccionActiva: '/ganado',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _guardando ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('Volver'),
                  ),
                ),
                const SizedBox(height: 8),
                EncabezadoPantalla(titulo: 'Editar animal', subtitulo: 'Identificación ${widget.animal.arete}'),
                const SizedBox(height: 24),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: LayoutBuilder(
                        builder: (context, restricciones) {
                          final dosColumnas = restricciones.maxWidth >= 560;
                          final ancho = dosColumnas ? (restricciones.maxWidth - 16) / 2 : restricciones.maxWidth;
                          Widget campo(String etiqueta, Widget hijo, {bool completo = false}) => SizedBox(
                            width: completo ? restricciones.maxWidth : ancho,
                            child: _Etiquetado(etiqueta: etiqueta, child: hijo),
                          );

                          return Wrap(
                            spacing: 16,
                            runSpacing: 18,
                            children: [
                              campo(
                                'Identificación *',
                                TextFormField(
                                  controller: _arete,
                                  inputFormatters: formatoIdentificacion,
                                  decoration: const InputDecoration(hintText: 'Número de arete o caravana'),
                                  validator: validarArete,
                                ),
                              ),
                              campo(
                                'Nombre',
                                TextFormField(
                                  controller: _nombre,
                                  decoration: const InputDecoration(hintText: 'Opcional'),
                                  validator: (v) => validarLargo(v, 100),
                                ),
                              ),
                              campo(
                                'Sexo *',
                                DropdownButtonFormField<String>(
                                  initialValue: _sexo,
                                  items: const [
                                    DropdownMenuItem(value: 'Hembra', child: Text('Hembra')),
                                    DropdownMenuItem(value: 'Macho', child: Text('Macho')),
                                  ],
                                  onChanged: (v) => setState(() => _sexo = v ?? _sexo),
                                ),
                              ),
                              // HU-74: solo para machos; define si es Novillo.
                              if (_sexo == 'Macho')
                                campo(
                                  'Castrado',
                                  SwitchListTile(
                                    value: _castrado,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(_castrado ? 'Sí' : 'No'),
                                    onChanged: (v) => setState(() => _castrado = v),
                                  ),
                                ),
                              campo(
                                'Raza *',
                                DropdownButtonFormField<String>(
                                  initialValue: _raza,
                                  isExpanded: true,
                                  items: [
                                    for (final r in opcionesCon(razasBovinas, _raza))
                                      DropdownMenuItem(value: r, child: Text(r)),
                                  ],
                                  validator: validarRaza,
                                  onChanged: (v) => setState(() => _raza = v ?? _raza),
                                ),
                              ),
                              campo(
                                'Fecha de nacimiento *',
                                CampoFecha(
                                  valor: _nacimiento,
                                  errorText: _errorNacimiento,
                                  ayuda: avisoEdad(_nacimiento),
                                  onChanged: (f) => setState(() {
                                    _nacimiento = f;
                                    _errorNacimiento = null;
                                  }),
                                ),
                              ),
                              campo(
                                'Color',
                                DropdownButtonFormField<String?>(
                                  initialValue: _color,
                                  isExpanded: true,
                                  items: [
                                    const DropdownMenuItem<String?>(value: null, child: Text('Sin especificar')),
                                    for (final c in opcionesCon(coloresPelaje, _color))
                                      DropdownMenuItem<String?>(value: c, child: Text(c)),
                                  ],
                                  onChanged: (v) => setState(() => _color = v),
                                ),
                              ),
                              campo(
                                'Peso al nacer (kg)',
                                TextFormField(
                                  controller: _pesoNacimiento,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  validator: validarPesoNacimiento,
                                ),
                              ),
                              campo(
                                'Peso actual (kg)',
                                TextFormField(
                                  controller: _peso,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  validator: (v) => validarPeso(v, nacimiento: _nacimiento),
                                ),
                              ),
                              // Los nacidos en el rancho vienen del parto; los demás tienen datos de ingreso.
                              if (widget.animal.nacidoEnElRancho)
                                campo(
                                  'Origen',
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Text(
                                      'Nacido en el rancho${widget.animal.madreArete == null ? '' : ' · madre ${widget.animal.madreArete}'}',
                                    ),
                                  ),
                                  completo: true,
                                )
                              else ...[
                                campo(
                                  'Fecha de ingreso',
                                  CampoFecha(
                                    valor: _ingreso,
                                    titulo: 'Fecha de ingreso',
                                    primeraFecha: _nacimiento,
                                    errorText: _errorIngreso,
                                    onChanged: (f) => setState(() {
                                      _ingreso = f;
                                      _errorIngreso = null;
                                    }),
                                  ),
                                ),
                                campo(
                                  'Procedencia',
                                  TextFormField(
                                    controller: _procedencia,
                                    decoration: const InputDecoration(hintText: 'Ej. Feria de Montero, Estancia San José'),
                                    validator: (v) => validarObservacion(v, 100),
                                  ),
                                ),
                              ],
                              campo(
                                'Observaciones',
                                TextFormField(
                                  controller: _observaciones,
                                  maxLines: 3,
                                  decoration: const InputDecoration(hintText: 'Notas sobre el animal'),
                                  validator: validarObservacion,
                                ),
                                completo: true,
                              ),
                              campo(
                                'Estado',
                                DropdownButtonFormField<String>(
                                  initialValue: _estado,
                                  items: const [
                                    DropdownMenuItem(value: 'Activo', child: Text('Activo')),
                                    DropdownMenuItem(value: 'Vendido', child: Text('Vendido')),
                                    DropdownMenuItem(value: 'Fallecido', child: Text('Fallecido')),
                                  ],
                                  onChanged: (v) => setState(() {
                                    _estado = v ?? _estado;
                                    _baja.errores = {};
                                  }),
                                ),
                              ),
                              if (_estado != widget.animal.estado && _estado == 'Activo')
                                SizedBox(
                                  width: ancho,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 30),
                                    child: Text(
                                      'Al guardar se borran los datos de la baja.',
                                      style: tema.textTheme.bodyMedium?.copyWith(
                                        color: tema.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              if (_estado != 'Activo')
                                SizedBox(
                                  width: restricciones.maxWidth,
                                  child: Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: tema.colorScheme.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: tema.colorScheme.outlineVariant),
                                    ),
                                    child: CamposBaja(
                                      key: ValueKey(_estado),
                                      estado: _estado,
                                      datos: _baja,
                                      nacimiento: _nacimiento,
                                      onCambio: () => setState(() {}),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton(
                      onPressed: _guardando ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: _guardando ? null : _guardar,
                      child: _guardando
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: tema.colorScheme.onPrimary),
                            )
                          : const Text('Guardar cambios'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Etiquetado extends StatelessWidget {
  const _Etiquetado({required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(etiqueta, style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 6),
      child,
    ],
  );
}
