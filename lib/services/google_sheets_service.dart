import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/count_record.dart';
import '../models/cycle_item.dart';

class GSheetException implements Exception {
  final String message;
  const GSheetException(this.message);

  @override
  String toString() => message;
}

class PingResult {
  final String spreadsheetName;
  final int itemCount;
  final String serverTime;

  const PingResult({
    required this.spreadsheetName,
    required this.itemCount,
    required this.serverTime,
  });
}

class SyncSubmitResult {
  final List<String> syncedIds;
  final int insertedCount;
  final int skippedDuplicates;

  const SyncSubmitResult({
    required this.syncedIds,
    required this.insertedCount,
    required this.skippedDuplicates,
  });
}

class GoogleSheetsService {
  static const Duration _timeout = Duration(seconds: 20);
  final http.Client _client;

  GoogleSheetsService({http.Client? client}) : _client = client ?? http.Client();

  Uri _buildUri(String webAppUrl, Map<String, String> params) {
    final trimmed = webAppUrl.trim();
    if (trimmed.isEmpty) {
      throw const GSheetException('Web App URL belum diisi di Settings.');
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null || !parsed.hasScheme || !parsed.hasAuthority) {
      throw const GSheetException('Format Web App URL tidak valid.');
    }
    final merged = Map<String, String>.from(parsed.queryParameters);
    merged.addAll(params);
    return parsed.replace(queryParameters: merged);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    final body = response.body.trim();
    if (body.isEmpty) {
      throw GSheetException(
        'Respons kosong dari server (HTTP ${response.statusCode}).',
      );
    }
    if (body.startsWith('<')) {
      throw const GSheetException(
        'Respons berupa halaman HTML (bukan JSON). Pastikan Deployment Web App di Apps Script diset "Who has access: Anyone".',
      );
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const GSheetException('Format JSON tidak sesuai.');
      }
      if (decoded['ok'] != true) {
        throw GSheetException(
          (decoded['error'] ?? 'Terjadi kesalahan pada Google Apps Script.')
              .toString(),
        );
      }
      return decoded;
    } on GSheetException {
      rethrow;
    } catch (e) {
      throw GSheetException('Gagal parsing respons JSON: $e');
    }
  }

  Future<PingResult> testConnection(String webAppUrl, {String apiKey = ''}) async {
    try {
      final uri = _buildUri(webAppUrl, {
        'action': 'ping',
        if (apiKey.trim().isNotEmpty) 'key': apiKey.trim(),
      });
      final response = await _client.get(uri).timeout(_timeout);
      final data = _decodeResponse(response);
      return PingResult(
        spreadsheetName: (data['spreadsheetName'] ?? 'Google Sheet').toString(),
        itemCount: (data['itemCount'] as num?)?.toInt() ?? 0,
        serverTime: (data['serverTime'] ?? '').toString(),
      );
    } on TimeoutException {
      throw const GSheetException(
        'Koneksi timeout. Periksa sinyal internet atau URL Web App.',
      );
    } on GSheetException {
      rethrow;
    } catch (e) {
      throw GSheetException('Gagal menghubungi Google Sheets: $e');
    }
  }

  Future<List<CycleItem>> fetchMasterItems(
    String webAppUrl, {
    String apiKey = '',
  }) async {
    try {
      final uri = _buildUri(webAppUrl, {
        'action': 'getItems',
        if (apiKey.trim().isNotEmpty) 'key': apiKey.trim(),
      });
      final response = await _client.get(uri).timeout(_timeout);
      final data = _decodeResponse(response);
      final rawItems = data['items'] as List<dynamic>? ?? [];
      return rawItems
          .map((e) => CycleItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } on TimeoutException {
      throw const GSheetException(
        'Timeout saat mengambil data dari Google Sheets.',
      );
    } on GSheetException {
      rethrow;
    } catch (e) {
      throw GSheetException('Gagal mengambil master item: $e');
    }
  }

  Future<SyncSubmitResult> submitCounts(
    String webAppUrl,
    List<CountRecord> records, {
    String apiKey = '',
  }) async {
    if (records.isEmpty) {
      return const SyncSubmitResult(
        syncedIds: [],
        insertedCount: 0,
        skippedDuplicates: 0,
      );
    }

    try {
      final uri = _buildUri(webAppUrl, const {});
      final payload = jsonEncode({
        if (apiKey.trim().isNotEmpty) 'key': apiKey.trim(),
        'action': 'submitCounts',
        'records': records.map((r) => r.toSheetPayload()).toList(),
      });

      var response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'text/plain; charset=utf-8'},
            body: payload,
          )
          .timeout(_timeout);

      // Google Apps Script Web App membalas POST dengan 302 redirect ke
      // script.googleusercontent.com untuk mengambil output JSON via GET.
      if (response.statusCode == 301 ||
          response.statusCode == 302 ||
          response.statusCode == 303 ||
          response.statusCode == 307) {
        final location = response.headers['location'];
        if (location != null && location.isNotEmpty) {
          response = await _client.get(Uri.parse(location)).timeout(_timeout);
        }
      }

      final data = _decodeResponse(response);
      final syncedIds = (data['syncedIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();

      return SyncSubmitResult(
        syncedIds: syncedIds,
        insertedCount: (data['insertedCount'] as num?)?.toInt() ?? 0,
        skippedDuplicates: (data['skippedDuplicates'] as num?)?.toInt() ?? 0,
      );
    } on TimeoutException {
      throw const GSheetException(
        'Timeout saat mengirim data ke Google Sheets. Data tetap aman tersimpan offline.',
      );
    } on GSheetException {
      rethrow;
    } catch (e) {
      throw GSheetException('Gagal sinkronisasi ke Google Sheets: $e');
    }
  }
}
