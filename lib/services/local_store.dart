import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/app_models.dart';

class LocalStore {
  static Database? _database;

  static Future<Database> get _db async {
    if (_database != null) return _database!;

    final folder = await getApplicationDocumentsDirectory();
    final file = p.join(folder.path, 'agrisense_cache.db');
    _database = await openDatabase(
      file,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE sensors (id INTEGER PRIMARY KEY, data TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE reports (id INTEGER PRIMARY KEY, data TEXT NOT NULL)',
        );
      },
    );
    return _database!;
  }

  static Future<void> saveSession(String token, AppUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_token', token);
    await prefs.setString('session_user', jsonEncode(user.toJson()));
  }

  static Future<Map<String, dynamic>?> readSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('session_token');
    final userText = prefs.getString('session_user');
    if (token == null || userText == null) return null;

    return {
      'token': token,
      'user': AppUser.fromJson(
        Map<String, dynamic>.from(jsonDecode(userText) as Map),
      ),
    };
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_token');
    await prefs.remove('session_user');
  }

  static Future<bool> readDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('dark_mode') ?? false;
  }

  static Future<void> saveDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
  }

  static Future<void> saveSensors(List<Sensor> sensors) async {
    await _saveList('sensors', sensors.map((item) => item.toJson()).toList());
  }

  static Future<List<Sensor>> readSensors() async {
    final rows = await _readList('sensors');
    return rows.map(Sensor.fromJson).toList();
  }

  static Future<void> saveReports(List<FieldReport> reports) async {
    await _saveList('reports', reports.map((item) => item.toJson()).toList());
  }

  static Future<List<FieldReport>> readReports() async {
    final rows = await _readList('reports');
    return rows.map(FieldReport.fromJson).toList();
  }

  static Future<void> _saveList(
    String table,
    List<Map<String, dynamic>> rows,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      await prefs.setString('cache_$table', jsonEncode(rows));
      return;
    }

    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(table);
      final batch = txn.batch();
      for (final row in rows) {
        batch.insert(table, {
          'id': int.tryParse(row['id']?.toString() ?? '') ?? 0,
          'data': jsonEncode(row),
        });
      }
      await batch.commit(noResult: true);
    });
  }

  static Future<List<Map<String, dynamic>>> _readList(String table) async {
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      final value = prefs.getString('cache_$table');
      if (value == null) return [];
      final list = jsonDecode(value) as List;
      return list
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }

    final db = await _db;
    final rows = await db.query(table, orderBy: 'id DESC');
    return rows
        .map(
          (row) => Map<String, dynamic>.from(
            jsonDecode(row['data'] as String) as Map,
          ),
        )
        .toList();
  }

  static Future<void> saveSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_sync', DateTime.now().toIso8601String());
  }

  static Future<DateTime?> readSyncTime() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('last_sync');
    if (value == null) return null;
    return DateTime.tryParse(value);
  }
}
