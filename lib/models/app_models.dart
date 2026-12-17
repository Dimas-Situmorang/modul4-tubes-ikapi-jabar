class AppUser {
  final int id;
  final String name;
  final String email;
  final String role;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'petani',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
      };

  bool get isAdmin => role.toLowerCase() == 'admin';
}

class Sensor {
  final int id;
  final String namaSensor;
  final String jenisSensor;
  final String lokasiLahan;
  final String? deskripsi;
  final double? ambangBatas;
  final String? createdAt;

  const Sensor({
    required this.id,
    required this.namaSensor,
    required this.jenisSensor,
    required this.lokasiLahan,
    this.deskripsi,
    this.ambangBatas,
    this.createdAt,
  });

  factory Sensor.fromJson(Map<String, dynamic> json) {
    return Sensor(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      namaSensor: json['nama_sensor']?.toString() ?? '',
      jenisSensor: json['jenis_sensor']?.toString() ?? '',
      lokasiLahan: json['lokasi_lahan']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      ambangBatas: double.tryParse(json['ambang_batas']?.toString() ?? ''),
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama_sensor': namaSensor,
        'jenis_sensor': jenisSensor,
        'lokasi_lahan': lokasiLahan,
        'deskripsi': deskripsi,
        'ambang_batas': ambangBatas,
        'created_at': createdAt,
      };
}

class FieldReport {
  final int id;
  final int userId;
  final int sensorId;
  final String deskripsi;
  final String? fileUrl;
  final String? namaUser;
  final String? namaSensor;
  final String? status;
  final String? createdAt;

  const FieldReport({
    required this.id,
    required this.userId,
    required this.sensorId,
    required this.deskripsi,
    this.fileUrl,
    this.namaUser,
    this.namaSensor,
    this.status,
    this.createdAt,
  });

  factory FieldReport.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : <String, dynamic>{};
    final sensor = json['sensor'] is Map
        ? Map<String, dynamic>.from(json['sensor'] as Map)
        : <String, dynamic>{};

    return FieldReport(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      userId: int.tryParse(json['user_id']?.toString() ?? '') ?? 0,
      sensorId: int.tryParse(json['sensor_id']?.toString() ?? '') ?? 0,
      deskripsi: json['deskripsi_laporan']?.toString() ??
          json['deskripsi']?.toString() ??
          '',
      fileUrl: json['file_url']?.toString() ??
          json['file_bukti_url']?.toString() ??
          json['file_bukti']?.toString(),
      namaUser: user['name']?.toString() ?? json['nama_petani']?.toString(),
      namaSensor:
          sensor['nama_sensor']?.toString() ?? json['nama_sensor']?.toString(),
      status: json['status']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'sensor_id': sensorId,
        'deskripsi_laporan': deskripsi,
        'file_url': fileUrl,
        'nama_petani': namaUser,
        'nama_sensor': namaSensor,
        'status': status,
        'created_at': createdAt,
      };
}
