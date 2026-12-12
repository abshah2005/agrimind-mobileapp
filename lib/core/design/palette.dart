import 'dart:ui';

/// The ONLY file with colour literals. Values are the "AgriMind UI" design system
/// (design canvas: project/ds/agrimind/tokens.json). Widgets never use these directly:
/// they read semantic roles from `context.colors` (AppColors).
abstract final class Palette {
  // Neutrals (zinc)
  static const Color zinc50 = Color(0xFFFAFAFA);
  static const Color zinc100 = Color(0xFFF4F4F5);
  static const Color zinc150 = Color(0xFFF0F0F1);
  static const Color zinc200 = Color(0xFFE4E4E7);
  static const Color zinc300 = Color(0xFFD4D4D8);
  static const Color zinc400 = Color(0xFFA1A1AA);
  static const Color zinc500 = Color(0xFF71717A);
  static const Color zinc550 = Color(0xFF8B8B93);
  static const Color zinc600 = Color(0xFF52525B);
  static const Color zinc700 = Color(0xFF3F3F46);
  static const Color zinc750 = Color(0xFF26262B);
  static const Color zinc800 = Color(0xFF27272A);
  static const Color zinc850 = Color(0xFF1F1F23);
  static const Color zinc875 = Color(0xFF1C1C1F);
  static const Color zinc900 = Color(0xFF18181B);
  static const Color zinc925 = Color(0xFF111113);
  static const Color zinc950 = Color(0xFF09090B);
  static const Color zinc100Dark = Color(0xFFEDEDEF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Brand green
  static const Color green50 = Color(0xFFF0FDF4);
  static const Color green200 = Color(0xFFBBF7D0);
  static const Color green400 = Color(0xFF4ADE80);
  static const Color green500 = Color(0xFF22C55E);
  static const Color green600 = Color(0xFF16A34A);
  static const Color green700 = Color(0xFF15803D);
  static const Color green800 = Color(0xFF166534);
  static const Color green900 = Color(0xFF14532D);
  static const Color green950 = Color(0xFF052E16);
  static const Color mint = Color(0xFF3DD68C);
  static const Color mintLight = Color(0xFF5BE3A1);
  static const Color mintDark = Color(0xFF2FB877);

  // Amber
  static const Color amber50 = Color(0xFFFFFBEB);
  static const Color amber200 = Color(0xFFFDE68A);
  static const Color amber400 = Color(0xFFFBBF24);
  static const Color amber500 = Color(0xFFF59E0B);
  static const Color amber700 = Color(0xFFB45309);

  // Red
  static const Color red50 = Color(0xFFFEF2F2);
  static const Color red200 = Color(0xFFFECACA);
  static const Color red400 = Color(0xFFF87171);
  static const Color red500 = Color(0xFFEF4444);
  static const Color red600 = Color(0xFFDC2626);
  static const Color red700 = Color(0xFFB91C1C);

  // Blue
  static const Color blue50 = Color(0xFFEFF6FF);
  static const Color blue200 = Color(0xFFBFDBFE);
  static const Color blue400 = Color(0xFF60A5FA);
  static const Color blue450 = Color(0xFF4E9BF5);
  static const Color blue500 = Color(0xFF3B82F6);
  static const Color blue600 = Color(0xFF2563EB);
  static const Color blue700 = Color(0xFF1D4ED8);

  // Orange (third chart series)
  static const Color orange400 = Color(0xFFFB923C);
  static const Color orange600 = Color(0xFFEA580C);
}
