import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../services/api_service.dart';
import 'dashboard_page.dart';
import 'profile_page.dart';
import 'report_page.dart';
import 'sensor_page.dart';

class AppShell extends StatefulWidget {
  final AppUser user;
  final String token;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final Future<void> Function() onSignedOut;

  const AppShell({
    super.key,
    required this.user,
    required this.token,
    required this.darkMode,
    required this.onThemeChanged,
    required this.onSignedOut,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectionSub;
  bool _online = true;
  int _index = 0;
  int _refreshTick = 0;

  @override
  void initState() {
    super.initState();
    _checkConnection();
    _connectionSub = _connectivity.onConnectivityChanged.listen(_setConnection);
  }

  Future<void> _checkConnection() async {
    final result = await _connectivity.checkConnectivity();
    _setConnection(result);
  }

  void _setConnection(List<ConnectivityResult> values) {
    final next = values.any((value) => value != ConnectivityResult.none);
    if (next && !_online) _refreshTick++;
    if (mounted && next != _online) {
      setState(() => _online = next);
    }
  }

  @override
  void dispose() {
    _connectionSub?.cancel();
    super.dispose();
  }

  Future<void> _logout() async {
    try {
      await ApiService().logout();
    } catch (_) {}
    await widget.onSignedOut();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AgriSense',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(
              'Monitoring Sensor Pertanian Kab. Bandung',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: _online
                  ? colors.primaryContainer
                  : colors.errorContainer,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                Icon(
                  _online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  size: 16,
                  color: _online
                      ? colors.onPrimaryContainer
                      : colors.onErrorContainer,
                ),
                const SizedBox(width: 5),
                Text(
                  _online ? 'Online' : 'Offline',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: _online
                            ? colors.onPrimaryContainer
                            : colors.onErrorContainer,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: widget.darkMode ? 'Mode terang' : 'Mode gelap',
            onPressed: () => widget.onThemeChanged(!widget.darkMode),
            icon: Icon(
              widget.darkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          if (!_online)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              color: colors.errorContainer,
              child: Text(
                'Mode Offline - menampilkan data tersimpan',
                style: TextStyle(
                  color: colors.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                DashboardPage(
                  user: widget.user,
                  online: _online,
                  refreshTick: _refreshTick,
                  onOpenTab: (index) => setState(() => _index = index),
                  onUnauthorized: widget.onSignedOut,
                ),
                SensorPage(
                  user: widget.user,
                  online: _online,
                  refreshTick: _refreshTick,
                  onUnauthorized: widget.onSignedOut,
                ),
                ReportPage(
                  user: widget.user,
                  online: _online,
                  refreshTick: _refreshTick,
                  onUnauthorized: widget.onSignedOut,
                ),
                ProfilePage(
                  user: widget.user,
                  online: _online,
                  onLogout: _logout,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.sensors_outlined),
            selectedIcon: Icon(Icons.sensors_rounded),
            label: 'Sensor',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Laporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
