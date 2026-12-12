import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ─────────────────────────────────────────────
// Palette De Couleurs Black & Gold Luxe
// ─────────────────────────────────────────────
class BLColors {
  BLColors._();

  // Arrière-plans
  static const Color black         = Color(0xFF0C0C0C); // Noir profond
  static const Color blackSoft     = Color(0xFF141414);
  static const Color blackCard     = Color(0xFF161616); // Fond des cartes
  static const Color blackElevated = Color(0xFF1F1F1F); // Fond élevé / champs

  // Accents Or Métallisé
  static const Color gold          = Color(0xFFD4AF37); // Or métallisé principal
  static const Color goldLight     = Color(0xFFF3E5AB); // Or clair
  static const Color goldDark      = Color(0xFFB8942A);
  static const Color goldMuted     = Color(0xFFC5A059); // Or doux / bordures

  // Typographie & Textes
  static const Color textPrimary   = Color(0xFFEEEEEE); // Blanc cassé
  static const Color textSecondary = Color(0xFF8E8E93); // Gris secondaire
  static const Color textMuted     = Color(0xFF636366); // Gris discret
  static const Color textOnGold    = Color(0xFF0C0C0C);

  // É tats / Statuts
  static const Color success       = Color(0xFF4CAF50);
  static const Color error         = Color(0xFFE57373); // Rouge erreur
  static const Color warning       = Color(0xFFFFA726);
  static const Color info          = Color(0xFF42A5F5);

  // Séparateurs & Bordures
  static const Color divider       = Color(0xFF222222);
  static const Color borderGold    = Color(0x40D4AF37);
}

// ─────────────────────────────────────────────
// Styles Typographiques
// ─────────────────────────────────────────────
class BLTextStyles {
  BLTextStyles._();

  static const String _primary = 'Montserrat';
  static const String _display = 'Cormorant';

  // Display (Cormorant — montants, prix, signatures)
  static const TextStyle displayLarge = TextStyle(
    fontFamily: _display, fontSize: 40, fontWeight: FontWeight.w600,
    color: BLColors.textPrimary, letterSpacing: 0.5,
  );
  static const TextStyle displayMedium = TextStyle(
    fontFamily: _display, fontSize: 32, fontWeight: FontWeight.w600,
    color: BLColors.textPrimary, letterSpacing: 0.3,
  );
  static const TextStyle reference = TextStyle(
    fontFamily: _display, fontSize: 26, fontWeight: FontWeight.w600,
    color: BLColors.textPrimary, letterSpacing: 0.4,
  );

  // Headings (Montserrat)
  static const TextStyle headingLarge = TextStyle(
    fontFamily: _primary, fontSize: 22, fontWeight: FontWeight.w700,
    color: BLColors.textPrimary, letterSpacing: -0.2,
  );
  static const TextStyle headingMedium = TextStyle(
    fontFamily: _primary, fontSize: 18, fontWeight: FontWeight.w600,
    color: BLColors.textPrimary,
  );
  static const TextStyle headingSmall = TextStyle(
    fontFamily: _primary, fontSize: 15, fontWeight: FontWeight.w600,
    color: BLColors.textPrimary,
  );

  // Body
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: _primary, fontSize: 15, fontWeight: FontWeight.w400,
    color: BLColors.textPrimary, height: 1.6,
  );
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: _primary, fontSize: 13, fontWeight: FontWeight.w400,
    color: BLColors.textSecondary, height: 1.5,
  );
  static const TextStyle bodySmall = TextStyle(
    fontFamily: _primary, fontSize: 11, fontWeight: FontWeight.w400,
    color: BLColors.textMuted,
  );

  // Labels
  static const TextStyle labelLarge = TextStyle(
    fontFamily: _primary, fontSize: 13, fontWeight: FontWeight.w600,
    color: BLColors.textPrimary, letterSpacing: 0.5,
  );
  static const TextStyle labelSmall = TextStyle(
    fontFamily: _primary, fontSize: 10, fontWeight: FontWeight.w600,
    color: BLColors.textSecondary, letterSpacing: 1.2,
  );

  // Accents
  static TextStyle get headingGold => headingMedium.copyWith(color: BLColors.gold);
  static TextStyle get labelGold   => labelLarge.copyWith(color: BLColors.gold);
  static TextStyle get priceStyle  => const TextStyle(
    fontFamily: _display, fontSize: 30, fontWeight: FontWeight.w600,
    color: BLColors.gold, letterSpacing: 0,
  );
}

// ─────────────────────────────────────────────
// Décors & Ombrages
// ─────────────────────────────────────────────
class BLDecorations {
  BLDecorations._();

  static BoxDecoration cardDecoration({double radius = 16, bool elevated = true}) => BoxDecoration(
    color: BLColors.blackCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: BLColors.divider, width: 0.8),
    boxShadow: elevated ? softShadow : null,
  );

  static BoxDecoration goldBorderCard({double radius = 16}) => BoxDecoration(
    color: BLColors.blackCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: BLColors.gold, width: 1),
    boxShadow: goldGlow,
  );

  static BoxDecoration goldGradientDecoration({double radius = 12}) => BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    gradient: const LinearGradient(
      colors: [BLColors.gold, BLColors.goldMuted],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static List<BoxShadow> get goldGlow => const [
    BoxShadow(color: Color(0x26D4AF37), blurRadius: 10, spreadRadius: 1),
  ];

  static List<BoxShadow> get softShadow => const [
    BoxShadow(color: Color(0x4D000000), blurRadius: 6, offset: Offset(0, 3)),
  ];
}

// ─────────────────────────────────────────────
// Light Theme Palette
// ─────────────────────────────────────────────
class BLColorsLight {
  BLColorsLight._();

  static const Color background    = Color(0xFFFAF9F6);
  static const Color surface       = Color(0xFFFFFFFF);
  static const Color surfaceAlt    = Color(0xFFF0EEE9);
  static const Color textPrimary   = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF5A5A5A);
  static const Color textMuted     = Color(0xFF8F897C);
  static const Color divider       = Color(0xFFE0DDD5);
}

// ─────────────────────────────────────────────
// Extension De Thème
// ─────────────────────────────────────────────
@immutable
class BLColorScheme extends ThemeExtension<BLColorScheme> {
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color divider;
  final Color accent;
  final Color accentLight;
  final Color accentDark;
  final Color onAccent;

  const BLColorScheme({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.accent,
    required this.accentLight,
    required this.accentDark,
    required this.onAccent,
  });

  static const dark = BLColorScheme(
    background: BLColors.black,
    surface: BLColors.blackCard,
    surfaceAlt: BLColors.blackElevated,
    textPrimary: BLColors.textPrimary,
    textSecondary: BLColors.textSecondary,
    textMuted: BLColors.textMuted,
    divider: BLColors.divider,
    accent: BLColors.gold,
    accentLight: BLColors.goldLight,
    accentDark: BLColors.goldMuted,
    onAccent: BLColors.textOnGold,
  );

  static const light = BLColorScheme(
    background: BLColorsLight.background,
    surface: BLColorsLight.surface,
    surfaceAlt: BLColorsLight.surfaceAlt,
    textPrimary: BLColorsLight.textPrimary,
    textSecondary: BLColorsLight.textSecondary,
    textMuted: BLColorsLight.textMuted,
    divider: BLColorsLight.divider,
    accent: BLColors.goldMuted,
    accentLight: BLColors.gold,
    accentDark: BLColors.goldDark,
    onAccent: BLColors.textOnGold,
  );

  @override
  BLColorScheme copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? divider,
    Color? accent,
    Color? accentLight,
    Color? accentDark,
    Color? onAccent,
  }) {
    return BLColorScheme(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      divider: divider ?? this.divider,
      accent: accent ?? this.accent,
      accentLight: accentLight ?? this.accentLight,
      accentDark: accentDark ?? this.accentDark,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  BLColorScheme lerp(ThemeExtension<BLColorScheme>? other, double t) {
    if (other is! BLColorScheme) return this;
    return BLColorScheme(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentLight: Color.lerp(accentLight, other.accentLight, t)!,
      accentDark: Color.lerp(accentDark, other.accentDark, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}

extension BLColorSchemeX on BuildContext {
  BLColorScheme get blColors => Theme.of(this).extension<BLColorScheme>()!;
}

// ─────────────────────────────────────────────
// Configuration ThemeData
// ─────────────────────────────────────────────
class BLTheme {
  BLTheme._();

  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary:     BLColors.gold,
      onPrimary:   BLColors.textOnGold,
      secondary:   BLColors.goldLight,
      onSecondary: BLColors.textOnGold,
      surface:     BLColors.blackCard,
      onSurface:   BLColors.textPrimary,
      error:       BLColors.error,
      onError:     BLColors.textOnGold,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: BLColors.black,
      fontFamily: 'Montserrat',
      extensions: const [BLColorScheme.dark],

      appBarTheme: const AppBarTheme(
        backgroundColor: BLColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 13,
          letterSpacing: 2.0,
          fontWeight: FontWeight.w400,
          color: BLColors.textPrimary,
        ),
        iconTheme: IconThemeData(color: BLColors.textPrimary),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: BLColors.blackCard,
        selectedItemColor: BLColors.gold,
        unselectedItemColor: BLColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      cardTheme: CardThemeData(
        color: BLColors.blackCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BLColors.divider, width: 0.8),
        ),
        margin: EdgeInsets.zero,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BLColors.blackCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BLColors.divider, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BLColors.divider, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BLColors.gold, width: 1.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BLColors.error, width: 0.8),
        ),
        hintStyle: BLTextStyles.bodyMedium,
        labelStyle: BLTextStyles.labelLarge,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BLColors.gold,
          foregroundColor: BLColors.textOnGold,
          minimumSize: const Size(double.infinity, 54),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: 'Montserrat', fontSize: 13,
            fontWeight: FontWeight.w700, letterSpacing: 1.2,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BLColors.gold,
          minimumSize: const Size(double.infinity, 54),
          side: const BorderSide(color: BLColors.gold, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: 'Montserrat', fontSize: 13,
            fontWeight: FontWeight.w700, letterSpacing: 1.2,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: BLColors.gold,
          textStyle: const TextStyle(
            fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w600,
          ),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: BLColors.divider, thickness: 0.5, space: 0,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: BLColors.blackElevated,
        labelStyle: BLTextStyles.labelLarge,
        side: const BorderSide(color: BLColors.divider, width: 0.8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: BLColors.blackElevated,
        contentTextStyle: BLTextStyles.bodyMedium.copyWith(color: BLColors.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary:   BLColors.goldMuted,
      onPrimary: BLColors.textOnGold,
      secondary: BLColors.gold,
      onSecondary: BLColors.textOnGold,
      surface:   BLColorsLight.surface,
      error:     BLColors.error,
      onSurface: BLColorsLight.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: BLColorsLight.background,
      fontFamily: 'Montserrat',
      extensions: const [BLColorScheme.light],

      appBarTheme: const AppBarTheme(
        backgroundColor: BLColorsLight.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Montserrat', fontSize: 13, letterSpacing: 2.0, fontWeight: FontWeight.w400,
          color: BLColorsLight.textPrimary,
        ),
        iconTheme: IconThemeData(color: BLColorsLight.textPrimary),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: BLColorsLight.surface,
        selectedItemColor: BLColors.goldMuted,
        unselectedItemColor: BLColorsLight.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      cardTheme: CardThemeData(
        color: BLColorsLight.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: BLColorsLight.divider, width: 0.8),
        ),
        margin: EdgeInsets.zero,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BLColorsLight.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BLColorsLight.divider, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BLColorsLight.divider, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BLColors.goldMuted, width: 1.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: BLColors.error, width: 0.8),
        ),
        hintStyle: const TextStyle(color: BLColorsLight.textSecondary, fontFamily: 'Montserrat', fontSize: 13),
        labelStyle: const TextStyle(color: BLColorsLight.textPrimary, fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w600),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BLColors.goldMuted,
          foregroundColor: BLColors.textOnGold,
          minimumSize: const Size(double.infinity, 54),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.2,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BLColors.goldMuted,
          minimumSize: const Size(double.infinity, 54),
          side: const BorderSide(color: BLColors.goldMuted, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.2,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: BLColors.goldMuted,
          textStyle: const TextStyle(fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),

      dividerTheme: const DividerThemeData(color: BLColorsLight.divider, thickness: 0.5, space: 0),

      chipTheme: ChipThemeData(
        backgroundColor: BLColorsLight.surfaceAlt,
        labelStyle: const TextStyle(fontFamily: 'Montserrat', fontSize: 13, fontWeight: FontWeight.w600, color: BLColorsLight.textPrimary),
        side: const BorderSide(color: BLColorsLight.divider, width: 0.8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: BLColorsLight.surfaceAlt,
        contentTextStyle: const TextStyle(color: BLColorsLight.textPrimary, fontFamily: 'Montserrat', fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}