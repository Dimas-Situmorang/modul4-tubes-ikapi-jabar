import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/store_model.dart';
import '../navigation/app_routes.dart';
import '../pages/app_pages.dart';

class KerangkaNavigasi extends StatefulWidget {
  const KerangkaNavigasi({super.key});

  @override
  State<KerangkaNavigasi> createState() => _KerangkaNavigasiState();
}

class _KerangkaNavigasiState extends State<KerangkaNavigasi> {
  int index = 0;
  static const labels = ['Beranda', 'Katalog', 'Pesanan', 'Statistik'];
  static const icons = [
    Icons.home_outlined,
    Icons.grid_view_outlined,
    Icons.receipt_long_outlined,
    Icons.bar_chart_outlined,
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 600;
      final count = context.select<IkapiStoreModel, int>(
        (model) => model.totalOrders,
      );
      const pages = [
        BerandaPage(),
        KatalogPage(),
        PesananPage(),
        StatistikPage(),
      ];
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Row(
            children: [
              Image.asset(
                'assets/ikapi/logo-ikapi-jabar.png',
                width: 96,
                height: 38,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8),
              const Text(
                'Store',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => setState(() => index = 2),
              tooltip: 'Pesanan',
              icon: Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                child: const Icon(Icons.receipt_long_outlined),
              ),
            ),
          ],
        ),
        drawer: NavigationDrawer(
          selectedIndex: index,
          onDestinationSelected: (value) {
            Navigator.pop(context);
            setState(() => index = value);
          },
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(28, 18, 16, 8),
              child: Text(
                'IKAPI Jawa Barat',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ...List.generate(
              4,
              (i) => NavigationDrawerDestination(
                icon: Icon(icons[i]),
                label: Text(labels[i]),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Tentang IKAPI'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, AppRoutes.about);
              },
            ),
          ],
        ),
        body: Row(
          children: [
            if (wide)
              NavigationRail(
                selectedIndex: index,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (value) => setState(() => index = value),
                destinations: List.generate(
                  4,
                  (i) => NavigationRailDestination(
                    icon: Icon(icons[i]),
                    selectedIcon: Icon(icons[i]),
                    label: Text(labels[i]),
                  ),
                ),
              ),
            Expanded(
              child: IndexedStack(index: index, children: pages),
            ),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: index,
                onDestinationSelected: (value) => setState(() => index = value),
                destinations: List.generate(
                  4,
                  (i) => NavigationDestination(
                    icon: Badge(
                      isLabelVisible: i == 2 && count > 0,
                      label: Text('$count'),
                      child: Icon(icons[i]),
                    ),
                    selectedIcon: Icon(icons[i]),
                    label: labels[i],
                  ),
                ),
              ),
      );
    },
  );
}
