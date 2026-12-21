import 'package:shared_preferences/shared_preferences.dart';

class PersistedSession {
  const PersistedSession({required this.userId, required this.rememberDevice});

  final int userId;
  final bool rememberDevice;
}

/// Local non-sensitive session pointer storage (`DEC-016`, `AUTH-BR-003`).
/// Never stores plaintext passwords or credential secrets.
class SessionStorage {
  static const String _keyUserId = 'pos_session_user_id';
  static const String _keyRememberDevice = 'pos_session_remember_device';

  Future<PersistedSession?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_keyRememberDevice) ?? false;
    final userId = prefs.getInt(_keyUserId);
    if (!remember || userId == null) {
      return null;
    }
    return PersistedSession(userId: userId, rememberDevice: true);
  }

  Future<void> save({required int userId, required bool rememberDevice}) async {
    final prefs = await SharedPreferences.getInstance();
    if (!rememberDevice) {
      await clear();
      return;
    }
    await prefs.setInt(_keyUserId, userId);
    await prefs.setBool(_keyRememberDevice, true);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyRememberDevice);
  }
}
