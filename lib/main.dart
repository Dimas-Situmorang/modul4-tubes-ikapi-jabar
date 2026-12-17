import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'main_original.dart' as original;
import 'tubes/modul4_demo.dart';

Future<void> main() async {
  if (const bool.fromEnvironment('PPBL_DEMO')) {
    runApp(MultiProvider(providers: [
      ChangeNotifierProvider(create: (_) => PembacaanModel()),
      ChangeNotifierProvider(create: (_) => SensorFavoritModel()),
    ], child: const TubesDemoApp()));
  } else {
    await original.main();
  }
}
