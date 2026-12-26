import '../../../core/api_client.dart';

class AuthApi {
  AuthApi(this.client);
  final ApiClient client;

  Future<Map<String, dynamic>> login(String email, String password) async {
    final r = await client.dio.post('/auth/login', data: {'email': email, 'password': password});
    await client.saveTokens(r.data);
    return r.data['user'];
  }

  Future<void> register(Map<String, String?> body) => client.dio.post('/auth/register', data: body);

  Future<Map<String, dynamic>?> me() async {
    if (await client.storage.read(key: 'refresh') == null) return null;
    return (await client.dio.get('/auth/me')).data;
  }

  Future<void> logout() async {
    try {
      await client.dio.post('/auth/logout', data: {'refreshToken': await client.storage.read(key: 'refresh')});
    } finally {
      await client.clear();
    }
  }
}
