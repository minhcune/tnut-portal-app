import 'package:material_ui/material_ui.dart';

const Color tnutBlue = Color(0xFF0B4F9C);
const Color tnutNavy = Color(0xFF103A6B);
const Color appBackground = Color(0xFFF4F7FB);

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: tnutBlue,
    brightness: Brightness.light,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: appBackground,
    visualDensity: VisualDensity.standard,
  );
}

/// Màu gắn với từng môn học để dễ phân biệt trên thời khóa biểu.
const List<Color> coursePalette = [
  Color(0xFF1D4ED8),
  Color(0xFF0F766E),
  Color(0xFFB45309),
  Color(0xFFBE123C),
  Color(0xFF6D28D9),
  Color(0xFF0369A1),
  Color(0xFF15803D),
  Color(0xFFC2410C),
];

Color courseColor(String maMon) {
  if (maMon.isEmpty) return coursePalette.first;
  var hash = 0;
  for (final c in maMon.codeUnits) {
    hash = (hash * 31 + c) & 0x7fffffff;
  }
  return coursePalette[hash % coursePalette.length];
}

Color conductRatingColor(String xepLoai) {
  final s = xepLoai.toLowerCase();
  if (s.contains('xuất sắc') || s.contains('xuat sac')) return const Color(0xFFB91C1C);
  if (s.contains('tốt') || s.contains('tot')) return const Color(0xFF15803D);
  if (s.contains('khá') || s.contains('kha')) return const Color(0xFF1D4ED8);
  if (s.contains('trung bình') || s.contains('trung binh')) return const Color(0xFFB45309);
  if (s.contains('yếu') || s.contains('yeu') || s.contains('kém') || s.contains('kem')) {
    return const Color(0xFF6B7280);
  }
  return tnutBlue;
}
