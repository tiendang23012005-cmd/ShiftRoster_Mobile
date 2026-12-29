import '../../../core/api_client.dart';
import 'profile_models.dart';

class ProfileApi {
  ProfileApi(this.client);

  final ApiClient client;

  Future<ProfileModel> getMyProfile() async {
    final response = await client.dio.get(
      '/profiles/me',
    );

    return ProfileModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<ProfileModel> updateMyProfile(
      UpdateProfileRequest request,
      ) async {
    final response = await client.dio.put(
      '/profiles/me',
      data: request.toJson(),
    );

    return ProfileModel.fromJson(
      Map<String, dynamic>.from(
        response.data['profile'] as Map,
      ),
    );
  }

  Future<String> changePassword(
      ChangePasswordRequest request,
      ) async {
    final response = await client.dio.put(
      '/profiles/change-password',
      data: request.toJson(),
    );

    return response.data['message'] as String? ??
        'Đổi mật khẩu thành công.';
  }

  Future<List<EmployeeModel>> getEmployees({
    String? keyword,
  }) async {
    final response = await client.dio.get(
      '/profiles/employees',
      queryParameters: {
        if (keyword != null && keyword.trim().isNotEmpty)
          'keyword': keyword.trim(),
      },
    );

    final items = response.data as List;

    return items
        .map(
          (item) => EmployeeModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();
  }
}
