import 'package:shared_preferences/shared_preferences.dart';

class ConfigService {
  static const String _customFoldersKey = 'custom_folders';

  Future<List<String>> loadCustomFolders() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_customFoldersKey) ?? [];
  }

  Future<void> saveCustomFolders(List<String> folders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_customFoldersKey, folders);
  }
}
