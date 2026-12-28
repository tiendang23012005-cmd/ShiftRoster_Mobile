import '../../../core/api_client.dart';
import 'leave_models.dart';

class LeaveApi {
  LeaveApi(this.client);

  final ApiClient client;

  Future<List<LeaveRequestModel>> getMyLeaves() async {
    final response = await client.dio.get(
      '/leaves/me',
    );

    final items = response.data as List;

    return items
        .map(
          (item) => LeaveRequestModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();
  }

  Future<LeaveBalanceModel> getBalance({
    int? year,
  }) async {
    final response = await client.dio.get(
      '/leaves/balance',
      queryParameters: {
        if (year != null) 'year': year,
      },
    );

    return LeaveBalanceModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<List<LeaveRequestModel>> getAllLeaves({
    LeaveStatus? status,
  }) async {
    final response = await client.dio.get(
      '/leaves',
      queryParameters: {
        if (status != null) 'status': status.value,
      },
    );

    final items = response.data as List;

    return items
        .map(
          (item) => LeaveRequestModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();
  }

  Future<LeaveRequestModel> getLeaveById(int id) async {
    final response = await client.dio.get(
      '/leaves/$id',
    );

    return LeaveRequestModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<Map<String, dynamic>> createLeave(
      CreateLeaveRequest request,
      ) async {
    final response = await client.dio.post(
      '/leaves',
      data: request.toJson(),
    );

    return Map<String, dynamic>.from(
      response.data as Map,
    );
  }

  Future<String> cancelLeave(int id) async {
    final response = await client.dio.put(
      '/leaves/$id/cancel',
    );

    return response.data['message'] as String? ??
        'Hủy đơn nghỉ phép thành công.';
  }

  Future<String> approveLeave(int id) async {
    final response = await client.dio.put(
      '/leaves/$id/approve',
    );

    return response.data['message'] as String? ??
        'Duyệt đơn nghỉ phép thành công.';
  }

  Future<String> rejectLeave(
      int id,
      String rejectionReason,
      ) async {
    final request = RejectLeaveRequest(
      rejectionReason: rejectionReason,
    );

    final response = await client.dio.put(
      '/leaves/$id/reject',
      data: request.toJson(),
    );

    return response.data['message'] as String? ??
        'Từ chối đơn nghỉ phép thành công.';
  }
}