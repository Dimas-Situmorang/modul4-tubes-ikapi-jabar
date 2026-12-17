import 'package:flutter/material.dart';

import '../models/book.dart';
import '../pages/app_pages.dart';
import 'kerangka_navigasi.dart';

class AppRoutes {
  static const beranda = '/',
      detail = '/buku/detail',
      checkout = '/checkout',
      about = '/tentang';
  static Map<String, WidgetBuilder> daftarRoute() => {
    beranda: (_) => const KerangkaNavigasi(),
    about: (_) => const InformasiPage(),
  };
  static Route<dynamic>? bentukRoute(RouteSettings settings) {
    if (settings.name == detail && settings.arguments is Book)
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => DetailBukuPage(book: settings.arguments! as Book),
      );
    if (settings.name == checkout && settings.arguments is Book)
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => CheckoutPage(book: settings.arguments! as Book),
      );
    return null;
  }

  static Route<dynamic> routeTidakDikenal(RouteSettings settings) =>
      MaterialPageRoute<void>(
        builder: (_) => RuteTidakDikenal(nama: settings.name ?? ''),
      );
}
