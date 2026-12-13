import 'package:flutter/material.dart';

/// Font utama aplikasi (dibundel di assets/fonts/outfit).
const String kFontFamily = 'Outfit';

/// Design token — arah desain "Malam": gelap, premium, kartu kaca,
/// aksen mint & ungu.
class AppColors {
  const AppColors._();

  // Latar & permukaan
  static const bg = Color(0xFF07090D);
  static const surface = Color(0x0BFFFFFF); // kaca 4.5%
  static const surfaceStrong = Color(0xFF12151C);
  static const surfaceRaised = Color(0x0FFFFFFF); // 6%
  static const navBg = Color(0xE6161920);

  static const border = Color(0x14FFFFFF); // 8%
  static const borderStrong = Color(0x24FFFFFF);

  // Teks
  static const textPrimary = Color(0xFFF1F3F8);
  static const textSoft = Color(0xFFC9CEDA);
  static const textSecondary = Color(0xFF8A90A0);
  static const textFaint = Color(0xFF5C6272);
  static const onAccent = Color(0xFF04130E);

  // Aksen
  static const mint = Color(0xFF2DD4A0);
  static const mintLight = Color(0xFF5EF0C0);
  static const mintPale = Color(0xFF7EE8C6);
  static const mintBg = Color(0x242DD4A0); // 14%
  static const violet = Color(0xFF8168FF);
  static const violetBg = Color(0x248168FF);

  static const amber = Color(0xFFFFB547);
  static const amberBg = Color(0x24FFB547);
  static const coral = Color(0xFFFF6B6B);
  static const coralBg = Color(0x24FF6B6B);

  static const primary = mint;
  static const danger = coral;

  static const mintGradient = LinearGradient(colors: <Color>[mint, mintPale]);

  static const ringGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[mint, violet],
  );

  /// Warna per label sentimen.
  static Color sentimentColor(String label) {
    switch (label.toLowerCase()) {
      case 'positif':
        return mint;
      case 'netral':
        return amber;
      case 'negatif':
        return coral;
      default:
        return textSecondary;
    }
  }

  static Color sentimentBg(String label) {
    switch (label.toLowerCase()) {
      case 'positif':
        return mintBg;
      case 'netral':
        return amberBg;
      case 'negatif':
        return coralBg;
      default:
        return surfaceRaised;
    }
  }

  static String sentimentEmoji(String label) {
    switch (label.toLowerCase()) {
      case 'positif':
        return '😊';
      case 'netral':
        return '😐';
      case 'negatif':
        return '☹️';
      default:
        return '•';
    }
  }
}

/// Tipografi. Angka besar memakai bobot tipis (w300) + tebal (w700)
/// untuk kesan "fintech".
class AppText {
  const AppText._();

  static const hero = TextStyle(
    fontSize: 40,
    fontWeight: FontWeight.w300,
    color: AppColors.textPrimary,
    height: 1.1,
    letterSpacing: -1,
  );
  static const h1 = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.2,
    letterSpacing: -0.5,
  );
  static const h2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    height: 1.2,
    letterSpacing: -0.3,
  );
  static const h3 = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.2,
  );
  static const amountMid = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.mintLight,
  );

  static const cardTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const value = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );
  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSoft,
    height: 1.55,
  );
  static const bodySecondary = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.45,
  );
  static const listTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );
  static const overline = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
    letterSpacing: 1.1,
  );
  static const labelStrong = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );
  static const button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
}

ThemeData buildAppTheme() {
  final ColorScheme scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.mint,
        brightness: Brightness.dark,
      ).copyWith(
        primary: AppColors.mint,
        onPrimary: AppColors.onAccent,
        secondary: AppColors.violet,
        surface: AppColors.surfaceStrong,
        onSurface: AppColors.textPrimary,
        error: AppColors.coral,
      );

  final OutlineInputBorder baseBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: const BorderSide(color: AppColors.border),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: kFontFamily,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: scheme,
    splashFactory: InkSparkle.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.mintLight,
      selectionColor: AppColors.mintBg,
      selectionHandleColor: AppColors.mint,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.mint,
        foregroundColor: AppColors.onAccent,
        disabledBackgroundColor: AppColors.surfaceRaised,
        disabledForegroundColor: AppColors.textFaint,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: AppText.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: AppColors.borderStrong),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: AppText.button,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceStrong,
      contentTextStyle: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 13,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderStrong),
      ),
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: AppColors.surfaceStrong,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.textFaint),
      prefixStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 15,
      ),
      suffixStyle: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: baseBorder,
      enabledBorder: baseBorder,
      focusedBorder: baseBorder.copyWith(
        borderSide: const BorderSide(color: AppColors.mintLight, width: 1.3),
      ),
    ),
  );
}
