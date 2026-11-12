import 'package:flutter/material.dart';

/// Design token dari desain Figma.
/// Acuan: vault "WarungPandai — Design Spec (Figma)".
class AppColors {
  const AppColors._();

  static const bg = Color(0xFFF5F7F4);
  static const surface = Color(0xFFFFFFFF);

  static const textPrimary = Color(0xFF17231E);
  static const textSecondary = Color(0xFF64706A);

  static const primary = Color(0xFF17694F);
  static const primaryAlt = Color(0xFF2F8A6C);

  static const greenSoft = Color(0xFFE3F1EA);
  static const greenSoft2 = Color(0xFFCFE6DC);
  static const greenSoft3 = Color(0xFFA9D4C1);

  static const neutralSoft = Color(0xFFE3E8E4);
  static const neutralSoft2 = Color(0xFFE9EEEA);

  static const warning = Color(0xFFB45309);
  static const warningBg = Color(0xFFFDF0DC);
  static const warningAccent = Color(0xFFE0A43C);

  static const danger = Color(0xFFB3261E);
  static const dangerAlt = Color(0xFFD9645C);
  static const dangerBg = Color(0xFFFBE6E4);

  /// Warna per label sentimen — sesuai aturan dokumen.
  static Color sentimentColor(String label) {
    switch (label.toLowerCase()) {
      case 'positif':
        return primary;
      case 'netral':
        return warning;
      case 'negatif':
        return danger;
      default:
        return textSecondary;
    }
  }

  static Color sentimentBg(String label) {
    switch (label.toLowerCase()) {
      case 'positif':
        return greenSoft;
      case 'netral':
        return warningBg;
      case 'negatif':
        return dangerBg;
      default:
        return neutralSoft2;
    }
  }
}

/// Tipografi mengikuti skala desain.
/// Catatan: font asli desain adalah Inter. Belum dibundel, jadi untuk
/// sementara memakai font bawaan. Nanti tinggal tambahkan family Inter.
class AppText {
  const AppText._();

  static const hero =
      TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.15);
  static const h1 =
      TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.2);
  static const h2 =
      TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.2);
  static const h3 =
      TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.2);
  static const amountBig =
      TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.05);
  static const amountMid =
      TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.primary);
  static const amountForm =
      TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary);

  static const cardTitle =
      TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const value =
      TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary);
  static const body =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.textPrimary, height: 1.45);
  static const bodySecondary =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.textSecondary, height: 1.45);
  static const listTitle =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const label =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const labelStrong =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const caption =
      TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const button =
      TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.2);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    surface: AppColors.surface,
    error: AppColors.danger,
  );

  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: scheme,
    splashFactory: InkSparkle.splashFactory,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: AppText.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: AppColors.greenSoft3, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: AppText.button,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.primary,
      contentTextStyle: TextStyle(color: Colors.white, fontSize: 13),
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.neutralSoft),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.neutralSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
  );
}
