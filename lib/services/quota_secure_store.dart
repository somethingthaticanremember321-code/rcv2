import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for monotonic tamper-resistant quota storage backed by
/// Android Keystore / EncryptedSharedPreferences in production and in-memory maps in unit tests.
abstract class QuotaSecureStore {
  Future<int?> readInt(String key);
  Future<void> writeInt(String key, int value);
}

class FlutterSecureStorageQuotaStore implements QuotaSecureStore {
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
  );

  @override
  Future<int?> readInt(String key) async {
    try {
      final raw = await _storage.read(key: key);
      if (raw == null) return null;
      return int.tryParse(raw.trim());
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('QuotaSecureStore read PlatformException: $e');
      return null;
    } catch (e) {
      debugPrint('QuotaSecureStore read error: $e');
      return null;
    }
  }

  @override
  Future<void> writeInt(String key, int value) async {
    try {
      await _storage.write(key: key, value: value.toString());
    } on MissingPluginException {
      // Safe no-op in pure Dart unit tests without Android host channel
    } on PlatformException catch (e) {
      debugPrint('QuotaSecureStore write PlatformException: $e');
    } catch (e) {
      debugPrint('QuotaSecureStore write error: $e');
    }
  }
}

class InMemoryQuotaSecureStore implements QuotaSecureStore {
  final Map<String, int> _data = {};

  @override
  Future<int?> readInt(String key) async => _data[key];

  @override
  Future<void> writeInt(String key, int value) async {
    _data[key] = value;
  }

  void clear() => _data.clear();
}
