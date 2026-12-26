import 'package:flutter/foundation.dart';
import '../../../core/api_client.dart';
import '../data/auth_api.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this.client) : api = AuthApi(client) {
    client.onExpired = () {
      user = null;
      notifyListeners();
    };
    _restore();
  }
  final ApiClient client;
  final AuthApi api;
  Map<String, dynamic>? user;
  bool loading = true;

  Future<void> _restore() async {
    try {
      user = await api.me();
    } catch (_) {
      // Phiên cũ không dùng được: về màn hình đăng nhập
    }
    loading = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    user = await api.login(email, password);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } catch (_) {
      // Máy chủ không phản hồi vẫn đăng xuất trên máy
    }
    user = null;
    notifyListeners();
  }
}
