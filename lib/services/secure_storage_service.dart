import 'package:shared_preferences/shared_preferences.dart';

class SecureStorageService {
  static final SecureStorageService _instance =
      SecureStorageService._internal();
  SharedPreferences? _storage;

  static const String _apiKeyKey = 'gemini_api_key';

  SecureStorageService._internal();

  factory SecureStorageService() {
    return _instance;
  }

  Future<void> _ensureInitialized() async {
    _storage ??= await SharedPreferences.getInstance();
  }

  Future<void> saveApiKey(String apiKey) async {
    await _ensureInitialized();
    await _storage!.setString(_apiKeyKey, apiKey);
  }

  Future<String?> getApiKey() async {
    await _ensureInitialized();
    return _storage!.getString(_apiKeyKey);
  }

  Future<void> deleteApiKey() async {
    await _ensureInitialized();
    await _storage!.remove(_apiKeyKey);
  }

  Future<bool> hasApiKey() async {
    await _ensureInitialized();
    final key = _storage!.getString(_apiKeyKey);
    return key != null && key.isNotEmpty;
  }
}
