import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';
import '../models/app_models.dart';
import '../services/api_service.dart';
import '../services/local_store.dart';

class ReportPage extends StatefulWidget {
  final AppUser user;
  final bool online;
  final int refreshTick;
  final Future<void> Function() onUnauthorized;

  const ReportPage({
    super.key,
    required this.user,
    required this.online,
    required this.refreshTick,
    required this.onUnauthorized,
  });

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  late final ApiService _api;
  List<FieldReport> _reports = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = ApiService(onUnauthorized: widget.onUnauthorized);
    _load();
  }

  @override
  void didUpdateWidget(covariant ReportPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshTick != oldWidget.refreshTick ||
        (widget.online && !oldWidget.online)) {
      _load();
    }
  }

  Future<void> _load() async {
    final cached = await LocalStore.readReports();
    if (!mounted) return;
    setState(() {
      _reports = cached;
      _loading = widget.online;
      _error = null;
    });
    if (!widget.online) return;
    try {
      final reports = await _api.getReports();
      await LocalStore.saveReports(reports);
      await LocalStore.saveSyncTime();
      if (!mounted) return;
      setState(() {
        _reports = reports;
        _loading = false;
      });
    } on ApiFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  void _message(String text, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              isError ? Theme.of(context).colorScheme.error : null,
          content: Text(text),
        ),
      );
  }

  Future<void> _openForm({FieldReport? report}) async {
    if (!widget.online) {
      _message('Perubahan laporan hanya dapat dilakukan saat online.',
          isError: true);
      return;
    }

    var sensors = await LocalStore.readSensors();
    try {
      sensors = await _api.getSensors();
      await LocalStore.saveSensors(sensors);
    } on ApiFailure catch (error) {
      if (sensors.isEmpty) {
        _message(error.message, isError: true);
        return;
      }
    }
    if (sensors.isEmpty) {
      _message('Tambahkan sensor sebelum membuat laporan.', isError: true);
      return;
    }

    final draft = await showDialog<_ReportDraft>(
      context: context,
      builder: (context) => ReportFormDialog(
        sensors: sensors,
        report: report,
      ),
    );
    if (draft == null) return;
    try {
      await _api.sendReport(
        sensorId: draft.sensorId,
        description: draft.description,
        fileBytes: draft.fileBytes,
        fileName: draft.fileName,
        reportId: report?.id,
      );
      await _load();
      _message(report == null ? 'Laporan berhasil dikirim.' : 'Laporan diubah.');
    } on ApiFailure catch (error) {
      _message(error.message, isError: true);
    }
  }

  Future<void> _deleteReport(FieldReport report) async {
    if (!widget.online) {
      _message('Perubahan laporan hanya dapat dilakukan saat online.',
          isError: true);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus laporan?'),
        content: const Text('Laporan yang dipilih akan dihapus.'),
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
      await _api.deleteReport(report.id);
      await _load();
      _message('Laporan berhasil dihapus.');
    } on ApiFailure catch (error) {
      _message(error.message, isError: true);
    }
  }

  Future<void> _openEvidence(FieldReport report) async {
    final path = report.fileUrl;
    if (path == null || path.isEmpty) {
      _message('File bukti tidak tersedia.', isError: true);
      return;
    }
    final uri = path.startsWith('http')
        ? Uri.parse(path)
        : Uri.parse(ApiConfig.baseUrl)
            .replace(path: Uri.parse(ApiConfig.baseUrl).path.replaceFirst('/api', ''))
            .resolve(path);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) _message('File bukti tidak dapat dibuka.', isError: true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final visibleReports = widget.user.isAdmin
        ? _reports
        : _reports.where((item) => item.userId == widget.user.id).toList();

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
                      'Laporan kondisi sensor',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.user.isAdmin
                          ? 'Semua laporan petani'
                          : 'Laporan yang kamu kirim',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              if (!widget.user.isAdmin)
                FilledButton.tonalIcon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Buat'),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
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
          ],
          const SizedBox(height: 14),
          if (_loading && visibleReports.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 42),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (visibleReports.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  children: [
                    Icon(Icons.assignment_outlined,
                        size: 38, color: colors.outline),
                    const SizedBox(height: 10),
                    const Text('Belum ada laporan tersimpan.'),
                    if (!widget.user.isAdmin) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _openForm(),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Kirim laporan'),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            ...visibleReports.map((report) {
              final owner = report.userId == widget.user.id;
              final canEdit = !widget.user.isAdmin && owner;
              final canDelete = widget.user.isAdmin || owner;
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colors.tertiaryContainer,
                            child: Icon(
                              Icons.assignment_rounded,
                              color: colors.onTertiaryContainer,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  report.namaSensor ??
                                      'Sensor ' + report.sensorId.toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                ),
                                if (widget.user.isAdmin)
                                  Text(report.namaUser ?? 'Petani'),
                              ],
                            ),
                          ),
                          if (report.status != null &&
                              report.status!.isNotEmpty)
                            Chip(
                              label: Text(report.status!),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Text(report.deskripsi),
                      if (report.createdAt != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          report.createdAt!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _openEvidence(report),
                            icon: const Icon(Icons.attach_file_rounded),
                            label: const Text('Lihat bukti'),
                          ),
                          if (canEdit)
                            OutlinedButton.icon(
                              onPressed: () => _openForm(report: report),
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Ubah'),
                            ),
                          if (canDelete)
                            TextButton.icon(
                              onPressed: () => _deleteReport(report),
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: const Text('Hapus'),
                              style: TextButton.styleFrom(
                                foregroundColor: colors.error,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          if (_loading && visibleReports.isNotEmpty)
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

class _ReportDraft {
  final int sensorId;
  final String description;
  final Uint8List? fileBytes;
  final String? fileName;

  const _ReportDraft({
    required this.sensorId,
    required this.description,
    this.fileBytes,
    this.fileName,
  });
}

class ReportFormDialog extends StatefulWidget {
  final List<Sensor> sensors;
  final FieldReport? report;

  const ReportFormDialog({
    super.key,
    required this.sensors,
    this.report,
  });

  @override
  State<ReportFormDialog> createState() => _ReportFormDialogState();
}

class _ReportFormDialogState extends State<ReportFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _description;
  int? _sensorId;
  Uint8List? _fileBytes;
  String? _fileName;
  String? _fileError;
  bool _choosingFile = false;

  @override
  void initState() {
    super.initState();
    _sensorId = widget.report?.sensorId ?? widget.sensors.first.id;
    _description = TextEditingController(
      text: widget.report?.deskripsi ?? '',
    );
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() {
      _choosingFile = true;
      _fileError = null;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (file == null) return;
      final extension = file.extension?.toLowerCase() ?? '';
      if (!['jpg', 'jpeg', 'png', 'pdf'].contains(extension)) {
        setState(() => _fileError = 'Format file harus JPG, PNG, atau PDF.');
        return;
      }
      final size = await file.length();
      if (size == null) {
        setState(() => _fileError = 'File tidak dapat dibaca.');
        return;
      }
      if (size > 2 * 1024 * 1024) {
        setState(() => _fileError = 'Ukuran file maksimal 2 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      setState(() {
        _fileBytes = bytes;
        _fileName = file.name;
      });
    } catch (_) {
      setState(() => _fileError = 'File gagal dipilih.');
    } finally {
      if (mounted) setState(() => _choosingFile = false);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (widget.report == null && _fileBytes == null) {
      setState(() => _fileError = 'Pilih file bukti terlebih dahulu.');
      return;
    }
    Navigator.pop(
      context,
      _ReportDraft(
        sensorId: _sensorId!,
        description: _description.text.trim(),
        fileBytes: _fileBytes,
        fileName: _fileName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.report != null;
    return AlertDialog(
      title: Text(isEdit ? 'Ubah laporan' : 'Laporan kondisi sensor'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: _sensorId,
                  decoration: const InputDecoration(labelText: 'Pilih sensor'),
                  items: widget.sensors
                      .map(
                        (sensor) => DropdownMenuItem(
                          value: sensor.id,
                          child: Text(
                            sensor.namaSensor,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _sensorId = value),
                  validator: (value) =>
                      value == null ? 'Pilih sensor terlebih dahulu' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi kondisi',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Deskripsi wajib diisi'
                          : null,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _choosingFile ? null : _pickFile,
                    icon: _choosingFile
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.attach_file_rounded),
                    label: Text(
                      _fileName ??
                          (isEdit ? 'Ganti file bukti (opsional)' : 'Pilih file bukti'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      'JPG, PNG, PDF • maksimal 2 MB',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
                if (_fileError != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        _fileError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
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
          child: Text(isEdit ? 'Simpan perubahan' : 'Kirim laporan'),
        ),
      ],
    );
  }
}
