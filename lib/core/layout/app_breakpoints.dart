import 'package:flutter/widgets.dart';

/// Satu sumber kebenaran untuk breakpoint layout aplikasi.
///
/// Desktop  : lebar >= 900 px (sidebar tetap + tabel).
/// Tablet   : 600 - 899 px (daftar kartu, navigasi bawah).
/// Mobile   : < 600 px (satu kolom, navigasi bawah).
abstract final class AppBreakpoints {
  static const double desktop = 900;
  static const double tablet = 600;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktop;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tablet;
}
