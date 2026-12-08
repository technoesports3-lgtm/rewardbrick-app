import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================================
//  REWARD BRICK — PREMIUM "AURORA" DESIGN SYSTEM
//  Vibrant purple gradients · deep-space surfaces · ambient glows · soft cards
//
//  Every screen in the app is built on top of this file. No plain white
//  backgrounds are allowed: the entire experience lives on the aurora canvas.
// ============================================================================

// ============================================
// 1. CORE PALETTE (new semantic tokens)
// ============================================

/// Deepest canvas colour — behind everything.
const Color inkBase = Color(0xFF070312);
const Color inkDeep = Color(0xFF0C0518);
const Color inkElevated = Color(0xFF140A29);

/// Card surfaces (already tinted purple, never white).
const Color surface = Color(0xFF1B1033);
const Color surfaceAlt = Color(0xFF241543);
const Color surfaceHigh = Color(0xFF2E1C52);
const Color surfaceGlass = Color(0x661B1033);

/// Brand purples.
const Color brandPurple = Color(0xFF7C3AED);
const Color brandViolet = Color(0xFFA855F7);
const Color brandMagenta = Color(0xFFD946EF);
const Color brandPink = Color(0xFFF472B6);
const Color brandIndigo = Color(0xFF4C1D95);

/// Accents.
const Color gold = Color(0xFFFFC93C);
const Color goldDeep = Color(0xFFFF9F1C);
const Color mint = Color(0xFF34D399);
const Color aqua = Color(0xFF22D3EE);
const Color coral = Color(0xFFFB7185);
const Color danger = Color(0xFFFF4D6D);

/// Text.
const Color textPrimary = Color(0xFFF7F3FF);
const Color textSecondary = Color(0xFFC9B8EC);
const Color textTertiary = Color(0xFF9A85C4);
const Color textDisabled = Color(0xFF6B5A8F);

// ============================================
// 2. GRADIENTS
// ============================================

/// Full-screen background (animated on top of this by AuroraBackground).
const LinearGradient auroraBackground = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0xFF12061F),
    Color(0xFF0A0416),
    Color(0xFF160A2E),
  ],
  stops: [0.0, 0.55, 1.0],
);

/// Primary brand CTA gradient.
const LinearGradient brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF8B5CF6), Color(0xFFD946EF), Color(0xFFF472B6)],
  stops: [0.0, 0.55, 1.0],
);

/// Deep purple card gradient.
const LinearGradient cardGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF241543), Color(0xFF170D2C)],
);

/// Glass panel gradient for elevated content.
const LinearGradient glassGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0x33A855F7), Color(0x11D946EF)],
);

/// Gold "coins" gradient.
const LinearGradient goldGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFFD75E), Color(0xFFFF9F1C)],
);

/// Mint "success / withdrawal" gradient.
const LinearGradient mintGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF34D399), Color(0xFF10B981)],
);

/// Red/danger gradient for destructive actions.
const LinearGradient dangerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFFB7185), Color(0xFFE11D48)],
);

/// Sweep used for shimmer skeletons.
const LinearGradient shimmerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0x14FFFFFF), Color(0x33FFFFFF), Color(0x14FFFFFF)],
);

// ============================================
// 3. AMBIENT GLOWS
// ============================================

List<BoxShadow> glowPurple({double blur = 34, double alpha = .38}) => [
      BoxShadow(
        color: brandPurple.withValues(alpha: alpha),
        blurRadius: blur,
        spreadRadius: 1,
      ),
      BoxShadow(
        color: brandMagenta.withValues(alpha: alpha * .55),
        blurRadius: blur * 1.6,
        spreadRadius: 2,
      ),
    ];

List<BoxShadow> glowGold({double blur = 26, double alpha = .32}) => [
      BoxShadow(
        color: gold.withValues(alpha: alpha),
        blurRadius: blur,
        spreadRadius: 1,
      ),
    ];

List<BoxShadow> glowMint({double blur = 24, double alpha = .28}) => [
      BoxShadow(
        color: mint.withValues(alpha: alpha),
        blurRadius: blur,
      ),
    ];

/// Standard elevation for cards sitting on the aurora canvas.
List<BoxShadow> cardShadow = [
  BoxShadow(
    color: const Color(0xFF05010D).withValues(alpha: .55),
    blurRadius: 28,
    offset: const Offset(0, 14),
  ),
  BoxShadow(
    color: brandPurple.withValues(alpha: .10),
    blurRadius: 40,
    offset: const Offset(0, 6),
  ),
];

// ============================================
// 4. DECORATIONS
// ============================================

BoxDecoration premiumCard({
  Color? color,
  Gradient? gradient,
  double radius = 26,
  bool glow = false,
  Color borderColor = const Color(0x2EA855F7),
}) =>
    BoxDecoration(
      color: gradient == null ? (color ?? surface) : null,
      gradient: gradient ?? cardGradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: glow ? [...cardShadow, ...glowPurple(blur: 26, alpha: .18)] : cardShadow,
    );

BoxDecoration glassCard({double radius = 26, bool glow = false}) => BoxDecoration(
      gradient: glassGradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0x40FFFFFF)),
      boxShadow: glow ? glowPurple(blur: 30) : const [],
    );

BoxDecoration pillDecoration({
  Gradient? gradient,
  Color color = surfaceAlt,
  Color border = const Color(0x33A855F7),
}) =>
    BoxDecoration(
      color: gradient == null ? color : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(100),
      border: Border.all(color: border),
    );

// ============================================
// 5. TYPOGRAPHY
// ============================================

TextStyle _display(double size, FontWeight weight, {Color? color, double? spacing}) =>
    GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color ?? textPrimary,
      height: 1.2,
      letterSpacing: spacing ?? -0.5,
    );

TextStyle heading1 = _display(30, FontWeight.w800, spacing: -0.8);
TextStyle heading2 = _display(23, FontWeight.w700, spacing: -0.4);
TextStyle heading3 = _display(18, FontWeight.w700, spacing: -0.2);

TextStyle bodyLarge = GoogleFonts.poppins(
  fontSize: 15.5,
  fontWeight: FontWeight.w500,
  color: textSecondary,
  height: 1.5,
);

TextStyle bodyMedium = GoogleFonts.poppins(
  fontSize: 13.5,
  fontWeight: FontWeight.w500,
  color: textSecondary,
  height: 1.45,
);

TextStyle bodySmall = GoogleFonts.poppins(
  fontSize: 12,
  fontWeight: FontWeight.w500,
  color: textTertiary,
  height: 1.4,
);

TextStyle labelCaps = GoogleFonts.poppins(
  fontSize: 11,
  fontWeight: FontWeight.w700,
  color: textTertiary,
  letterSpacing: 1.4,
);

// ============================================
// 6. SPACING / RADII / MOTION
// ============================================

const double spacing4 = 4;
const double spacing8 = 8;
const double spacing12 = 12;
const double spacing16 = 16;
const double spacing20 = 20;
const double spacing24 = 24;
const double spacing28 = 28;
const double spacing32 = 32;

const double radiusSmall = 10;
const double radiusMedium = 16;
const double radiusLarge = 22;
const double radiusXL = 28;
const double radiusCircle = 100;

const Duration fastAnimation = Duration(milliseconds: 180);
const Duration normalAnimation = Duration(milliseconds: 300);
const Duration slowAnimation = Duration(milliseconds: 520);
const Duration verySlowAnimation = Duration(milliseconds: 900);

/// Soft page-entry animation curve used across screens.
const Curve premiumCurve = Curves.easeOutCubic;

// ============================================
// 7. THEME
// ============================================

ThemeData appTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: inkBase,
  canvasColor: inkBase,
  splashFactory: InkSparkle.splashFactory,
  primaryColor: brandPurple,
  colorScheme: const ColorScheme.dark(
    primary: brandViolet,
    onPrimary: Color(0xFFFFFFFF),
    secondary: brandMagenta,
    onSecondary: Color(0xFFFFFFFF),
    surface: surface,
    onSurface: textPrimary,
    error: danger,
    onError: Color(0xFFFFFFFF),
    outline: Color(0x332EA855F7),
  ),
  textTheme: TextTheme(
    displayLarge: heading1,
    displayMedium: heading2,
    titleLarge: heading3,
    bodyLarge: bodyLarge,
    bodyMedium: bodyMedium,
    labelSmall: bodySmall,
  ),
  iconTheme: const IconThemeData(color: brandViolet, size: 24),
  appBarTheme: AppBarTheme(
    backgroundColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    centerTitle: false,
    iconTheme: const IconThemeData(color: textPrimary),
    titleTextStyle: heading3,
    systemOverlayStyle: SystemUiOverlayStyle.light,
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: surfaceHigh,
    contentTextStyle: bodyMedium.copyWith(color: textPrimary),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
    insetPadding: const EdgeInsets.all(16),
  ),
  dividerTheme: const DividerThemeData(color: Color(0x1FFFFFFF), thickness: 1),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: const Color(0xF2140A29),
    indicatorColor: brandPurple.withValues(alpha: .28),
    elevation: 0,
    height: 68,
    labelTextStyle: WidgetStateProperty.all(
      GoogleFonts.poppins(fontSize: 10.5, fontWeight: FontWeight.w600, color: textSecondary),
    ),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        color: states.contains(WidgetState.selected) ? textPrimary : textTertiary,
        size: 24,
      ),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: brandPurple,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMedium)),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFF22143D),
    hintStyle: bodyMedium.copyWith(color: textTertiary),
    labelStyle: bodyMedium.copyWith(color: textTertiary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0x2EA855F7)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0x2EA855F7)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: brandViolet, width: 1.4),
    ),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: brandViolet,
    linearTrackColor: Color(0xFF2A1A4A),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: surface,
    modalBackgroundColor: surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    titleTextStyle: heading3,
    contentTextStyle: bodyMedium,
  ),
);

// ============================================================================
// 8. LEGACY ALIASES
// ----------------------------------------------------------------------------
//  The existing screens were written against the old blue/white palette. These
//  aliases keep every screen compiling while instantly re-skinning it into the
//  new dark-purple aurora world. New code should prefer the semantic tokens
//  above (textPrimary, surface, brandViolet, premiumCard, ...).
// ============================================================================

const Color primarySkyBlue = brandViolet;
const Color primaryLightBlue = Color(0xFFB794F6); // soft lavender border/tint
const Color primaryDarkBlue = brandPurple;

const Color accentCreamy = Color(0xFFFFE9B3);
const Color accentPeach = gold;
const Color accentCoral = brandMagenta;

const Color bgLight = inkBase;
const Color bgSoft = inkDeep;
const Color bgWhite = surface; // never white — cards are purple glass

const Color successGreen = mint;
const Color warningOrange = gold;
const Color errorRed = danger;
const Color infoBlue = aqua;

const Color textDark = textPrimary;
const Color textMedium = textSecondary;
const Color textLight = textTertiary;
const Color textHint = textDisabled;

const Color shadowColor = Color(0xFF12061F);
const Color highlightColor = Color(0x33FFFFFF);

/// Raised premium card (legacy `offerCard`).
BoxDecoration offerCard = premiumCard();

BoxDecoration neomorphicPressed = BoxDecoration(
  color: surfaceAlt,
  borderRadius: BorderRadius.circular(radiusMedium),
  border: Border.all(color: const Color(0x1FFFFFFF)),
);

BoxDecoration neomorphicRaised = premiumCard();

BoxDecoration buttonPrimary = BoxDecoration(
  gradient: brandGradient,
  borderRadius: BorderRadius.circular(radiusMedium),
  boxShadow: glowPurple(blur: 22, alpha: .42),
);

BoxDecoration buttonSecondary = BoxDecoration(
  gradient: goldGradient,
  borderRadius: BorderRadius.circular(radiusMedium),
  boxShadow: glowGold(blur: 20, alpha: .3),
);

BoxDecoration inputField = BoxDecoration(
  color: const Color(0xFF22143D),
  borderRadius: BorderRadius.circular(radiusMedium),
  border: Border.all(color: const Color(0x2EA855F7)),
);

List<BoxShadow> softShadow = [
  BoxShadow(
    color: const Color(0xFF05010D).withValues(alpha: .45),
    blurRadius: 12,
    offset: const Offset(0, 4),
  ),
];

List<BoxShadow> mediumShadow = [
  BoxShadow(
    color: const Color(0xFF05010D).withValues(alpha: .5),
    blurRadius: 20,
    offset: const Offset(0, 8),
  ),
];

List<BoxShadow> deepShadow = [
  ...cardShadow,
];

List<BoxShadow> insetEffect = [
  BoxShadow(
    color: const Color(0xFF05010D).withValues(alpha: .6),
    blurRadius: 14,
    offset: const Offset(0, 4),
  ),
];

LinearGradient skyToCreamy = const LinearGradient(
  colors: [brandPurple, brandMagenta],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

LinearGradient creamyToSky = const LinearGradient(
  colors: [brandMagenta, brandPurple],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
