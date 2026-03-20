import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Tipografia do design Minha Rotina Kids (fonte arredondada, hierarquia clara).
class AppTextStyles {
  AppTextStyles._();

  static TextStyle get _base => GoogleFonts.nunito(color: AppColors.textPrimary);

  static TextStyle get logoMinha => _base.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: AppColors.blueLight,
      );

  static TextStyle get logoRotina => _base.copyWith(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        color: AppColors.greenPastel,
      );

  static TextStyle get logoKids => _base.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: AppColors.yellow,
      );

  static TextStyle get screenTitle => _base.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: AppColors.blueDark,
      );

  static TextStyle get screenTitleCursive => _base.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.blueAccent,
      );

  static TextStyle get sectionTitle => _base.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.blueDark,
      );

  static TextStyle get cardTitle => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      );

  /// Títulos dos cards de navegação da home — fonte mais moderna (Outfit), visual atual.
  static TextStyle get navCardTitle => GoogleFonts.outfit(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        letterSpacing: -0.3,
        height: 1.25,
      );

  static TextStyle get body => _base.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.normal,
        color: AppColors.textPrimary,
      );

  static TextStyle get bodySecondary => _base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: AppColors.textSecondary,
      );

  static TextStyle get greeting => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.brownOrangeHint,
      );

  static TextStyle get caption => _base.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.normal,
        color: AppColors.textHint,
      );

  static TextStyle get hint => _base.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.normal,
        color: AppColors.textPlaceholder,
        fontStyle: FontStyle.italic,
      );

  static TextStyle get label => _base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.blueDark,
      );

  static TextStyle get timeAlert => _base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: AppColors.orange,
      );

  static TextStyle get points => _base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: AppColors.yellow,
      );

  static TextStyle get quote => _base.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      );

  static TextStyle get quoteRef => _base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: AppColors.brownOrangeHint,
      );

  static TextStyle get button => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      );

  static TextStyle get buttonSecondary => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: AppColors.blueDark,
      );
}
