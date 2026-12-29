import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================================
//  REWARD BRICK — ROYAL BLUE + PURPLE FANTASY DESIGN SYSTEM
//  Royal blue & purple fantasy canvas · glowing borders · white contrast text
//
//  Every screen in the app is built on top of this shared palette.
// ============================================================================

// ============================================
// 1. CORE PALETTE (new semantic tokens)
// ============================================

/// Deep royal blue-purple canvas and raised surfaces.
const Color inkBase = Color(0xFF0E143E);
const Color inkDeep = Color(0xFF17184F);
const Color inkElevated = Color(0xFF211C5E);

/// Translucent royal purple-blue card surfaces.
const Color surface = Color(0xFF1D1E54);
const Color surfaceAlt = Color(0xFF262364);
const Color surfaceHigh = Color(0xFF312A7A);
const Color surfaceGlass = Color(0x442E2772);

/// Brand purples & royal blues.
const Color brandPurple = Color(0xFF7C3AED);
const Color brandViolet = Color(0xFF8B5CF6);
const Color brandMagenta = Color(0xFFD946EF);
const Color brandPink = Color(0xFFF472B6);
const Color brandIndigo = Color(0xFF1E1B5E);
const Color rewardCyanBlue = Color(0xFF38BDF8);

/// Accents.
const Color gold = Color(0xFFFFD15C);
const Color goldDeep = Color(0xFFF59E0B);
const Color mint = Color(0xFF34D399);
const Color aqua = Color(0xFF22D3EE);
const Color coral = Color(0xFFFB7185);
const Color danger = Color(0xFFFF4D6D);

/// High-contrast white & lavender text.
const Color textPrimary = Color(0xFFFFFFFF);
const Color textSecondary = Color(0xFFEDE9FE);
const Color textTertiary = Color(0xFFC4B5FD);
const Color textDisabled = Color(0xFF8B84BF);

// ============================================
// 2. GRADIENTS
// ============================================

/// Full-screen Royal Blue + Purple fantasy canvas.
const LinearGradient auroraBackground = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0xFF122368),
    Color(0xFF2B1C6E),
    Color(0xFF421578),
  ],
  stops: [0.0, 0.52, 1.0],
);

/// Royal purple-blue gradient for primary actions and selected reward highlights.
const LinearGradient rewardGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0xFF4F46E5),
    Color(0xFF7C3AED),
    Color(0xFF9333EA),
  ],
  stops: [0.0, 0.55, 1.0],
);

const LinearGradient royalGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
);

const LinearGradient violetMagentaGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFEC4899), Color(0xFF7C3AED)],
);

const LinearGradient berryGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFF43F5E), Color(0xFFD946EF)],
);

const LinearGradient cyanBlueGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF06B6D4), Color(0xFF2563EB)],
);

const LinearGradient indigoBlueGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
);

const LinearGradient emeraldTealGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF10B981), Color(0xFF0284C7)],
);

const LinearGradient amberOrangeGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
);

const List<LinearGradient> rewardCardGradients = [
  indigoBlueGradient,
  cyanBlueGradient,
  violetMagentaGradient,
  emeraldTealGradient,
  amberOrangeGradient,
  berryGradient,
  royalGradient,
];

LinearGradient rewardCardGradient(int index) =>
    rewardCardGradients[index % rewardCardGradients.length];

const LinearGradient brandGradient = rewardGradient;
const LinearGradient cardGradient = royalGradient;

/// Soft royal purple-blue gradient for raised panels.
const LinearGradient glassGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [surfaceAlt, surface],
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

List<BoxShadow> glowPurple({double blur = 30, double alpha = .18}) => [
      BoxShadow(
        color: brandPurple.withValues(alpha: alpha * .5),
        blurRadius: blur,
      ),
      BoxShadow(
        color: brandMagenta.withValues(alpha: alpha * .2),
        blurRadius: blur * 1.2,
      ),
    ];

List<BoxShadow> glowGold({double blur = 24, double alpha = .16}) => [
      BoxShadow(
        color: gold.withValues(alpha: alpha),
        blurRadius: blur,
        spreadRadius: 1,
      ),
    ];

List<BoxShadow> glowMint({double blur = 22, double alpha = .14}) => [
      BoxShadow(
        color: mint.withValues(alpha: alpha),
        blurRadius: blur,
      ),
    ];

/// Standard elevation + subtle ambient glow for cards on the fantasy canvas.
List<BoxShadow> cardShadow = [
  BoxShadow(
    color: const Color(0xFF070A24).withValues(alpha: .42),
    blurRadius: 18,
    offset: const Offset(0, 6),
  ),
  BoxShadow(
    color: const Color(0xFF8B5CF6).withValues(alpha: .18),
    blurRadius: 16,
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
  Color borderColor = const Color(0x66A78BFA),
}) {
  final fillGradient = gradient;
  return BoxDecoration(
      color: fillGradient == null ? (color ?? surface) : null,
      gradient: fillGradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1.2),
      boxShadow: glow
          ? [...cardShadow, ...glowPurple(blur: 28, alpha: .32)]
          : cardShadow);
}

BoxDecoration glassCard({double radius = 26, bool glow = false}) =>
    BoxDecoration(
      gradient: glassGradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0x66A78BFA), width: 1.2),
      boxShadow: glow
          ? [...cardShadow, ...glowPurple(blur: 26, alpha: .28)]
          : cardShadow,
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

TextStyle _display(double size, FontWeight weight,
        {Color? color, double? spacing}) =>
    GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      color: color ?? textPrimary,
      height: 1.18,
      letterSpacing: spacing ?? -0.4,
    );

TextStyle heading1 = _display(30, FontWeight.w800, spacing: -0.7);
TextStyle heading2 = _display(23, FontWeight.w700, spacing: -0.35);
TextStyle heading3 = _display(18.5, FontWeight.w700, spacing: -0.2);

TextStyle bodyLarge = GoogleFonts.plusJakartaSans(
  fontSize: 15.5,
  fontWeight: FontWeight.w600,
  color: textSecondary,
  height: 1.5,
);

TextStyle bodyMedium = GoogleFonts.plusJakartaSans(
  fontSize: 13.5,
  fontWeight: FontWeight.w500,
  color: textSecondary,
  height: 1.45,
);

TextStyle bodySmall = GoogleFonts.plusJakartaSans(
  fontSize: 12,
  fontWeight: FontWeight.w500,
  color: textTertiary,
  height: 1.4,
);

TextStyle labelCaps = GoogleFonts.outfit(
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
    outline: Color(0x55A78BFA),
  ),
  textTheme: TextTheme(
    displayLarge: heading1,
    displayMedium: heading2,
    titleLarge: heading3,
    bodyLarge: bodyLarge,
    bodyMedium: bodyMedium,
    labelSmall: bodySmall,
  ),
  iconTheme: const IconThemeData(color: textPrimary, size: 24),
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
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMedium)),
    insetPadding: const EdgeInsets.all(16),
  ),
  dividerTheme: const DividerThemeData(color: Color(0x33A78BFA), thickness: 1),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: const Color(0xFF151648),
    indicatorColor: brandViolet.withValues(alpha: .32),
    elevation: 0,
    height: 68,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => GoogleFonts.poppins(
        fontSize: 10.5,
        fontWeight: states.contains(WidgetState.selected)
            ? FontWeight.w700
            : FontWeight.w500,
        color:
            states.contains(WidgetState.selected) ? textPrimary : textTertiary,
      ),
    ),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        color:
            states.contains(WidgetState.selected) ? textPrimary : textTertiary,
        size: 24,
      ),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: brandPurple,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium)),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      textStyle:
          GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 14.5),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFF1E2058),
    hintStyle: bodyMedium.copyWith(color: textTertiary),
    labelStyle: bodyMedium.copyWith(color: textSecondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0x55A78BFA)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0x55A78BFA)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: aqua, width: 1.5),
    ),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: aqua,
    linearTrackColor: Color(0x33A78BFA),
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
//  aliases keep every screen compiling while using the shared light palette.
//  New code should prefer the semantic tokens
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
const Color bgWhite = surface;

const Color successGreen = mint;
const Color warningOrange = gold;
const Color errorRed = danger;
const Color infoBlue = aqua;

const Color textDark = textPrimary;
const Color textMedium = textSecondary;
const Color textLight = textTertiary;
const Color textHint = textDisabled;

const Color shadowColor = Color(0x1A241A35);
const Color highlightColor = Color(0x147C3AED);

/// Raised premium card (legacy `offerCard`).
BoxDecoration offerCard = premiumCard();

BoxDecoration neomorphicPressed = BoxDecoration(
  gradient: cardGradient,
  borderRadius: BorderRadius.circular(radiusMedium),
  border: Border.all(color: const Color(0x66FFFFFF)),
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
  color: const Color(0xFF1E2058),
  borderRadius: BorderRadius.circular(radiusMedium),
  border: Border.all(color: const Color(0x55A78BFA)),
);

List<BoxShadow> softShadow = [
  BoxShadow(
    color: const Color(0xFF36234F).withValues(alpha: .08),
    blurRadius: 12,
    offset: const Offset(0, 4),
  ),
];

List<BoxShadow> mediumShadow = [
  BoxShadow(
    color: const Color(0xFF36234F).withValues(alpha: .12),
    blurRadius: 20,
    offset: const Offset(0, 8),
  ),
];

List<BoxShadow> deepShadow = [
  ...cardShadow,
];

List<BoxShadow> insetEffect = [
  BoxShadow(
    color: const Color(0xFF36234F).withValues(alpha: .10),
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
