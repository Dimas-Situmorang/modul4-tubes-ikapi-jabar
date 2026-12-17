import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/local_store.dart';

class SensorPage extends StatefulWidget {
  final AppUser user;
  final bool online;
  final int refreshTick;
  final Future<void> Function() onUnauthorized;

  const SensorPage({
    super.key,
    required this.user,
    required this.online,
    required this.refreshTick,
    required this.onUnauthorized,
  });

  @override
  State<SensorPage> createState() => _SensorPageState();
}

class _SensorPageState extends State<SensorPage> {
  late final ApiService _api;
  final TextEditingController _search = TextEditingController();
  Timer? _searchTimer;
  List<Sensor> _sensors = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = ApiService(onUnauthorized: widget.onUnauthorized);
    _load();
  }

  @override
  void didUpdateWidget(covariant SensorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTick != oldWidget.refreshTick ||
        (widget.online && !oldWidget.online)) {
      _load();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _searchTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final cached = await LocalStore.readSensors();
    if (!mounted) return;
    setState(() {
      _sensors = _filter(cached, _search.text);
      _loading = widget.online;
      _error = null;
    });
    if (!widget.online) return;
    await _fetch(_search.text);
  }

  Future<void> _fetch(String search) async {
    try {
      final result = await _api.getSensors(search: search.trim());
      if (search.trim().isEmpty) {
        await LocalStore.saveSensors(result);
      }
      if (!mounted) return;
      setState(() {
        _sensors = result;
        _loading = false;
        _error = null;
      });
    } on ApiFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  List<Sensor> _filter(List<Sensor> list, String text) {
    final query = text.trim().toLowerCase();
    if (query.isEmpty) return list;
    return list
        .where(
          (item) =>
              item.namaSensor.toLowerCase().contains(query) ||
              item.jenisSensor.toLowerCase().contains(query) ||
              item.lokasiLahan.toLowerCase().contains(query),
        )
        .toList();
  }

  void _searchChanged(String value) {
    final cache = LocalStore.readSensors();
    cache.then((items) {
      if (mounted && !widget.online) {
        setState(() => _sensors = _filter(items, value));
      }
    });
    _searchTimer?.cancel();
    if (widget.online) {
      _searchTimer = Timer(
        const Duration(milliseconds: 450),
        () => _fetch(value),
      );
    }
  }

  void _message(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError
              ? Theme.of(context).colorScheme.error
              : Theme.of(context).colorScheme.primary,
          content: Text(text),
        ),
      );
  }

  Future<void> _openDetails(Sensor sensor) async {
    var shownSensor = sensor;
    if (widget.online) {
      try {
        shownSensor = await _api.getSensor(sensor.id);
      } on ApiFailure catch (error) {
        _message(error.message, isError: true);
      }
    }
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              shownSensor.namaSensor,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 16),
            _DetailLine('Jenis sensor', shownSensor.jenisSensor),
            _DetailLine('Lokasi lahan', shownSensor.lokasiLahan),
            _DetailLine(
              'Ambang batas',
              shownSensor.ambangBatas?.toString() ?? 'Belum diatur',
            ),
            _DetailLine(
              'Deskripsi',
              shownSensor.deskripsi?.isNotEmpty == true
                  ? shownSensor.deskripsi!
                  : 'Tidak ada deskripsi',
            ),
            _DetailLine('Dibuat', shownSensor.createdAt ?? '-'),
          ],
        ),
      ),
    );
  }

  Future<void> _addSensor() async {
    if (!widget.online) {
      _message('Perubahan data sensor hanya dapat dilakukan saat online.',
          isError: true);
      return;
    }
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const SensorFormDialog(),
    );
    if (values == null) return;
    try {
      await _api.addSensor(values);
      await _load();
      _message('Sensor berhasil ditambahkan.');
    } on ApiFailure catch (error) {
      _message(error.message, isError: true);
    }
  }

  Future<void> _editSensor(Sensor sensor) async {
    if (!widget.online) {
      _message('Perubahan data sensor hanya dapat dilakukan saat online.',
          isError: true);
      return;
    }
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => SensorFormDialog(sensor: sensor),
    );
    if (values == null) return;
    try {
      await _api.updateSensor(sensor.id, values);
      await _load();
      _message('Sensor berhasil diperbarui.');
    } on ApiFailure catch (error) {
      _message(error.message, isError: true);
    }
  }

  Future<void> _deleteSensor(Sensor sensor) async {
    if (!widget.online) {
      _message('Perubahan data sensor hanya dapat dilakukan saat online.',
          isError: true);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus sensor?'),
        content: Text('Sensor ' + sensor.namaSensor + ' akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _api.deleteSensor(sensor.id);
      await _load();
      _message('Sensor berhasil dihapus.');
    } on ApiFailure catch (error) {
      _message(error.message, isError: true);
    }
  }

  IconData _sensorIcon(String type) {
    final value = type.toLowerCase();
    if (value.contains('suhu')) return Icons.device_thermostat_rounded;
    if (value.contains('hujan')) return Icons.water_drop_outlined;
    if (value.contains('ph')) return Icons.science_outlined;
    return Icons.grass_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sensor pertanian',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.user.isAdmin
                          ? 'Kelola sensor yang terpasang di lahan.'
                          : 'Data sensor yang dibagikan untuk petani.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              if (widget.user.isAdmin)
                FilledButton.tonalIcon(
                  onPressed: _addSensor,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tambah'),
                ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _search,
            onChanged: _searchChanged,
            decoration: InputDecoration(
              hintText: 'Cari nama, jenis, atau lokasi',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        _searchChanged('');
                        _load();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          if (_error != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _error!,
                style: TextStyle(color: colors.onErrorContainer),
              ),
            ),
          if (_loading && _sensors.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 42),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_sensors.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  children: [
                    Icon(Icons.sensors_off_rounded,
                        size: 38, color: colors.outline),
                    const SizedBox(height: 10),
                    const Text('Data sensor belum tersedia.'),
                  ],
                ),
              ),
            )
          else
            ..._sensors.map(
              (sensor) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _openDetails(sensor),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 23,
                          backgroundColor: colors.primaryContainer,
                          child: Icon(
                            _sensorIcon(sensor.jenisSensor),
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sensor.namaSensor,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(sensor.jenisSensor),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.place_outlined,
                                      size: 16, color: colors.primary),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      sensor.lokasiLahan,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Ambang batas: ' +
                                    (sensor.ambangBatas?.toString() ?? '—'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (widget.user.isAdmin)
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') _editSensor(sensor);
                              if (value == 'delete') _deleteSensor(sensor);
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Ubah'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Hapus'),
                              ),
                            ],
                          )
                        else
                          const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (_loading && _sensors.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;

  const _DetailLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class SensorFormDialog extends StatefulWidget {
  final Sensor? sensor;

  const SensorFormDialog({super.key, this.sensor});

  @override
  State<SensorFormDialog> createState() => _SensorFormDialogState();
}

class _SensorFormDialogState extends State<SensorFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _description;
  late final TextEditingController _threshold;
  late String _type;

  static const _types = [
    'kelembapan tanah',
    'suhu',
    'pH',
    'curah hujan',
  ];

  @override
  void initState() {
    super.initState();
    final sensor = widget.sensor;
    _name = TextEditingController(text: sensor?.namaSensor ?? '');
    _location = TextEditingController(text: sensor?.lokasiLahan ?? '');
    _description = TextEditingController(text: sensor?.deskripsi ?? '');
    _threshold = TextEditingController(
      text: sensor?.ambangBatas?.toString() ?? '',
    );
    _type = _types.contains(sensor?.jenisSensor)
        ? sensor!.jenisSensor
        : _types.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _description.dispose();
    _threshold.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final threshold = _threshold.text.trim().isEmpty
        ? null
        : double.tryParse(_threshold.text.trim());
    Navigator.pop(context, {
      'nama_sensor': _name.text.trim(),
      'jenis_sensor': _type,
      'lokasi_lahan': _location.text.trim(),
      'deskripsi': _description.text.trim(),
      'ambang_batas': threshold,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.sensor == null ? 'Tambah sensor' : 'Ubah sensor'),
      content: SizedBox(
        width: 430,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Nama sensor'),
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Nama sensor wajib diisi'
                          : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _type,
                  decoration: const InputDecoration(labelText: 'Jenis sensor'),
                  items: _types
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _type = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _location,
                  decoration: const InputDecoration(labelText: 'Lokasi lahan'),
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Lokasi lahan wajib diisi'
                          : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _threshold,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Ambang batas (boleh kosong)',
                  ),
                  validator: (value) {
                    if (value != null &&
                        value.trim().isNotEmpty &&
                        double.tryParse(value.trim()) == null) {
                      return 'Ambang batas harus berupa angka';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
