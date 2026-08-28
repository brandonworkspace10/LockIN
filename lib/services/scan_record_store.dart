import '../models.dart';
import 'storage_service.dart';

/// Persisted list of solved scans, most-recent-first.
class ScanRecordStore {
  static const _key = 'scan_records';

  static Future<void> add(StorageService storage, ScanRecord record) async {
    final list = loadAll(storage)..insert(0, record);
    await storage.saveJson(_key, list.map((r) => r.toJson()).toList());
  }

  static List<ScanRecord> loadAll(StorageService storage) {
    return storage.loadJson<List<ScanRecord>>(
          _key,
          (d) => (d as List).map((r) => ScanRecord.fromJson(r as Map<String, dynamic>)).toList(),
        ) ??
        [];
  }

  static List<ScanRecord> loadForClass(StorageService storage, String classTag) =>
      loadAll(storage).where((r) => r.classTag == classTag).toList();
}
