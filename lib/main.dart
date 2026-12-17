import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'model/store_model.dart';
import 'navigation/app_routes.dart';

void main() => runApp(
  ChangeNotifierProvider(
    create: (_) => IkapiStoreModel(),
    child: const IkapiApp(),
  ),
);

class IkapiApp extends StatelessWidget {
  const IkapiApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'IKAPI Store Jawa Barat',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff673de6)),
      scaffoldBackgroundColor: Colors.white,
    ),
    initialRoute: AppRoutes.beranda,
    routes: AppRoutes.daftarRoute(),
    onGenerateRoute: AppRoutes.bentukRoute,
    onUnknownRoute: AppRoutes.routeTidakDikenal,
  );
}
