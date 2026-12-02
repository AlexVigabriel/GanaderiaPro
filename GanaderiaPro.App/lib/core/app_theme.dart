import 'package:flutter/material.dart';

// Identidad visual de toda la app, tomada del diseño de Figma (Plataforma de
// Gestión Ganadera): verde rancho, tierra y ámbar, Fraunces en los títulos,
// Outfit en el texto y JetBrains Mono en códigos y datos. Las pantallas no
// definen colores ni formas propias: las toman de acá.
class AppTheme {
  AppTheme._();

  // Verde rancho (de más oscuro a más claro).
  static const Color rancho950 = Color(0xFF091510);
  static const Color rancho900 = Color(0xFF0F2216);
  static const Color rancho800 = Color(0xFF1A3520);
  static const Color rancho700 = Color(0xFF22462A);
  static const Color rancho600 = Color(0xFF2A5C3F);
  static const Color rancho500 = Color(0xFF3A7A52);
  static const Color rancho400 = Color(0xFF4D9967);
  static const Color rancho300 = Color(0xFF7BBF8F);
  static const Color rancho200 = Color(0xFFB3D9C0);
  static const Color rancho100 = Color(0xFFDAEEE2);
  static const Color rancho50 = Color(0xFFF0F7F2);

  // Tierra.
  static const Color tierra900 = Color(0xFF2D2620);
  static const Color tierra700 = Color(0xFF5C4D3D);
  static const Color tierra500 = Color(0xFF8C7660);
  static const Color tierra300 = Color(0xFFB8A898);
  static const Color tierra100 = Color(0xFFE8E0D0);
  static const Color tierra50 = Color(0xFFF7F4EE);

  // Ámbar (acentos y avisos).
  static const Color ambar700 = Color(0xFFC17F24);
  static const Color ambar600 = Color(0xFFD4943A);
  static const Color ambar200 = Color(0xFFF5E8CC);
  static const Color ambar50 = Color(0xFFFDF6E9);

  static const Color texto = Color(0xFF1C2820);

  // Nombres anteriores, que siguen usando algunas pantallas.
  static const Color verdeNoche = rancho950;
  static const Color verdeBosque = rancho800;
  static const Color verdePrincipal = rancho600;
  static const Color verdeBrillante = rancho300;

  static const String fuenteTitulos = 'Fraunces';
  static const String fuenteTexto = 'Outfit';
  static const String fuenteMono = 'JetBrains Mono';

  // Radios del diseño: rounded-xl (botones y campos) y rounded-2xl (tarjetas).
  static const double radio = 12;
  static const double radioTarjeta = 16;

  // Códigos (arete, ID) y cifras chicas en JetBrains Mono.
  static const TextStyle mono = TextStyle(fontFamily: fuenteMono, fontWeight: FontWeight.w500);

  static ThemeData get claro {
    const colores = ColorScheme(
      brightness: Brightness.light,
      primary: rancho600,
      onPrimary: Colors.white,
      primaryContainer: rancho100,
      onPrimaryContainer: rancho800,
      secondary: ambar700,
      onSecondary: Colors.white,
      secondaryContainer: ambar50,
      onSecondaryContainer: Color(0xFFA85A00),
      tertiary: ambar700,
      onTertiary: Colors.white,
      tertiaryContainer: ambar50,
      onTertiaryContainer: Color(0xFFA85A00),
      error: Color(0xFFDC2626),
      onError: Colors.white,
      errorContainer: Color(0xFFFEE2E2),
      onErrorContainer: Color(0xFF991B1B),
      surface: Colors.white,
      onSurface: texto,
      onSurfaceVariant: tierra500,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: tierra50,
      surfaceContainer: tierra50,
      surfaceContainerHigh: Color(0xFFF1ECE2),
      surfaceContainerHighest: tierra100,
      outline: tierra300,
      outlineVariant: tierra100,
      inverseSurface: rancho900,
      onInverseSurface: Colors.white,
      inversePrimary: rancho300,
      shadow: Colors.black,
      scrim: rancho950,
    );
    return _construir(colores, fondo: tierra50, titulos: rancho900);
  }

  static ThemeData get oscuro {
    const colores = ColorScheme(
      brightness: Brightness.dark,
      primary: rancho300,
      onPrimary: rancho950,
      primaryContainer: rancho700,
      onPrimaryContainer: rancho100,
      secondary: ambar600,
      onSecondary: rancho950,
      secondaryContainer: Color(0xFF4A3412),
      onSecondaryContainer: ambar200,
      tertiary: ambar600,
      onTertiary: rancho950,
      tertiaryContainer: Color(0xFF4A3412),
      onTertiaryContainer: ambar200,
      error: Color(0xFFF87171),
      onError: rancho950,
      errorContainer: Color(0xFF5B1A1A),
      onErrorContainer: Color(0xFFFECACA),
      surface: rancho900,
      onSurface: Color(0xFFEDF3EE),
      onSurfaceVariant: tierra300,
      surfaceContainerLowest: rancho950,
      surfaceContainerLow: rancho900,
      surfaceContainer: rancho800,
      surfaceContainerHigh: rancho700,
      surfaceContainerHighest: rancho600,
      outline: rancho500,
      outlineVariant: rancho700,
      inverseSurface: tierra50,
      onInverseSurface: rancho900,
      inversePrimary: rancho600,
      shadow: Colors.black,
      scrim: Colors.black,
    );
    return _construir(colores, fondo: rancho950, titulos: Colors.white);
  }

  static ThemeData _construir(ColorScheme colores, {required Color fondo, required Color titulos}) {
    final base = ThemeData(useMaterial3: true, colorScheme: colores, fontFamily: fuenteTexto);
    final textos = _textos(base.textTheme, titulos);
    final esquinas = BorderRadius.circular(radio);
    final forma = RoundedRectangleBorder(borderRadius: esquinas);
    const tamanoBoton = Size(64, 42);
    const relleno = EdgeInsets.symmetric(horizontal: 16, vertical: 10);
    final textoBoton = textos.labelLarge;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colores,
      fontFamily: fuenteTexto,
      scaffoldBackgroundColor: fondo,
      textTheme: textos,
      dividerTheme: DividerThemeData(color: colores.outlineVariant, thickness: 0.8, space: 1),
      appBarTheme: AppBarThemeData(
        backgroundColor: colores.surface,
        foregroundColor: colores.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: colores.outlineVariant)),
        titleTextStyle: textos.titleLarge,
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: rancho800, shape: RoundedRectangleBorder()),
      listTileTheme: ListTileThemeData(
        selectedColor: colores.primary,
        selectedTileColor: colores.primary.withValues(alpha: 0.08),
        shape: forma,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: tamanoBoton,
          padding: relleno,
          shape: forma,
          textStyle: textoBoton,
          elevation: 0,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: tamanoBoton,
          padding: relleno,
          shape: forma,
          textStyle: textoBoton,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: tamanoBoton,
          padding: relleno,
          shape: forma,
          textStyle: textoBoton?.copyWith(fontWeight: FontWeight.w500),
          foregroundColor: colores.brightness == Brightness.light ? tierra700 : colores.onSurface,
          side: BorderSide(color: colores.outlineVariant),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: forma, textStyle: textoBoton),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(shape: forma),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(forma),
          minimumSize: const WidgetStatePropertyAll(Size(0, 38)),
          textStyle: WidgetStatePropertyAll(textos.labelMedium?.copyWith(fontWeight: FontWeight.w500)),
          side: WidgetStatePropertyAll(BorderSide(color: colores.outlineVariant)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (estados) => estados.contains(WidgetState.selected) ? colores.primary : colores.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (estados) => estados.contains(WidgetState.selected) ? colores.onPrimary : colores.onSurfaceVariant,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: colores.outlineVariant),
        backgroundColor: colores.surface,
        labelStyle: textos.labelMedium,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colores.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        hintStyle: textos.bodyMedium?.copyWith(color: colores.outline),
        labelStyle: textos.bodyMedium?.copyWith(color: colores.onSurfaceVariant),
        border: OutlineInputBorder(borderRadius: esquinas, borderSide: BorderSide(color: colores.outlineVariant)),
        enabledBorder: OutlineInputBorder(
          borderRadius: esquinas,
          borderSide: BorderSide(color: colores.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: esquinas,
          borderSide: BorderSide(color: colores.brightness == Brightness.light ? rancho400 : rancho300, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(borderRadius: esquinas, borderSide: BorderSide(color: colores.error)),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: esquinas,
          borderSide: BorderSide(color: colores.error, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colores.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioTarjeta),
          side: BorderSide(color: colores.outlineVariant, width: 0.8),
        ),
      ),
      // Tablas como en el diseño: encabezado sobre fondo tierra, texto chico en
      // gris tierra, y filas separadas por una línea muy suave.
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(colores.surfaceContainerLow),
        headingTextStyle: textos.labelSmall?.copyWith(
          color: colores.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
        dataTextStyle: textos.bodyMedium,
        dividerThickness: 0.8,
        headingRowHeight: 44,
        dataRowMinHeight: 52,
        dataRowMaxHeight: 60,
        dataRowColor: WidgetStateProperty.resolveWith(
          (estados) => estados.contains(WidgetState.hovered) ? colores.surfaceContainerLow : colores.surface,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colores.surface,
        surfaceTintColor: Colors.transparent,
        barrierColor: rancho950.withValues(alpha: 0.40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioTarjeta)),
        titleTextStyle: textos.titleLarge,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colores.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: esquinas,
          side: BorderSide(color: colores.outlineVariant),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: rancho900, borderRadius: BorderRadius.circular(8)),
        textStyle: textos.bodySmall?.copyWith(color: Colors.white),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: rancho900,
        contentTextStyle: textos.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: esquinas),
      ),
      badgeTheme: const BadgeThemeData(backgroundColor: Color(0xFFDC2626)),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colores.primary,
        linearTrackColor: colores.surfaceContainerHighest,
      ),
    );
  }

  // Fraunces en títulos; Outfit en el resto (fuente por defecto del tema).
  static TextTheme _textos(TextTheme base, Color titulos) {
    TextStyle? titulo(TextStyle? estilo, FontWeight peso) =>
        estilo?.copyWith(fontFamily: fuenteTitulos, fontWeight: peso, color: titulos, letterSpacing: -0.2);
    TextStyle? texto(TextStyle? estilo, FontWeight peso) => estilo?.copyWith(fontFamily: fuenteTexto, fontWeight: peso);

    return base.copyWith(
      displayLarge: titulo(base.displayLarge, FontWeight.w700),
      displayMedium: titulo(base.displayMedium, FontWeight.w700),
      displaySmall: titulo(base.displaySmall, FontWeight.w700),
      headlineLarge: titulo(base.headlineLarge, FontWeight.w700),
      headlineMedium: titulo(base.headlineMedium, FontWeight.w700),
      headlineSmall: titulo(base.headlineSmall, FontWeight.w700),
      titleLarge: titulo(base.titleLarge, FontWeight.w700),
      // titleMedium queda en Outfit: Flutter lo usa para el valor de las
      // listas desplegables, que deben verse igual que los campos.
      titleMedium: texto(base.titleMedium, FontWeight.w600),
      titleSmall: texto(base.titleSmall, FontWeight.w600),
      labelLarge: texto(base.labelLarge, FontWeight.w600),
      labelMedium: texto(base.labelMedium, FontWeight.w500),
      labelSmall: texto(base.labelSmall, FontWeight.w500),
      bodyLarge: texto(base.bodyLarge, FontWeight.w400),
      bodyMedium: texto(base.bodyMedium, FontWeight.w400),
      bodySmall: texto(base.bodySmall, FontWeight.w400),
    );
  }
}
