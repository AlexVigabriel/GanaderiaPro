import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'animal.dart';
import 'cerrar_sesion.dart';
import 'colaborador.dart';
import 'conexion.dart';
import 'corral.dart';
import 'asistente.dart';
import 'historial.dart';
import 'notificaciones.dart';
import 'pendientes.dart';
import 'plan.dart';
import 'reproduccion.dart';
import 'sanidad.dart';
import 'sesion_actual.dart';
import 'tablero.dart';

class ApiException implements Exception {
  ApiException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

class ApiClient {
  ApiClient({this.baseUrl = urlServidor});

  final String baseUrl;
  final _http = ClienteConSesion();

  Map<String, String> get _headersAutenticados {
    final token = SesionActual.instancia.token;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // HU-52: invalida el token en el servidor. Si falla la red, la sesión se
  // cierra igual en la app.
  Future<void> cerrarSesion() async {
    await _http
        .post(Uri.parse('$baseUrl/api/auth/cerrar-sesion'), headers: _headersAutenticados)
        .timeout(const Duration(seconds: 5));
  }

  Future<void> registrarCuenta({
    required String nombre,
    required String email,
    required String contrasena,
    required String confirmarContrasena,
    required String nombreRancho,
    required String plan,
  }) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/auth/registrar'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nombre': nombre,
        'email': email,
        'contrasena': contrasena,
        'confirmarContrasena': confirmarContrasena,
        'nombreRancho': nombreRancho,
        'plan': plan,
      }),
    );

    if (response.statusCode != 201) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo crear la cuenta.');
    }
  }

  Future<void> iniciarSesion({required String email, required String contrasena}) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/auth/iniciar-sesion'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'contrasena': contrasena}),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo iniciar sesión.');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    SesionActual.instancia.guardar(
      token: data['token'] as String,
      nombreRancho: data['nombreRancho'] as String,
      nombreUsuario: data['nombreUsuario'] as String,
      rol: data['rol'] as String? ?? 'Propietario',
      permisos: (data['permisos'] as Map<String, dynamic>?)?.map((modulo, nivel) => MapEntry(modulo, nivel as String)),
    );
    // HU-45.1: los pendientes que este dispositivo guardó para el rancho.
    await RegistrosPendientes.instancia.cargar();
  }

  // HU-66: carga múltiple. Las filas rechazadas vuelven con su número
  // (empezando en 1, en el mismo orden en que se enviaron) y el motivo.
  // HU-47: [idsCliente] (uno por fila) evita duplicar si se reintenta.
  Future<ResultadoCarga> registrarLote(List<DatosAnimal> filas, {List<String>? idsCliente}) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/lote'),
      headers: _headersAutenticados,
      body: jsonEncode([
        for (var i = 0; i < filas.length; i++) {...filas[i].toJson(), 'idCliente': ?idsCliente?[i]},
      ]),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron registrar los animales.');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return ResultadoCarga(
      registrados: (data['registrados'] as List<dynamic>).length,
      rechazados: (data['rechazados'] as List<dynamic>)
          .map((r) => r as Map<String, dynamic>)
          .map((r) => FilaRechazada(fila: r['fila'] as int, motivo: r['motivo'] as String))
          .toList(),
    );
  }

  Future<ResumenAnimales> obtenerResumen() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/animales/resumen'), headers: _headersAutenticados);

    if (response.statusCode == 200) {
      return ResumenAnimales.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }

    throw ApiException('No se pudo cargar el resumen de animales.');
  }

  Future<Animal> obtenerAnimal(String id) async {
    final response = await _http.get(Uri.parse('$baseUrl/api/animales/$id'), headers: _headersAutenticados);

    if (response.statusCode == 200) {
      return Animal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }

    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo cargar el animal.');
  }

  Future<Animal> editarAnimal(String id, DatosAnimal datos) async {
    final response = await _http.put(
      Uri.parse('$baseUrl/api/animales/$id'),
      headers: _headersAutenticados,
      body: jsonEncode(datos.toJson()),
    );

    if (response.statusCode == 200) {
      return Animal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }

    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo editar el animal.');
  }

  // HU-54: baja desde la calavera (solo animales activos).
  Future<Animal> registrarBaja(String id, DatosEstado datos) =>
      _enviarEstado(_http.post, '$baseUrl/api/animales/$id/baja', datos);

  // HU-54: cambio de estado desde Editar (incluye volver a Activo).
  Future<Animal> cambiarEstado(String id, DatosEstado datos) =>
      _enviarEstado(_http.put, '$baseUrl/api/animales/$id/estado', datos);

  Future<Animal> _enviarEstado(
    Future<http.Response> Function(Uri url, {Map<String, String>? headers, Object? body, Encoding? encoding}) metodo,
    String url,
    DatosEstado datos,
  ) async {
    final response = await metodo(Uri.parse(url), headers: _headersAutenticados, body: jsonEncode(datos.toJson()));

    if (response.statusCode == 200) {
      return Animal.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }

    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo cambiar el estado del animal.');
  }

  // HU-55: historial de pesajes, del más reciente al más antiguo.
  Future<List<Pesaje>> listarPesajes(String animalId) async {
    final response = await _http.get(Uri.parse('$baseUrl/api/animales/$animalId/pesajes'), headers: _headersAutenticados);

    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Pesaje.fromJson(json as Map<String, dynamic>))
          .toList();
    }

    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo cargar el historial de pesajes.');
  }

  Future<void> registrarPesaje(String animalId, {required double peso, required DateTime fecha, String? observacion}) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/$animalId/pesajes'),
      headers: _headersAutenticados,
      body: jsonEncode({'peso': peso, 'fecha': DatosAnimal.fechaIso(fecha), 'observacion': observacion}),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo registrar el pesaje.');
    }
  }

  Future<void> editarPesaje(
    String animalId,
    String pesajeId, {
    required double peso,
    required DateTime fecha,
    String? observacion,
  }) async {
    final response = await _http.put(
      Uri.parse('$baseUrl/api/animales/$animalId/pesajes/$pesajeId'),
      headers: _headersAutenticados,
      body: jsonEncode({'peso': peso, 'fecha': DatosAnimal.fechaIso(fecha), 'observacion': observacion}),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo editar el pesaje.');
    }
  }

  // HU-40: cantidad de notificaciones sin leer del usuario. El servidor
  // aprovecha el pedido para revisar si hay alertas nuevas.
  Future<int> contarNotificacionesNoLeidas() async {
    final response = await _http.get(
      Uri.parse('$baseUrl/api/notificaciones/no-leidas/cantidad'),
      headers: _headersAutenticados,
    );

    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as Map<String, dynamic>)['cantidad'] as int;
    }

    throw ApiException('No se pudieron consultar las notificaciones.');
  }

  // HU-41: notificaciones del usuario, de la más reciente a la más antigua.
  Future<List<Notificacion>> listarNotificaciones() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/notificaciones'), headers: _headersAutenticados);

    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Notificacion.fromJson(json as Map<String, dynamic>))
          .toList();
    }

    throw ApiException('No se pudieron cargar las notificaciones.');
  }

  Future<void> marcarNotificacionLeida(String id) async {
    final response = await _http.post(Uri.parse('$baseUrl/api/notificaciones/$id/leida'), headers: _headersAutenticados);

    if (response.statusCode != 204) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo marcar la notificación.');
    }
  }

  Future<void> marcarTodasLeidas() async {
    final response = await _http.post(Uri.parse('$baseUrl/api/notificaciones/leidas'), headers: _headersAutenticados);

    if (response.statusCode != 204) {
      throw ApiException('No se pudieron marcar las notificaciones.');
    }
  }

  // HU-56: preñeces de una hembra, de la más reciente a la más antigua.
  Future<List<Prenez>> listarPreneces(String animalId) async {
    final response = await _http.get(Uri.parse('$baseUrl/api/animales/$animalId/preneces'), headers: _headersAutenticados);

    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Prenez.fromJson(json as Map<String, dynamic>))
          .toList();
    }

    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo cargar la reproducción.');
  }

  Future<void> registrarServicio(String animalId, {required DateTime fecha, String? observacion}) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/$animalId/preneces'),
      headers: _headersAutenticados,
      body: jsonEncode({'fechaServicio': DatosAnimal.fechaIso(fecha), 'observacion': observacion}),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo registrar el servicio.');
    }
  }

  // El parto puede traer crías: el servidor las registra como animales nacidos
  // en el rancho. Devuelve las identificaciones creadas y un aviso, si lo hay.
  Future<ResultadoParto> registrarParto(
    String animalId,
    String prenezId, {
    required DateTime fecha,
    List<DatosCria> crias = const [],
  }) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/$animalId/preneces/$prenezId/parto'),
      headers: _headersAutenticados,
      body: jsonEncode({
        'fechaParto': DatosAnimal.fechaIso(fecha),
        'crias': [for (final c in crias) c.toJson()],
      }),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo registrar el parto.');
    }

    final cuerpo = jsonDecode(response.body);
    final datos = cuerpo is Map<String, dynamic> ? cuerpo : const <String, dynamic>{};
    final creadas = datos['crias'] is List ? datos['crias'] as List<dynamic> : const [];
    return ResultadoParto(
      aretes: [for (final c in creadas) (c as Map<String, dynamic>)['arete'] as String],
      aviso: datos['aviso'] as String?,
    );
  }

  // Nacimiento registrado desde Animales: crías hijas de la madre elegida. Si la
  // madre tenía una preñez abierta, el servidor lo registra como su parto.
  Future<ResultadoParto> registrarNacimiento(String madreId, {required DateTime fecha, required List<DatosCria> crias}) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/$madreId/nacimientos'),
      headers: _headersAutenticados,
      body: jsonEncode({
        'fechaNacimiento': DatosAnimal.fechaIso(fecha),
        'crias': [for (final c in crias) c.toJson()],
      }),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo registrar el nacimiento.');
    }

    final datos = jsonDecode(response.body) as Map<String, dynamic>;
    return ResultadoParto(
      aretes: [for (final c in datos['crias'] as List<dynamic>) (c as Map<String, dynamic>)['arete'] as String],
      aviso: datos['aviso'] as String?,
      cerroPrenez: datos['cerroPrenez'] as bool? ?? false,
    );
  }

  // Crías nacidas en el rancho de una madre.
  Future<List<Animal>> listarCrias(String madreId) async {
    final response = await _http.get(Uri.parse('$baseUrl/api/animales/$madreId/crias'), headers: _headersAutenticados);

    if (response.statusCode == 200) {
      return [for (final a in jsonDecode(response.body) as List<dynamic>) Animal.fromJson(a as Map<String, dynamic>)];
    }

    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar las crías.');
  }

  // RC-10: resultado «Confirmada» o «Vacia».
  Future<void> registrarDiagnosticoPrenez(
    String animalId,
    String prenezId, {
    required DateTime fecha,
    required String resultado,
  }) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/$animalId/preneces/$prenezId/diagnostico'),
      headers: _headersAutenticados,
      body: jsonEncode({'fecha': DatosAnimal.fechaIso(fecha), 'resultado': resultado}),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo registrar el diagnóstico.');
    }
  }

  Future<void> registrarAborto(String animalId, String prenezId, {required DateTime fecha}) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/$animalId/preneces/$prenezId/aborto'),
      headers: _headersAutenticados,
      body: jsonEncode({'fecha': DatosAnimal.fechaIso(fecha)}),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo registrar el aborto.');
    }
  }

  Future<void> eliminarPesaje(String animalId, String pesajeId) async {
    final response = await _http.delete(
      Uri.parse('$baseUrl/api/animales/$animalId/pesajes/$pesajeId'),
      headers: _headersAutenticados,
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo eliminar el pesaje.');
    }
  }

  // ---- HU-43 y HU-44: Excel de ganado
  Future<Uint8List> descargarPlantillaExcel() => _descargar(Uri.parse('$baseUrl/api/animales/excel/plantilla'));

  // Con los mismos filtros que el listado.
  Future<Uint8List> exportarGanadoExcel({String? busqueda, String? estado, String? sexo, String? raza, String? categoria}) {
    final query = <String, String>{
      if (busqueda != null && busqueda.isNotEmpty) 'busqueda': busqueda,
      'estado': ?estado,
      'sexo': ?sexo,
      if (raza != null && raza.isNotEmpty) 'raza': raza,
      'categoria': ?categoria,
    };
    return _descargar(Uri.parse('$baseUrl/api/animales/excel/exportar').replace(queryParameters: query.isEmpty ? null : query));
  }

  Future<Uint8List> _descargar(Uri url) async {
    final response = await _http.get(url, headers: _headersAutenticados);
    if (response.statusCode == 200) return response.bodyBytes;
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo descargar el archivo.');
  }

  Future<ResultadoImportacion> importarGanadoExcel(List<int> bytes, String nombreArchivo) async {
    final pedido = http.MultipartRequest('POST', Uri.parse('$baseUrl/api/animales/excel/importar'));
    final token = SesionActual.instancia.token;
    if (token != null) pedido.headers['Authorization'] = 'Bearer $token';
    pedido.files.add(http.MultipartFile.fromBytes('archivo', bytes, filename: nombreArchivo));
    final response = await http.Response.fromStream(await _http.send(pedido));
    if (response.statusCode == 200) {
      return ResultadoImportacion.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo importar el archivo.');
  }

  // ---- HU-36.1 y HU-38: asistente de consultas
  Future<RespuestaAsistente> consultarAsistente(String pregunta) async {
    final url = Uri.parse('$baseUrl/api/asistente').replace(queryParameters: {'pregunta': pregunta});
    final response = await _http.get(url, headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return RespuestaAsistente.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'El asistente no pudo responder.');
  }

  Future<List<String>> listarEjemplosAsistente() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/asistente/ejemplos'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>).cast<String>();
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar los ejemplos.');
  }

  // ---- HU-22: historial del animal
  Future<List<EventoHistorial>> listarHistorial(String animalId) async {
    final response = await _http.get(Uri.parse('$baseUrl/api/animales/$animalId/historial'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => EventoHistorial.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo cargar el historial.');
  }

  // ---- HU-12: indicadores del tablero
  Future<ResumenTablero> obtenerResumenTablero() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/tablero/resumen'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return ResumenTablero.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar los indicadores.');
  }

  // Hembras con parto probable en los próximos días (tablero del veterinario).
  Future<List<ProximaAParir>> listarProximasAParir({int dias = 30}) async {
    final response = await _http.get(
      Uri.parse('$baseUrl/api/tablero/proximas-a-parir?dias=$dias'),
      headers: _headersAutenticados,
    );
    if (response.statusCode == 200) {
      return [
        for (final p in jsonDecode(response.body) as List<dynamic>) ProximaAParir.fromJson(p as Map<String, dynamic>),
      ];
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar los partos próximos.');
  }

  // ---- HU-58: uso del plan (solo el propietario)
  Future<UsoPlan> obtenerUsoPlan() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/plan/uso'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return UsoPlan.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo cargar el uso del plan.');
  }

  // ---- HU-32: Colaboradores e invitaciones
  Future<List<Colaborador>> listarColaboradores() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/colaboradores'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Colaborador.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar los colaboradores.');
  }

  Future<InvitacionCreada> invitarColaborador({required String nombre, required String email, required String rol}) =>
      _enviarInvitacion(
        _http.post(
          Uri.parse('$baseUrl/api/colaboradores'),
          headers: _headersAutenticados,
          body: jsonEncode({'nombre': nombre, 'email': email, 'rol': rol}),
        ),
      );

  Future<InvitacionCreada> regenerarInvitacion(String colaboradorId) => _enviarInvitacion(
    _http.post(Uri.parse('$baseUrl/api/colaboradores/$colaboradorId/invitacion'), headers: _headersAutenticados),
  );

  Future<InvitacionCreada> _enviarInvitacion(Future<http.Response> pedido) async {
    final response = await pedido;
    if (response.statusCode == 200) {
      return InvitacionCreada.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo generar la invitación.');
  }

  // ---- HU-29 y HU-30: Socios (mismo formato que los colaboradores)
  Future<List<Colaborador>> listarSocios() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/socios'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Colaborador.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar los socios.');
  }

  Future<InvitacionCreada> invitarSocio({required String nombre, required String email}) => _enviarInvitacion(
    _http.post(
      Uri.parse('$baseUrl/api/socios'),
      headers: _headersAutenticados,
      body: jsonEncode({'nombre': nombre, 'email': email}),
    ),
  );

  Future<InvitacionCreada> regenerarInvitacionSocio(String socioId) => _enviarInvitacion(
    _http.post(Uri.parse('$baseUrl/api/socios/$socioId/invitacion'), headers: _headersAutenticados),
  );

  Future<void> cambiarRolColaborador(String colaboradorId, String rol) => _enviarColaborador(
    _http.put(
      Uri.parse('$baseUrl/api/colaboradores/$colaboradorId/rol'),
      headers: _headersAutenticados,
      body: jsonEncode({'rol': rol}),
    ),
  );

  Future<void> cambiarEstadoColaborador(String colaboradorId, {required bool activo}) => _enviarColaborador(
    _http.post(
      Uri.parse('$baseUrl/api/colaboradores/$colaboradorId/${activo ? 'activar' : 'desactivar'}'),
      headers: _headersAutenticados,
    ),
  );

  Future<void> _enviarColaborador(Future<http.Response> pedido) async {
    final response = await pedido;
    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo actualizar el colaborador.');
    }
  }

  // Público: el colaborador todavía no tiene sesión.
  Future<DatosInvitacion> obtenerInvitacion(String codigo) async {
    final response = await _http.get(Uri.parse('$baseUrl/api/invitaciones/${Uri.encodeComponent(codigo)}'));
    if (response.statusCode == 200) {
      return DatosInvitacion.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'El enlace no es válido.');
  }

  Future<void> aceptarInvitacion(String codigo, {required String contrasena, required String confirmar}) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/invitaciones/${Uri.encodeComponent(codigo)}/aceptar'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'contrasena': contrasena, 'confirmarContrasena': confirmar}),
    );
    if (response.statusCode != 204) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo aceptar la invitación.');
    }
  }

  // ---- HU-23 / HU-24: Corrales
  Future<List<Corral>> listarCorrales({bool incluirInactivos = false}) async {
    final uri = Uri.parse('$baseUrl/api/corrales').replace(
      queryParameters: incluirInactivos ? {'incluirInactivos': 'true'} : null,
    );
    final response = await _http.get(uri, headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Corral.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    throw ApiException('No se pudieron cargar los corrales.');
  }

  Future<Corral> crearCorral({required String nombre, required int capacidad, List<String> animalIds = const []}) =>
      _enviarCorral(
        _http.post(
          Uri.parse('$baseUrl/api/corrales'),
          headers: _headersAutenticados,
          body: jsonEncode({'nombre': nombre, 'capacidad': capacidad, 'animalIds': animalIds}),
        ),
        'No se pudo crear el corral.',
      );

  Future<Corral> editarCorral(String id, {required String nombre, required int capacidad}) => _enviarCorral(
    _http.put(
      Uri.parse('$baseUrl/api/corrales/$id'),
      headers: _headersAutenticados,
      body: jsonEncode({'nombre': nombre, 'capacidad': capacidad}),
    ),
    'No se pudo editar el corral.',
  );

  Future<Corral> cambiarEstadoCorral(String id, {required bool activo}) => _enviarCorral(
    _http.post(
      Uri.parse('$baseUrl/api/corrales/$id/${activo ? 'activar' : 'desactivar'}'),
      headers: _headersAutenticados,
    ),
    'No se pudo cambiar el estado del corral.',
  );

  // Cambia el corral del animal; null lo deja sin corral.
  Future<void> asignarCorral(String animalId, String? corralId) async {
    final response = await _http.put(
      Uri.parse('$baseUrl/api/animales/$animalId/corral'),
      headers: _headersAutenticados,
      body: jsonEncode({'corralId': corralId}),
    );
    if (response.statusCode != 204) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo cambiar el corral.');
    }
  }

  Future<Corral> _enviarCorral(Future<http.Response> pedido, String mensajeError) async {
    final response = await pedido;
    if (response.statusCode == 200) {
      return Corral.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException(_extraerMensajeError(response.body) ?? mensajeError);
  }

  // ---- HU-26: Sanidad
  Future<List<Vacuna>> listarVacunas() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/vacunas'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Vacuna.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    throw ApiException('No se pudo cargar la lista de vacunas.');
  }

  // HU-57: tratamientos de un animal, del más reciente al más antiguo.
  Future<List<Tratamiento>> listarTratamientos(String animalId) async {
    final response = await _http.get(Uri.parse('$baseUrl/api/animales/$animalId/tratamientos'), headers: _headersAutenticados);

    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Tratamiento.fromJson(json as Map<String, dynamic>))
          .toList();
    }

    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar los tratamientos.');
  }

  // RC-09: tratamientos de todo el rancho, en curso o terminados.
  Future<List<Tratamiento>> listarTratamientosDelRancho({required bool terminados}) async {
    final response = await _http.get(
      Uri.parse('$baseUrl/api/tratamientos?terminados=$terminados'),
      headers: _headersAutenticados,
    );

    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Tratamiento.fromJson(json as Map<String, dynamic>))
          .toList();
    }

    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar los tratamientos.');
  }

  // RC-09: devuelve el tratamiento actualizado.
  Future<Tratamiento> registrarSeguimiento(
    Tratamiento t, {
    required DateTime fecha,
    required String evolucion,
    String? nota,
  }) => _accionTratamiento(
    t,
    'seguimientos',
    {'fecha': DatosAnimal.fechaIso(fecha), 'evolucion': evolucion, 'nota': nota},
    'No se pudo registrar el seguimiento.',
  );

  Future<Tratamiento> finalizarTratamiento(Tratamiento t, {required DateTime fecha, required String resultado}) =>
      _accionTratamiento(
        t,
        'finalizar',
        {'fecha': DatosAnimal.fechaIso(fecha), 'resultado': resultado},
        'No se pudo finalizar el tratamiento.',
      );

  Future<Tratamiento> _accionTratamiento(Tratamiento t, String accion, Map<String, dynamic> cuerpo, String error) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/${t.animalId}/tratamientos/${t.id}/$accion'),
      headers: _headersAutenticados,
      body: jsonEncode(cuerpo),
    );

    if (response.statusCode == 200) {
      return Tratamiento.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }

    throw ApiException(_extraerMensajeError(response.body) ?? error);
  }

  Future<void> registrarTratamiento(String animalId, DatosTratamiento datos) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/animales/$animalId/tratamientos'),
      headers: _headersAutenticados,
      body: jsonEncode({
        'diagnostico': datos.diagnostico,
        'medicamento': datos.medicamento,
        'dosis': datos.dosis,
        'fechaInicio': DatosAnimal.fechaIso(datos.fechaInicio),
        'duracionDias': datos.duracionDias,
        'observacion': datos.observacion,
      }),
    );

    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo registrar el tratamiento.');
    }
  }

  Future<List<Vacunacion>> listarVacunaciones({String? animalId}) async {
    final ruta = animalId == null ? '$baseUrl/api/vacunaciones' : '$baseUrl/api/animales/$animalId/vacunaciones';
    final response = await _http.get(Uri.parse(ruta), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Vacunacion.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudieron cargar las vacunaciones.');
  }

  // HU-27
  Future<ResumenSanidad> obtenerResumenSanidad() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/sanidad/resumen'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return ResumenSanidad.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException('No se pudieron cargar los indicadores de sanidad.');
  }

  Future<List<Pendiente>> listarPendientes() async {
    final response = await _http.get(Uri.parse('$baseUrl/api/vacunaciones/pendientes'), headers: _headersAutenticados);
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as List<dynamic>)
          .map((json) => Pendiente.fromJson(json as Map<String, dynamic>))
          .toList();
    }
    throw ApiException('No se pudieron cargar las vacunaciones pendientes.');
  }

  Future<VerificacionVacunacion> verificarVacunacion(List<String> animalIds, DatosVacunacion datos) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/vacunaciones/verificar'),
      headers: _headersAutenticados,
      body: jsonEncode({'animalIds': animalIds, ...datos.toJson()}),
    );
    if (response.statusCode == 200) {
      return VerificacionVacunacion.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo revisar la vacunación.');
  }

  // Una misma aplicación para uno o varios animales. [confirmado]: el usuario
  // ya vio los avisos de vacunas programadas o recientes.
  Future<int> registrarVacunacion(List<String> animalIds, DatosVacunacion datos, {bool confirmado = false}) async {
    final response = await _http.post(
      Uri.parse('$baseUrl/api/vacunaciones'),
      headers: _headersAutenticados,
      body: jsonEncode({'animalIds': animalIds, ...datos.toJson(), 'confirmado': confirmado}),
    );
    if (response.statusCode == 200) return (jsonDecode(response.body) as List<dynamic>).length;
    throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo registrar la vacunación.');
  }

  Future<void> editarVacunacion(String id, DatosVacunacion datos) async {
    final response = await _http.put(
      Uri.parse('$baseUrl/api/vacunaciones/$id'),
      headers: _headersAutenticados,
      body: jsonEncode(datos.toJson()),
    );
    if (response.statusCode != 200) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo editar la vacunación.');
    }
  }

  Future<void> eliminarVacunacion(String id) async {
    final response = await _http.delete(Uri.parse('$baseUrl/api/vacunaciones/$id'), headers: _headersAutenticados);
    if (response.statusCode != 204) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo eliminar la vacunación.');
    }
  }

  Future<void> eliminarAnimal(String id) async {
    final response = await _http.delete(Uri.parse('$baseUrl/api/animales/$id'), headers: _headersAutenticados);

    if (response.statusCode != 204) {
      throw ApiException(_extraerMensajeError(response.body) ?? 'No se pudo eliminar el animal.');
    }
  }

  Future<List<Animal>> buscarAnimales({
    String? busqueda,
    String? estado,
    String? sexo,
    String? raza,
    String? categoria,
  }) async {
    final query = <String, String>{};
    if (busqueda != null && busqueda.isNotEmpty) query['busqueda'] = busqueda;
    if (estado != null) query['estado'] = estado;
    if (sexo != null) query['sexo'] = sexo;
    if (raza != null && raza.isNotEmpty) query['raza'] = raza;
    if (categoria != null) query['categoria'] = categoria;

    final uri = Uri.parse(
      '$baseUrl/api/animales',
    ).replace(queryParameters: query.isEmpty ? null : query);

    final response = await _http.get(uri, headers: _headersAutenticados);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((json) => Animal.fromJson(json as Map<String, dynamic>))
          .toList();
    }

    throw ApiException('No se pudo cargar el listado de animales.');
  }

  String? _extraerMensajeError(String body) {
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      return data['mensaje'] as String?;
    } catch (_) {
      return null;
    }
  }
}

// Resultado de registrar un parto: identificaciones de las crías creadas y,
// si hizo falta, un aviso (por ejemplo, que el corral de la madre estaba lleno).
class ResultadoParto {
  const ResultadoParto({this.aretes = const [], this.aviso, this.cerroPrenez = false});

  final List<String> aretes;
  final String? aviso;
  // Solo en nacimientos: si la madre tenía una preñez abierta y quedó cerrada.
  final bool cerroPrenez;
}
