import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/local_store.dart';

class DashboardPage extends StatefulWidget {
  final AppUser user;
  final bool online;
  final int refreshTick;
  final ValueChanged<int> onOpenTab;
  final Future<void> Function() onUnauthorized;

  const DashboardPage({
    super.key,
    required this.user,
    required this.online,
    required this.refreshTick,
    required this.onOpenTab,
    required this.onUnauthorized,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final ApiService _api;
  List<Sensor> _sensors = [];
  List<FieldReport> _reports = [];
  DateTime? _lastSync;
  bool _loading = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _api = ApiService(onUnauthorized: widget.onUnauthorized);
    _load();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTick != oldWidget.refreshTick ||
        (widget.online && !oldWidget.online)) {
      _load();
    }
  }

  Future<void> _load() async {
    final cachedSensors = await LocalStore.readSensors();
    final cachedReports = await LocalStore.readReports();
    final savedTime = await LocalStore.readSyncTime();
    if (!mounted) return;
    setState(() {
      _sensors = cachedSensors;
      _reports = cachedReports;
      _lastSync = savedTime;
      _loading = widget.online;
    });
    if (!widget.online) return;

    try {
      final sensors = await _api.getSensors();
      final reports = await _api.getReports();
      await LocalStore.saveSensors(sensors);
      await LocalStore.saveReports(reports);
      await LocalStore.saveSyncTime();
      if (!mounted) return;
      setState(() {
        _sensors = sensors;
        _reports = reports;
        _lastSync = DateTime.now();
        _loading = false;
        _message = null;
      });
    } on ApiFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = error.message;
      });
    }
  }

  String _syncLabel() {
    if (_lastSync == null) return 'Belum pernah disinkronkan';
    final time = _lastSync!;
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return 'Sinkron terakhir $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reportsToShow = widget.user.isAdmin
        ? _reports
        : _reports.where((item) => item.userId == widget.user.id).toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                colors: [
                  colors.primary,
                  Color.lerp(colors.primary, colors.tertiary, .45)!,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -6,
                  bottom: -18,
                  child: Icon(
                    Icons.eco_rounded,
                    size: 104,
                    color: Colors.white.withValues(alpha: .16),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.user.isAdmin
                          ? 'Dashboard admin'
                          : 'Halo, ' + widget.user.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white.withValues(alpha: .88),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Pantau kondisi lahan hari ini.',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            color: Colors.white70, size: 17),
                        const SizedBox(width: 5),
                        Text(
                          'Kabupaten Bandung',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white,
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Sensor',
                  value: _loading ? '—' : _sensors.length.toString(),
                  icon: Icons.sensors_rounded,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: widget.user.isAdmin ? 'Semua laporan' : 'Laporan saya',
                  value: _loading ? '—' : reportsToShow.length.toString(),
                  icon: Icons.assignment_rounded,
                  color: colors.tertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    child: Icon(Icons.sync_rounded,
                        color: colors.onPrimaryContainer),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.online ? 'Koneksi tersambung' : 'Mode Offline',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _syncLabel(),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (_loading)
                    const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    Icon(Icons.check_circle_rounded,
                        color: widget.online ? colors.primary : colors.outline),
                ],
              ),
            ),
          ),
          if (_message != null) ...[
            const SizedBox(height: 10),
            Text(
              _message!,
              style: TextStyle(color: colors.error),
            ),
          ],
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sensor terbaru',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              TextButton(
                onPressed: () => widget.onOpenTab(1),
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          if (_sensors.isEmpty)
            _EmptyPanel(
              icon: Icons.sensors_off_rounded,
              text: _loading
                  ? 'Mengambil data sensor...'
                  : 'Belum ada data sensor tersimpan.',
            )
          else
            ..._sensors.take(3).map(
                  (sensor) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: colors.secondaryContainer,
                        child: Icon(Icons.sensors_rounded,
                            color: colors.onSecondaryContainer),
                      ),
                      title: Text(
                        sensor.namaSensor,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle:
                          Text(sensor.jenisSensor + ' • ' + sensor.lokasiLahan),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => widget.onOpenTab(1),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptyPanel({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Column(
          children: [
            Icon(icon, size: 34, color: colors.outline),
            const SizedBox(height: 10),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
