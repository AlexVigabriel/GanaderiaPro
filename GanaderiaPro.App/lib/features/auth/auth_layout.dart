import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

enum SeccionAuth { iniciarSesion, crearCuenta }

// Pantallas de acceso (login, registro e invitación), como en el diseño:
// en pantallas anchas, panel verde rancho con la marca a la izquierda y el
// formulario sobre fondo crema a la derecha; en celular, solo el formulario.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    this.seccion,
    required this.subtitulo,
    required this.formulario,
  });

  // null: sin las pestañas Iniciar sesión / Crear cuenta (por ejemplo, al
  // aceptar una invitación).
  final SeccionAuth? seccion;
  final String subtitulo;
  final Widget formulario;

  static const double _anchoFormulario = 400;
  static const double _anchoConPanel = 960;
  // Celulares: selector sin íconos para que entre en un renglón.
  static const double _anchoCompacto = 420;

  void _cambiarSeccion(BuildContext context, SeccionAuth nueva) {
    if (nueva == seccion) return;
    // Reemplaza en vez de apilar: ir y volver entre las dos pestañas no
    // debe dejar pantallas acumuladas detrás.
    Navigator.of(
      context,
    ).pushReplacementNamed(nueva == SeccionAuth.iniciarSesion ? '/login' : '/registro');
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final conPanel = ancho >= _anchoConPanel;

    final columnaFormulario = SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _anchoFormulario),
            child: _formulario(context, compacto: ancho < _anchoCompacto, conLogo: !conPanel),
          ),
        ),
      ),
    );

    return Theme(
      data: AppTheme.claro,
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: AppTheme.tierra50,
          body: conPanel
              ? Row(
                  children: [
                    const Expanded(child: _PanelMarca()),
                    Expanded(child: columnaFormulario),
                  ],
                )
              : columnaFormulario,
        ),
      ),
    );
  }

  Widget _formulario(BuildContext context, {required bool compacto, required bool conLogo}) {
    final tema = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (conLogo) ...[
          const _Logotipo(),
          const SizedBox(height: 28),
        ],
        if (seccion != null) ...[
          SegmentedButton<SeccionAuth>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: SeccionAuth.iniciarSesion,
                label: const Text('Iniciar sesión'),
                icon: compacto ? null : const Icon(Icons.login, size: 18),
              ),
              ButtonSegment(
                value: SeccionAuth.crearCuenta,
                label: const Text('Crear cuenta'),
                icon: compacto ? null : const Icon(Icons.person_add_alt, size: 18),
              ),
            ],
            selected: {seccion!},
            onSelectionChanged: (seleccion) => _cambiarSeccion(context, seleccion.first),
          ),
          const SizedBox(height: 28),
        ],
        Text(subtitulo, style: tema.textTheme.headlineSmall?.copyWith(fontSize: 24)),
        const SizedBox(height: 20),
        formulario,
      ],
    );
  }
}

// Etiqueta arriba del campo, en vez de flotando adentro.
class CampoConEtiqueta extends StatelessWidget {
  const CampoConEtiqueta({super.key, required this.etiqueta, required this.child});

  final String etiqueta;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            etiqueta,
            style: tema.textTheme.labelMedium?.copyWith(color: AppTheme.tierra700),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

// Campo de contraseña con el botón del ojo para mostrarla u ocultarla.
// Empieza oculta.
class CampoContrasena extends StatefulWidget {
  const CampoContrasena({
    super.key,
    required this.controller,
    required this.hintText,
    this.helperText,
    this.validator,
  });

  final TextEditingController controller;
  final String hintText;
  final String? helperText;
  final FormFieldValidator<String>? validator;

  @override
  State<CampoContrasena> createState() => _CampoContrasenaState();
}

class _CampoContrasenaState extends State<CampoContrasena> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: !_visible,
      validator: widget.validator,
      decoration: InputDecoration(
        hintText: widget.hintText,
        helperText: widget.helperText,
        helperMaxLines: 2,
        prefixIcon: const Icon(Icons.lock_outline, size: 18),
        suffixIcon: IconButton(
          tooltip: _visible ? 'Ocultar contraseña' : 'Mostrar contraseña',
          icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          onPressed: () => setState(() => _visible = !_visible),
        ),
      ),
    );
  }
}

class _Logotipo extends StatelessWidget {
  const _Logotipo({this.claro = false});

  // true: sobre el panel verde (texto blanco).
  final bool claro;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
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
        Text(
          'GanaderíaPro',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontFamily: AppTheme.fuenteTitulos,
            fontWeight: FontWeight.w600,
            color: claro ? Colors.white : AppTheme.rancho900,
          ),
        ),
      ],
    );
  }
}

// Panel de la marca, a la izquierda del formulario en pantallas anchas.
class _PanelMarca extends StatelessWidget {
  const _PanelMarca();

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final titular = textos.displaySmall?.copyWith(height: 1.1, color: Colors.white, fontSize: 40);

    return DecoratedBox(
      decoration: const BoxDecoration(color: AppTheme.rancho950),
      child: Stack(
        children: [
          // Foto del campo de fondo, cubierta por el verde de la marca: se
          // ve desvanecida arriba y casi se apaga abajo, donde va el texto.
          Positioned.fill(
            child: Image.asset(
              'assets/images/fondo-login.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.6, 0),
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppTheme.rancho800.withValues(alpha: 0.62),
                    AppTheme.rancho900.withValues(alpha: 0.80),
                    AppTheme.rancho950.withValues(alpha: 0.94),
                  ],
                ),
              ),
            ),
          ),
          const Positioned.fill(child: CustomPaint(painter: _Surcos())),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Logotipo(claro: true),
                  const Spacer(),
                  Row(
                    children: [
                      Container(width: 28, height: 1.5, color: AppTheme.ambar600),
                      const SizedBox(width: 12),
                      Text(
                        'PLATAFORMA GANADERA',
                        style: AppTheme.mono.copyWith(fontSize: 11, letterSpacing: 2.4, color: AppTheme.ambar600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('Todo el control de tu rancho', style: titular),
                  Text('en un solo lugar.', style: titular?.copyWith(color: AppTheme.rancho300)),
                  const SizedBox(height: 18),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Text(
                      'Registrá tu ganado, seguí su sanidad y organizá tus corrales, '
                      'incluso sin señal en el campo.',
                      style: textos.bodyLarge?.copyWith(color: AppTheme.rancho200, height: 1.6),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _Rasgo(icono: Icons.cloud_off_outlined, texto: 'Funciona sin señal'),
                      _Rasgo(icono: Icons.vaccines_outlined, texto: 'Control sanitario'),
                      _Rasgo(icono: Icons.fence, texto: 'Corrales'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Rasgo extends StatelessWidget {
  const _Rasgo({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: AppTheme.rancho700.withValues(alpha: 0.6),
        border: Border.all(color: AppTheme.rancho600),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: AppTheme.rancho300),
          const SizedBox(width: 8),
          Text(
            texto,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

// Líneas curvas muy suaves, como surcos de un campo, sobre el panel verde.
class _Surcos extends CustomPainter {
  const _Surcos();

  @override
  void paint(Canvas canvas, Size size) {
    final pincel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppTheme.rancho300.withValues(alpha: 0.07);
    for (var i = 0; i < 9; i++) {
      final y = size.height * (0.25 + i * 0.09);
      final camino = Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(size.width * 0.5, y - size.height * 0.12, size.width, y + size.height * 0.04);
      canvas.drawPath(camino, pincel);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
