import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/app_theme.dart';
import '../../core/cerrar_sesion.dart';
import '../../core/colaborador.dart';
import '../../core/conexion.dart';
import '../../core/formato.dart';
import '../../core/notificaciones.dart';
import '../../core/permisos.dart';
import '../../core/sesion_actual.dart';

class ModuloMenu {
  const ModuloMenu({
    required this.titulo,
    required this.icono,
    required this.ruta,
    required this.modulo,
    required this.grupo,
  });

  final String titulo;
  final IconData icono;
  final String ruta;
  // HU-34: el menú muestra solo los módulos que el rol puede ver.
  final String modulo;
  // Sección del menú lateral en la que aparece (como en el diseño).
  final String grupo;
}

// HU-14: módulos del menú; HU-34: se filtran según los permisos del rol.
const modulosDisponibles = [
  ModuloMenu(titulo: 'Tablero', icono: Icons.space_dashboard_outlined, ruta: '/', modulo: Modulos.tablero, grupo: 'Principal'),
  ModuloMenu(titulo: 'Animales', icono: Icons.pets_outlined, ruta: '/ganado', modulo: Modulos.ganado, grupo: 'Principal'),
  ModuloMenu(titulo: 'Corrales', icono: Icons.fence, ruta: '/corrales', modulo: Modulos.corrales, grupo: 'Principal'),
  ModuloMenu(titulo: 'Sanidad', icono: Icons.vaccines_outlined, ruta: '/sanidad', modulo: Modulos.sanidad, grupo: 'Principal'),
  ModuloMenu(titulo: 'Socios', icono: Icons.handshake_outlined, ruta: '/socios', modulo: Modulos.colaboradores, grupo: 'Equipo'),
  ModuloMenu(titulo: 'Colaboradores', icono: Icons.group_outlined, ruta: '/colaboradores', modulo: Modulos.colaboradores, grupo: 'Equipo'),
  // HU-36.1: el asistente lo ven todos los roles (como el tablero).
  ModuloMenu(titulo: 'Asistente', icono: Icons.forum_outlined, ruta: '/asistente', modulo: Modulos.tablero, grupo: 'Herramientas'),
];

// Estructura común de las pantallas internas: menú lateral fijo en
// pantallas anchas (desplegable en celular) y barra superior.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.body, required this.seccionActiva});

  final Widget body;

  // Qué opción del menú se resalta como activa. Se pasa explícitamente
  // desde cada pantalla en vez de inferirse de la ruta de Navigator: las
  // pantallas como "Ficha" se abren sin nombre de ruta propio, así que
  // adivinar por ahí las confundía con el Tablero.
  final String seccionActiva;

  static const double _anchoMenuFijo = 1000;

  @override
  Widget build(BuildContext context) {
    final menuFijo = MediaQuery.sizeOf(context).width >= _anchoMenuFijo;
    final menu = _MenuLateral(seccionActiva: seccionActiva, enCajon: !menuFijo);

    return Scaffold(
      drawer: menuFijo ? null : Drawer(width: 260, child: menu),
      body: Row(
        children: [
          if (menuFijo) SizedBox(width: 240, child: menu),
          Expanded(
            child: Column(
              children: [
                _BarraSuperior(mostrarMenu: !menuFijo),
                Expanded(child: body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarraSuperior extends StatelessWidget {
  const _BarraSuperior({required this.mostrarMenu});

  final bool mostrarMenu;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final sesion = SesionActual.instancia;

    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: tema.colorScheme.surface,
        border: Border(bottom: BorderSide(color: tema.colorScheme.outlineVariant, width: 0.8)),
      ),
      child: Row(
        children: [
          if (mostrarMenu)
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Menú',
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          // Ocupa todo el ancho libre para que el perfil quede a la derecha;
          // adentro, el nombre se recorta si no entra junto al rol.
          Expanded(
            child: Row(
              children: [
                // HU-15: nombre del rancho actual.
                Flexible(
                  child: Text(
                    sesion.nombreRancho ?? 'GanaderíaPro',
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                // HU-32: el rol de quien inició sesión, para saber siempre con
                // qué cuenta se está trabajando.
                if (sesion.rol != null) ...[
                  const SizedBox(width: 10),
                  Flexible(child: EtiquetaRol(rol: sesion.rol!)),
                ],
              ],
            ),
          ),
          // HU-46: aparece solo cuando el servidor no responde.
          IndicadorConexion(estado: EstadoConexion.instancia),
          const SizedBox(width: 6),
          // HU-40: alertas sin leer.
          const CampanaNotificaciones(),
          const SizedBox(width: 6),
          // HU-52: menú de perfil con el usuario, el rancho y "Cerrar sesión".
          PopupMenuButton<String>(
            tooltip: 'Perfil',
            position: PopupMenuPosition.under,
            offset: const Offset(0, 8),
            onSelected: (opcion) {
              if (opcion == 'cerrar') cerrarSesion(context);
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sesion.nombreUsuario ?? '', style: tema.textTheme.titleSmall),
                    Text(
                      nombreDeRol(sesion.rol ?? ''),
                      style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.primary, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      sesion.nombreRancho ?? '',
                      style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'cerrar',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20, color: tema.colorScheme.error),
                    const SizedBox(width: 12),
                    Text('Cerrar sesión', style: TextStyle(color: tema.colorScheme.error)),
                  ],
                ),
              ),
            ],
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.rancho700,
              foregroundColor: Colors.white,
              child: Text(
                iniciales(sesion.nombreUsuario),
                style: tema.textTheme.labelMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Menú lateral verde rancho, agrupado en secciones como en el diseño.
class _MenuLateral extends StatelessWidget {
  const _MenuLateral({required this.seccionActiva, required this.enCajon});

  final String seccionActiva;
  final bool enCajon;

  void _ir(BuildContext context, String ruta) {
    if (enCajon) Navigator.of(context).pop();
    // Siempre navega, aunque ya "estemos ahí": desde una sub-pantalla
    // (Ficha, Editar) tocar "Animales" tiene que llevar al listado. Limpia
    // la pila para no dejar pantallas viejas acumuladas atrás.
    Navigator.of(context).pushNamedAndRemoveUntil(ruta, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final visibles = modulosDisponibles.where((m) => SesionActual.instancia.puedeVer(m.modulo)).toList();
    final grupos = <String>[];
    for (final m in visibles) {
      if (!grupos.contains(m.grupo)) grupos.add(m.grupo);
    }

    return Container(
      color: AppTheme.rancho800,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.rancho700.withValues(alpha: 0.5))),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.rancho600,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.grass, size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GanaderíaPro',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textos.titleSmall?.copyWith(
                            fontFamily: AppTheme.fuenteTitulos,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Gestión ganadera',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textos.bodySmall?.copyWith(color: AppTheme.rancho400),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                children: [
                  for (final grupo in grupos) ...[
                    _TituloGrupo(texto: grupo),
                    for (final modulo in visibles.where((m) => m.grupo == grupo))
                      _OpcionMenu(
                        modulo: modulo,
                        activa: seccionActiva == modulo.ruta,
                        onTap: () => _ir(context, modulo.ruta),
                      ),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: AppTheme.rancho700.withValues(alpha: 0.5))),
              ),
              child: TextButton.icon(
                onPressed: () => cerrarSesion(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.rancho300,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  textStyle: textos.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                ),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Cerrar sesión'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TituloGrupo extends StatelessWidget {
  const _TituloGrupo({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: Text(
        texto.toUpperCase(),
        style: AppTheme.mono.copyWith(fontSize: 11, color: AppTheme.rancho500, letterSpacing: 1.6),
      ),
    );
  }
}

class _OpcionMenu extends StatelessWidget {
  const _OpcionMenu({required this.modulo, required this.activa, required this.onTap});

  final ModuloMenu modulo;
  final bool activa;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = activa ? Colors.white : AppTheme.rancho300;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: activa ? AppTheme.rancho600 : Colors.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radio),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radio),
          hoverColor: AppTheme.rancho700.withValues(alpha: 0.5),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Icon(modulo.icono, size: 18, color: color),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    modulo.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// HU-52: cierra la sesión en el servidor (el token deja de servir) y vuelve
// al login sin dejar pantallas protegidas detrás del botón "Atrás".
Future<void> cerrarSesion(BuildContext context) async {
  final cajon = Scaffold.maybeOf(context);
  if (cajon?.isDrawerOpen ?? false) cajon!.closeDrawer();
  try {
    await ApiClient().cerrarSesion();
  } catch (_) {
    // Sin conexión: la sesión se cierra igual en este dispositivo.
  }
  irAlLoginSinSesion();
}

// Rol del usuario en la barra superior.
class EtiquetaRol extends StatelessWidget {
  const EtiquetaRol({super.key, required this.rol});

  final String rol;

  @override
  Widget build(BuildContext context) {
    final propietario = rol == 'Propietario';
    final fondo = propietario ? AppTheme.rancho50 : AppTheme.ambar50;
    final texto = propietario ? AppTheme.rancho600 : AppTheme.ambar700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(999)),
      child: Text(
        nombreDeRol(rol),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: texto, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// HU-46: aviso "Sin conexión" con la cantidad de registros que esperan
// sincronizarse. Desaparece solo cuando el servidor vuelve a responder.
class IndicadorConexion extends StatelessWidget {
  const IndicadorConexion({super.key, required this.estado});

  final EstadoConexion estado;

  static const _ambar = AppTheme.ambar700;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: estado,
      builder: (context, _) {
        // HU-47: con conexión, solo se ve mientras se envían los pendientes.
        final enviando = estado.enLinea && estado.sincronizando;
        if (estado.enLinea && !enviando) return const SizedBox.shrink();
        final n = estado.pendientes;
        final pendientes = n == 1 ? '1 pendiente' : '$n pendientes';
        final titulo = enviando ? 'Sincronizando' : 'Sin conexión';
        final color = enviando ? AppTheme.verdePrincipal : _ambar;
        final textos = Theme.of(context).textTheme;
        // En celular solo entra el ícono con la cantidad.
        final compacto = MediaQuery.sizeOf(context).width < 600;
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Tooltip(
            message: enviando
                ? 'Enviando al servidor lo registrado sin conexión ($pendientes).'
                : 'Sin conexión · $pendientes. Lo que registres se guarda en este dispositivo y se envía al volver la conexión.',
            child: Container(
              margin: const EdgeInsets.only(left: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: enviando ? AppTheme.rancho50 : AppTheme.ambar50,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: enviando ? AppTheme.rancho200 : AppTheme.ambar200),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(enviando ? Icons.cloud_sync_rounded : Icons.cloud_off_rounded, size: 16, color: color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        children: compacto
                            ? [TextSpan(text: '$n', style: const TextStyle(fontWeight: FontWeight.w700))]
                            : [
                                TextSpan(text: titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
                                TextSpan(text: ' · $pendientes'),
                              ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textos.labelMedium?.copyWith(
                        color: enviando ? AppTheme.rancho600 : AppTheme.ambar700,
                        fontFamily: AppTheme.fuenteMono,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// HU-40: campana con la cantidad de notificaciones sin leer. Se actualiza al
// abrir cada pantalla y cada minuto.
class CampanaNotificaciones extends StatefulWidget {
  const CampanaNotificaciones({super.key});

  static const intervalo = Duration(minutes: 1);

  @override
  State<CampanaNotificaciones> createState() => _CampanaNotificacionesState();
}

class _CampanaNotificacionesState extends State<CampanaNotificaciones> {
  final _api = ApiClient();
  Timer? _temporizador;

  @override
  void initState() {
    super.initState();
    _actualizar();
    _temporizador = Timer.periodic(CampanaNotificaciones.intervalo, (_) => _actualizar());
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  // Sin conexión o con error se conserva la última cantidad conocida.
  Future<void> _actualizar() async {
    try {
      final cantidad = await _api.contarNotificacionesNoLeidas();
      if (mounted) notificacionesNoLeidas.value = cantidad;
    } catch (_) {}
  }

  // HU-41: abre el centro de notificaciones (salvo que ya se esté ahí).
  void _abrir() {
    if (ModalRoute.of(context)?.settings.name == '/notificaciones') return;
    Navigator.of(context).pushNamed('/notificaciones');
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: notificacionesNoLeidas,
      builder: (context, cantidad, _) {
        final texto = cantidad > 99 ? '99+' : '$cantidad';
        return IconButton(
          tooltip: cantidad == 0 ? 'Notificaciones' : 'Notificaciones: $texto sin leer',
          onPressed: _abrir,
          icon: Badge(
            isLabelVisible: cantidad > 0,
            label: Text(texto),
            backgroundColor: tema.colorScheme.error,
            child: Icon(
              cantidad > 0 ? Icons.notifications_active_outlined : Icons.notifications_none_outlined,
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }
}
