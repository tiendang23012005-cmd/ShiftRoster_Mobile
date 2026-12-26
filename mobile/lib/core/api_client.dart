import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:5080/api');

class ApiClient {
  ApiClient() {
    dio.interceptors.add(InterceptorsWrapper(onRequest: (o, h) async {
      final token = await storage.read(key: 'access');
      if (token != null) o.headers['Authorization'] = 'Bearer $token';
      h.next(o);
    }, onError: (e, h) async {
      final o = e.requestOptions;
      final isAuth = ['/auth/login', '/auth/register', '/auth/refresh'].contains(o.path);
      if (e.response?.statusCode != 401 || isAuth || o.extra['retried'] == true) return h.next(e);
      final ok = await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
      if (!ok) return h.next(e);
      o.extra['retried'] = true;
      if (o.path == '/auth/logout') o.data = {'refreshToken': await storage.read(key: 'refresh')};
      try {
        h.resolve(await dio.fetch(o));
      } on DioException catch (again) {
        h.next(again);
      }
    }));
  }

  static final _options = BaseOptions(baseUrl: baseUrl, connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 20));
  final dio = Dio(_options);
  final storage = const FlutterSecureStorage();
  Future<bool>? _refreshing;
  void Function()? onExpired;

  Future<void> saveTokens(Map data) async {
    await storage.write(key: 'access', value: data['accessToken']);
    await storage.write(key: 'refresh', value: data['refreshToken']);
  }

  Future<void> clear() async {
    await storage.delete(key: 'access');
    await storage.delete(key: 'refresh');
  }

  Future<bool> _refresh() async {
    try {
      final token = await storage.read(key: 'refresh');
      if (token == null) return false;
      final r = await Dio(_options).post('/auth/refresh', data: {'refreshToken': token});
      await saveTokens(r.data);
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await clear();
        onExpired?.call();
      }
      return false;
    }
  }

  static String message(Object e) {
    if (e is DioException) {
      final d = e.response?.data;
      if (d is Map && d['message'] != null) return d['message'];
      if (d is Map && d['errors'] != null) return 'Dữ liệu chưa hợp lệ, hãy kiểm tra lại.';
      if (e.response == null) return 'Không kết nối được máy chủ. Kiểm tra backend đang chạy.';
      if (e.response?.statusCode == 403) return 'Bạn không có quyền thực hiện.';
    }
    return 'Có lỗi xảy ra, hãy thử lại.';
  }
}
