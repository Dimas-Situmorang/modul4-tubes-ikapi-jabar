import 'package:flutter/material.dart';
import '../tubes/modul4_demo.dart';
class AppRoutes {
  static const beranda = '/';
  static const catatan = '/catatan';
  static const detailSensor = '/sensor/detail';
  static Map<String, WidgetBuilder> daftarRoute() => {
    beranda: (_) => const AgriShell(),
    catatan: (_) => const CatatanFormPage(),
    detailSensor: (_) => const SensorDetailPage(),
  };
  static Route<dynamic>? bentukRoute(RouteSettings settings) => null;
  static Route<dynamic> routeTidakDikenal(RouteSettings settings) =>
      MaterialPageRoute<void>(builder: (_) => UnknownPage(name: settings.name ?? ''));
}
