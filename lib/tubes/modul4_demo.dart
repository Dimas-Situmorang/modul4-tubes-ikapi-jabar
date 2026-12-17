import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../navigation/app_routes.dart';
import 'package:provider/provider.dart';

class Pembacaan {
  const Pembacaan(this.sensor, this.nilai);
  final String sensor;
  final double nilai;
}

class PembacaanModel extends ChangeNotifier {
  final List<Pembacaan> _items = [
    const Pembacaan('Kelembapan', 68),
    const Pembacaan('Suhu', 27),
    const Pembacaan('pH', 6.5),
  ];
  List<Pembacaan> get items => List.unmodifiable(_items);
  void tambah(Pembacaan item) { _items.insert(0, item); notifyListeners(); }
}

class SensorFavoritModel extends ChangeNotifier {
  final Set<String> _items = {};
  Set<String> get items => Set.unmodifiable(_items);
  void toggle(String name) {
    if (!_items.add(name)) _items.remove(name);
    notifyListeners();
  }
}

class TubesDemoApp extends StatelessWidget {
  const TubesDemoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AgriSense', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff27664d))),
    initialRoute: AppRoutes.beranda,
    routes: AppRoutes.daftarRoute(),
    onGenerateRoute: AppRoutes.bentukRoute,
    onUnknownRoute: AppRoutes.routeTidakDikenal,
  );
}

class AgriShell extends StatefulWidget {
  const AgriShell({super.key});
  @override
  State<AgriShell> createState() => _AgriShellState();
}
class _AgriShellState extends State<AgriShell> {
  int index = 0;
  final titles = const ['Ringkasan', 'Sensor', 'Grafik'];
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final wide = box.maxWidth >= 600;
    const pages = [DashboardPage(), SensorPage(), ChartPage()];
    return Scaffold(
      appBar: AppBar(title: Text('AgriSense • ' + titles[index])),
      body: Row(children: [
        if (wide) NavigationRail(selectedIndex: index, labelType: NavigationRailLabelType.all,
          onDestinationSelected: (i) => setState(() => index = i),
          destinations: const [
            NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Ringkasan')),
            NavigationRailDestination(icon: Icon(Icons.sensors_outlined), selectedIcon: Icon(Icons.sensors), label: Text('Sensor')),
            NavigationRailDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: Text('Grafik')),
          ]),
        Expanded(child: IndexedStack(index: index, children: pages)),
      ]),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.catatan),
        child: const Icon(Icons.add)),
      bottomNavigationBar: wide ? null : NavigationBar(
        selectedIndex: index, onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Ringkasan'),
          NavigationDestination(icon: Icon(Icons.sensors_outlined), selectedIcon: Icon(Icons.sensors), label: 'Sensor'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Grafik'),
        ]),
    );
  });
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});
  @override
  Widget build(BuildContext context) {
    final model = context.watch<PembacaanModel>();
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Pantau kondisi lahan', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const Text('Kabupaten Bandung • Pembacaan terbaru'),
      ...model.items.take(3).map((item) => Card(child: ListTile(
        leading: const Icon(Icons.sensors), title: Text(item.sensor), trailing: Text(item.nilai.toString())))),
      Text('Total catatan sensor: ' + model.items.length.toString()),
    ]);
  }
}

class SensorPage extends StatelessWidget {
  const SensorPage({super.key});
  @override
  Widget build(BuildContext context) {
    const names = ['Kelembapan tanah', 'Suhu udara', 'pH tanah'];
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Sensor lahan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      ...names.map((name) {
        final marked = context.watch<SensorFavoritModel>().items.contains(name);
        return Card(child: ListTile(title: Text(name), leading: const Icon(Icons.sensors),
          trailing: IconButton(icon: Icon(marked ? Icons.star : Icons.star_border),
            onPressed: () => context.read<SensorFavoritModel>().toggle(name)),
          onTap: () => Navigator.pushNamed(context, AppRoutes.detailSensor)));
      }),
    ]);
  }
}

class CatatanFormPage extends StatefulWidget {
  const CatatanFormPage({super.key});
  @override
  State<CatatanFormPage> createState() => _CatatanFormPageState();
}
class _CatatanFormPageState extends State<CatatanFormPage> {
  final nilai = TextEditingController();
  String sensor = 'Kelembapan';
  bool setuju = false, loading = false;
  @override
  void dispose() { nilai.dispose(); super.dispose(); }
  Future<void> simpan() async {
    final number = double.tryParse(nilai.text.trim());
    if (number == null || !setuju) return;
    setState(() => loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    context.read<PembacaanModel>().tambah(Pembacaan(sensor, number));
    setState(() => loading = false);
    Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Catatan pembacaan')),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      DropdownButtonFormField<String>(
        initialValue: sensor, decoration: const InputDecoration(labelText: 'Jenis sensor'),
        items: const ['Kelembapan', 'Suhu', 'pH'].map((name) => DropdownMenuItem(value: name, child: Text(name))).toList(),
        onChanged: (value) => setState(() => sensor = value ?? sensor)),
      const SizedBox(height: 12),
      TextField(controller: nilai, keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(labelText: 'Nilai pembacaan', border: OutlineInputBorder())),
      CheckboxListTile(value: setuju, contentPadding: EdgeInsets.zero,
        title: const Text('Saya memastikan nilai sudah sesuai'),
        onChanged: (value) => setState(() => setuju = value ?? false)),
      FilledButton.icon(onPressed: loading ? null : simpan,
        icon: loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_outlined),
        label: Text(loading ? 'Menyimpan...' : 'Simpan pembacaan')),
    ]));
}

class ChartPage extends StatelessWidget {
  const ChartPage({super.key});
  @override
  Widget build(BuildContext context) {
    final values = context.watch<PembacaanModel>().items;
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Ringkasan data sensor', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      SizedBox(height: 280, child: BarChart(BarChartData(
        barGroups: List.generate(values.length, (i) => BarChartGroupData(x: i,
          barRods: [BarChartRodData(toY: values[i].nilai, width: 24, color: const Color(0xff27664d))])),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, meta) {
            final i = v.toInt(); return i < values.length ? Text(values[i].sensor, style: const TextStyle(fontSize: 10)) : const SizedBox.shrink();
          })),
        ),
      ))),
      ...values.map((item) => ListTile(title: Text(item.sensor), trailing: Text(item.nilai.toString()))),
      const Text('Data Provider yang sama tampil di Ringkasan dan Grafik.'),
    ]);
  }
}

class SensorDetailPage extends StatelessWidget {
  const SensorDetailPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Detail sensor')),
    body: const Padding(padding: EdgeInsets.all(20), child: Text('Sensor lapangan AgriSense\\nStatus: Aktif\\nLokasi: Lahan Utara')));
}
class UnknownPage extends StatelessWidget {
  const UnknownPage({super.key, required this.name});
  final String name;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Route tidak ditemukan')),
    body: Center(child: Text('Route ' + name + ' tidak terdaftar.')));
}
