import 'package:flutter/material.dart';

import '../../core/animal.dart';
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

Future<DatosParto?> pedirDatosParto(BuildContext context, {required Animal madre, required DateTime partoDesde}) =>
    showDialog<DatosParto>(
      context: context,
      builder: (_) => _PartoDialog(madre: madre, partoDesde: partoDesde),
    );

class _PartoDialog extends StatefulWidget {
  const _PartoDialog({required this.madre, required this.partoDesde});

  final Animal madre;
  final DateTime partoDesde;

  @override
  State<_PartoDialog> createState() => _PartoDialogState();
}

class _PartoDialogState extends State<_PartoDialog> {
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
    var valido = _fecha != null;
    setState(() {
      _errorFecha = _fecha == null ? 'Elegí la fecha' : null;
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
    Navigator.of(context).pop((fecha: _fecha!, crias: [for (final c in _crias) c.aDatos()]));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final madre = widget.madre;
    final ubicacion = madre.corral == null ? 'sin corral' : 'en el corral de la madre (${madre.corral})';

    return AlertDialog(
      title: const Text('Registrar parto'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Al registrar el parto, la preñez se cierra.', style: tema.textTheme.bodyMedium),
              const SizedBox(height: 16),
              Text('Fecha del parto', style: tema.textTheme.labelLarge),
              const SizedBox(height: 6),
              CampoFecha(
                valor: _fecha,
                titulo: 'Fecha del parto',
                primeraFecha: widget.partoDesde,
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
                'Se registra como animal nacido en el rancho: hijo de ${madre.arete}, raza ${madre.raza}, '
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
                    'Sin crías: solo se cierra la preñez (por ejemplo, si la cría nació muerta).',
                    style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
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
        FilledButton(onPressed: _aceptar, child: const Text('Registrar parto')),
      ],
    );
  }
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
