import 'package:flutter/material.dart';

import '../../core/animal.dart';
import '../../core/api_client.dart';
import '../../core/formato.dart';
import '../../core/pendientes.dart';
import '../../core/validaciones_animal.dart';
import '../../core/widgets/componentes.dart';

// Datos del parto: la fecha y las crías que nacieron. Cada cría se registra
// como animal nacido en el rancho, hijo de la madre (no se carga desde Animales).
typedef DatosParto = ({DateTime fecha, List<DatosCria> crias});

const maximoCriasPorParto = 3;

class _FilaCria {
  final clave = UniqueKey();
  final arete = TextEditingController();
  final peso = TextEditingController();
  final nombre = TextEditingController();
  String? sexo;
  Map<String, String> errores = {};

  DatosCria aDatos() => DatosCria(
    arete: normalizarIdentificacion(arete.text),
    sexo: sexo!,
    pesoNacimiento: leerPeso(peso.text),
    nombre: nombre.text.trim().isEmpty ? null : nombre.text.trim(),
  );

  void dispose() {
    for (final c in [arete, peso, nombre]) {
      c.dispose();
    }
  }
}

Future<DatosParto?> pedirDatosParto(BuildContext context, {required Animal madre, required DateTime partoDesde}) async {
  final r = await showDialog<_Resultado>(
    context: context,
    builder: (_) => _PartoDialog(madre: madre, partoDesde: partoDesde),
  );
  return r == null ? null : (fecha: r.fecha, crias: r.crias);
}

// Nacimiento registrado desde Animales: primero se elige la madre.
typedef DatosNacimiento = ({Animal madre, DateTime fecha, List<DatosCria> crias});

Future<DatosNacimiento?> pedirDatosNacimiento(BuildContext context) async {
  final r = await showDialog<_Resultado>(context: context, builder: (_) => const _PartoDialog());
  return r == null ? null : (madre: r.madre, fecha: r.fecha, crias: r.crias);
}

typedef _Resultado = ({Animal madre, DateTime fecha, List<DatosCria> crias});

class _PartoDialog extends StatefulWidget {
  const _PartoDialog({this.madre, this.partoDesde});

  // Con madre: «Registrar parto» desde su ficha. Sin madre: «Registrar nacimiento» desde Animales.
  final Animal? madre;
  final DateTime? partoDesde;

  @override
  State<_PartoDialog> createState() => _PartoDialogState();
}

class _PartoDialogState extends State<_PartoDialog> {
  final _api = ApiClient();
  bool get _esNacimiento => widget.madre == null;
  late Animal? _madre = widget.madre;
  String? _errorMadre;
  // Hembras activas para elegir la madre (solo en «Registrar nacimiento»).
  late final Future<List<Animal>>? _hembras = _esNacimiento ? _api.buscarAnimales(estado: 'Activo', sexo: 'Hembra') : null;
  // Si la madre elegida tiene una preñez abierta, el nacimiento la cierra.
  Future<bool>? _tienePrenez;
  DateTime? _fecha = fechaDeHoy();
  String? _errorFecha;
  // Lo habitual es una cría; se pueden quitar todas (nació muerta) o sumar mellizos.
  final _crias = <_FilaCria>[_FilaCria()];

  @override
  void dispose() {
    for (final c in _crias) {
      c.dispose();
    }
    super.dispose();
  }

  void _quitar(int i) => setState(() {
    final fila = _crias.removeAt(i);
    WidgetsBinding.instance.addPostFrameCallback((_) => fila.dispose());
  });

  bool _validar() {
    final aretes = <String, int>{};
    for (final c in _crias) {
      final a = normalizarIdentificacion(c.arete.text);
      if (a.isNotEmpty) aretes[a] = (aretes[a] ?? 0) + 1;
    }
    var valido = _fecha != null && _madre != null && (!_esNacimiento || _crias.isNotEmpty);
    setState(() {
      _errorFecha = _fecha == null ? 'Elegí la fecha' : null;
      _errorMadre = _madre == null ? 'Elegí la madre' : null;
      for (final c in _crias) {
        final arete = normalizarIdentificacion(c.arete.text);
        c.errores = {
          'arete': ?validarArete(c.arete.text),
          'sexo': ?validarSexo(c.sexo),
          'peso': ?validarPesoNacimiento(c.peso.text),
          'nombre': ?validarLargo(c.nombre.text, 100),
        };
        if (!c.errores.containsKey('arete') && (aretes[arete] ?? 0) > 1) c.errores['arete'] = 'Repetida';
        // RN-01: tampoco puede repetir uno que espera sincronizarse.
        if (!c.errores.containsKey('arete') && RegistrosPendientes.instancia.contieneArete(arete)) {
          c.errores['arete'] = 'Ya está pendiente de sincronizar';
        }
        if (c.errores.isNotEmpty) valido = false;
      }
    });
    return valido;
  }

  void _aceptar() {
    if (!_validar()) return;
    Navigator.of(context).pop((madre: _madre!, fecha: _fecha!, crias: [for (final c in _crias) c.aDatos()]));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final madre = _madre;
    final ubicacion = madre == null
        ? 'en el corral de la madre'
        : madre.corral == null
        ? 'sin corral'
        : 'en el corral de la madre (${madre.corral})';
    final titulo = _esNacimiento ? 'Registrar nacimiento' : 'Registrar parto';

    return AlertDialog(
      title: Text(titulo),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_esNacimiento) ...[
                Text(
                  'Terneros nacidos en el rancho. Para animales comprados o traídos de otro lugar, usá «Registrar ingreso».',
                  style: tema.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Text('Madre *', style: tema.textTheme.labelLarge),
                const SizedBox(height: 6),
                _selectorMadre(tema),
                const SizedBox(height: 16),
              ] else ...[
                Text('Al registrar el parto, la preñez se cierra.', style: tema.textTheme.bodyMedium),
                const SizedBox(height: 16),
              ],
              Text(_esNacimiento ? 'Fecha de nacimiento' : 'Fecha del parto', style: tema.textTheme.labelLarge),
              const SizedBox(height: 6),
              CampoFecha(
                valor: _fecha,
                titulo: _esNacimiento ? 'Fecha de nacimiento' : 'Fecha del parto',
                primeraFecha: widget.partoDesde ?? madre?.fechaNacimiento,
                errorText: _errorFecha,
                onChanged: (f) => setState(() {
                  _fecha = f;
                  _errorFecha = null;
                }),
              ),
              const SizedBox(height: 20),
              Text(_crias.length > 1 ? 'Crías' : 'Cría', style: tema.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                madre == null
                    ? 'Cada cría se registra como animal nacido en el rancho: hija de la madre elegida, de su misma raza y $ubicacion.'
                    : 'Se registra como animal nacido en el rancho: hijo de ${madre.arete}, raza ${madre.raza}, '
                          'nacido en la fecha del parto y $ubicacion.',
                style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _crias.length; i++)
                _CriaWidget(
                  key: ValueKey(_crias[i].clave),
                  numero: _crias.length > 1 ? i + 1 : null,
                  fila: _crias[i],
                  onCambio: () => setState(() {}),
                  onQuitar: () => _quitar(i),
                ),
              if (_crias.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _esNacimiento
                        ? 'Cargá al menos una cría.'
                        : 'Sin crías: solo se cierra la preñez (por ejemplo, si la cría nació muerta).',
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: _esNacimiento ? tema.colorScheme.error : tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              if (_crias.length < maximoCriasPorParto)
                TextButton.icon(
                  onPressed: () => setState(() => _crias.add(_FilaCria())),
                  icon: const Icon(Icons.add),
                  label: Text(_crias.isEmpty ? 'Agregar cría' : 'Agregar otra cría (mellizos)'),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(onPressed: _aceptar, child: Text(titulo)),
      ],
    );
  }

  Widget _selectorMadre(ThemeData tema) => FutureBuilder<List<Animal>>(
    future: _hembras,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) return const LinearProgressIndicator();
      if (snapshot.hasError) {
        return Text('No se pudieron cargar las hembras.', style: TextStyle(color: tema.colorScheme.error));
      }
      final hembras = snapshot.data!;
      if (hembras.isEmpty) return const Text('No hay hembras activas registradas.');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _madre?.id,
            isExpanded: true,
            hint: const Text('Elegir la madre'),
            decoration: InputDecoration(errorText: _errorMadre),
            items: [
              for (final h in hembras)
                DropdownMenuItem(
                  value: h.id,
                  child: Text(
                    [h.arete, ?h.nombre, h.raza, ?h.corral].join(' · '),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) => setState(() {
              _madre = hembras.firstWhere((h) => h.id == id);
              _errorMadre = null;
              _tienePrenez = _api.listarPreneces(_madre!.id).then((l) => l.any((p) => p.abierta));
            }),
          ),
          if (_tienePrenez != null)
            FutureBuilder<bool>(
              future: _tienePrenez,
              builder: (context, s) => s.data == true
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Tiene una preñez abierta: el nacimiento se registra como su parto y la cierra.',
                        style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.primary),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          if (_madre?.fechaNacimiento case final n?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Madre nacida el ${formatearFecha(n)}.',
                style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant),
              ),
            ),
        ],
      );
    },
  );
}

class _CriaWidget extends StatelessWidget {
  const _CriaWidget({super.key, required this.numero, required this.fila, required this.onCambio, required this.onQuitar});

  final int? numero;
  final _FilaCria fila;
  final VoidCallback onCambio;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 14),
      decoration: BoxDecoration(
        color: tema.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tema.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(numero == null ? 'Datos de la cría' : 'Cría $numero', style: tema.textTheme.labelLarge)),
              IconButton(tooltip: 'Quitar cría', onPressed: onQuitar, icon: const Icon(Icons.close, size: 18)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: fila.arete,
                        inputFormatters: formatoIdentificacion,
                        onChanged: (_) => onCambio(),
                        decoration: InputDecoration(
                          labelText: 'Identificación *',
                          hintText: 'Ej. AR-009',
                          errorText: fila.errores['arete'],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 150,
                      child: TextField(
                        controller: fila.peso,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => onCambio(),
                        decoration: InputDecoration(
                          labelText: 'Peso al nacer (kg)',
                          errorText: fila.errores['peso'],
                          errorMaxLines: 3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Sexo *', style: tema.textTheme.labelMedium),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  emptySelectionAllowed: true,
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'Hembra', label: Text('Hembra')),
                    ButtonSegment(value: 'Macho', label: Text('Macho')),
                  ],
                  selected: {?fila.sexo},
                  onSelectionChanged: (s) {
                    fila.sexo = s.firstOrNull;
                    fila.errores.remove('sexo');
                    onCambio();
                  },
                ),
                if (fila.errores['sexo'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      fila.errores['sexo']!,
                      style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: fila.nombre,
                  onChanged: (_) => onCambio(),
                  decoration: InputDecoration(labelText: 'Nombre (opcional)', errorText: fila.errores['nombre']),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
