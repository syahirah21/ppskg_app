import 'package:flutter/material.dart';

import 'hos_smartmap.dart' show kNunito;
import 'services/embed.dart';

// Colours matched to the RISDA SmartMap web app: dark brown sidebar,
// mustard-gold highlights, cream page and beige cards.
const Color smartBrown = Color(0xFF2B2219);
const Color smartBrownLight = Color(0xFF4A3A26);
const Color smartGold = Color(0xFFE5B547);
const Color smartGoldDeep = Color(0xFFB8862B);
const Color smartCream = Color(0xFFFAF7F0);
const Color smartBeige = Color(0xFFF3EDE2);
const Color smartBorder = Color(0xFFE8DFCF);
const Color smartInk = Color(0xFF2A2118);
const Color smartMuted = Color(0xFF8A7C68);
const Color smartGreen = Color(0xFF3F8F46);
const Color smartOrange = Color(0xFFE67E1A);
const Color smartRed = Color(0xFFC62828);

/// Edits waiting on the device to be sent (Cari & Kemaskini drafts).
const Color smartBlue = Color(0xFF3B6EA8);

/// Windows at least this wide (laptops, desktops) get the desktop layout:
/// a sidebar instead of the bottom bar, and multi-column pages.
const double desktopBreakpoint = 900;

bool isDesktop(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= desktopBreakpoint;

/// Desktop text is drawn at this fraction of its phone size. Inside SmartMap
/// the text keeps SmartMap's own sizes, so nothing is shrunk there.
const double desktopTextScale = kEmbedded ? 1.0 : 0.88;

/// Inside SmartMap the app uses SmartMap's font and text sizes (Plus Jakarta
/// Sans, 14px body, 12px labels, 24px page title), so PPSKG reads like the
/// other modules (21-Nov-2026). The phone app keeps Nunito.
const String appFont = kEmbedded ? 'PlusJakartaSans' : kNunito;
const double _body = kEmbedded ? 14 : 13.5;

/// Widest the desktop page content grows before it is centred.
const double desktopContentWidth = 1200;

/// Centres [child] and caps its width at [desktopContentWidth].
Widget desktopContent(Widget child) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: desktopContentWidth),
    child: child,
  ),
);

/// Header gradient shared by every screen, like the SmartMap sidebar.
const LinearGradient headerGradient = LinearGradient(
  colors: [smartBrown, smartBrownLight],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: smartGold,
    brightness: brightness,
    primary: light ? smartGoldDeep : smartGold,
    onPrimary: light ? Colors.white : smartInk,
    tertiaryContainer: light ? const Color(0xFFFBEFD0) : smartBrownLight,
    onTertiaryContainer: light ? const Color(0xFF7A5A12) : smartGold,
    surface: light ? smartCream : const Color(0xFF1E1812),
    onSurface: light ? smartInk : const Color(0xFFF3EDE2),
    surfaceContainerLow: light ? smartBeige : const Color(0xFF2B2219),
    surfaceContainerHighest: light
        ? const Color(0xFFECE3D3)
        : const Color(0xFF3A2E20),
    outlineVariant: light ? smartBorder : const Color(0xFF4A3A26),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    // Nunito (bundled in assets/fonts), the same rounded font as Pengenalan,
    // Log masuk and Pilih Aplikasi, with one size scale for every page.
    fontFamily: appFont,
    textTheme: const TextTheme(
      displayMedium: TextStyle(fontSize: 38, fontWeight: FontWeight.w800),
      displaySmall: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      bodyMedium: TextStyle(fontSize: _body, fontWeight: FontWeight.w500),
      bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      labelLarge: TextStyle(fontSize: _body, fontWeight: FontWeight.w700),
      labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    // Gold buttons with dark text, like "Cari" and "Urus Peranan".
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: smartGold,
        foregroundColor: smartInk,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: light ? smartBeige : smartBrown,
      indicatorColor: smartGold,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

/// Always-light theme for cream cards and dialogs, so their text stays
/// dark and readable when the device is in dark mode.
final ThemeData lightTheme = buildTheme(Brightness.light);

/// Fixed colour per STATUS_TOREHAN value so charts and chips always match.
Color statusTorehanColor(String? status) => switch (status) {
  'Bertoreh' => smartGreen,
  'Tidak Bertoreh' => smartOrange,
  'Getah Muda' => smartGoldDeep,
  'Tukar Tanaman' => const Color(0xFF6D5A8C),
  'Tanah Diambil Kerajaan' => const Color(0xFF4F6B7A),
  'Pembinaan Bangunan Kekal' => const Color(0xFF8A5A44),
  _ => const Color(0xFFA89C8A),
};

IconData statusTorehanIcon(String? status) => switch (status) {
  'Bertoreh' => Icons.water_drop,
  'Tidak Bertoreh' => Icons.block,
  'Getah Muda' => Icons.eco,
  'Tukar Tanaman' => Icons.swap_horiz,
  'Tanah Diambil Kerajaan' => Icons.account_balance_outlined,
  'Pembinaan Bangunan Kekal' => Icons.apartment_outlined,
  _ => Icons.help_outline,
};

/// Formats an integer with thousands separators, e.g. 209795 -> 209,795.
String fmtInt(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
