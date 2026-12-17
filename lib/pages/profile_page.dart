import 'package:flutter/material.dart';

import '../models/app_models.dart';

class ProfilePage extends StatelessWidget {
  final AppUser user;
  final bool online;
  final VoidCallback onLogout;

  const ProfilePage({
    super.key,
    required this.user,
    required this.online,
    required this.onLogout,
  });

  Future<void> _confirmLogout(BuildContext context) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Sesi lokal akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (answer == true) onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
      children: [
        Text(
          'Profil',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 31,
                  backgroundColor: colors.primaryContainer,
                  child: Text(
                    user.name.isEmpty ? 'A' : user.name[0].toUpperCase(),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(user.email),
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          user.isAdmin ? 'Administrator' : 'Petani',
                          style: TextStyle(
                            color: colors.onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: const Text('Peran akun'),
                subtitle: Text(user.isAdmin
                    ? 'Mengelola sensor dan laporan'
                    : 'Melihat sensor dan mengirim laporan'),
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: Icon(
                  online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                ),
                title: const Text('Status koneksi'),
                subtitle: Text(online ? 'Terhubung' : 'Mode Offline'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        OutlinedButton.icon(
          onPressed: () => _confirmLogout(context),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Keluar'),
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.error,
            minimumSize: const Size.fromHeight(52),
          ),
        ),
      ],
    );
  }
}
