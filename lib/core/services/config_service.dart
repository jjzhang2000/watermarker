import 'package:shared_preferences/shared_preferences.dart';

class ConfigService {
  static const String _customFoldersKey = 'custom_folders';
  static const String _defaultFolderKey = 'default_folder';

  Future<List<String>> loadCustomFolders() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_customFoldersKey) ?? [];
  }

  Future<void> saveCustomFolders(List<String> folders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_customFoldersKey, folders);
  }

  Future<String?> getDefaultFolder() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_defaultFolderKey);
  }

  Future<void> saveDefaultFolder(String? folder) async {
    final prefs = await SharedPreferences.getInstance();
    if (folder != null) {
      await prefs.setString(_defaultFolderKey, folder);
    } else {
      await prefs.remove(_defaultFolderKey);
    }
  }
}
