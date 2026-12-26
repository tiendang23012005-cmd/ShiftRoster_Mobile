import '../../../core/api_client.dart';
import 'schedule_models.dart';

class ScheduleApi {
  ScheduleApi(this.client);
  final ApiClient client;

  Future<List<ShiftModel>> getShifts({bool? isActive, int page = 1, int pageSize = 100}) async {
    final r = await client.dio.get('/shifts', queryParameters: {
      if (isActive != null) 'isActive': isActive,
      'page': page,
      'pageSize': pageSize,
    });
    final items = r.data['items'] as List;
    return items.map((e) => ShiftModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<ShiftModel> createShift(Map<String, dynamic> body) async {
    final r = await client.dio.post('/shifts', data: body);
    return ShiftModel.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<ShiftModel> updateShift(int id, Map<String, dynamic> body) async {
    final r = await client.dio.put('/shifts/$id', data: body);
    return ShiftModel.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<void> deleteShift(int id) => client.dio.delete('/shifts/$id');

  Future<List<WorkLocationModel>> getLocations({bool? isActive, int page = 1, int pageSize = 100}) async {
    final r = await client.dio.get('/work-locations', queryParameters: {
      if (isActive != null) 'isActive': isActive,
      'page': page,
      'pageSize': pageSize,
    });
    final items = r.data['items'] as List;
    return items.map((e) => WorkLocationModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<WorkLocationModel> createLocation(Map<String, dynamic> body) async {
    final r = await client.dio.post('/work-locations', data: body);
    return WorkLocationModel.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<WorkLocationModel> updateLocation(int id, Map<String, dynamic> body) async {
    final r = await client.dio.put('/work-locations/$id', data: body);
    return WorkLocationModel.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<void> deleteLocation(int id) => client.dio.delete('/work-locations/$id');

  Future<List<EmployeeOption>> getEmployees({int page = 1, int pageSize = 100}) async {
    final r = await client.dio.get('/schedules/employees', queryParameters: {'page': page, 'pageSize': pageSize});
    final items = r.data['items'] as List;
    return items.map((e) => EmployeeOption.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<List<WorkScheduleModel>> getSchedules({
    DateTime? from,
    DateTime? to,
    int? employeeId,
    int page = 1,
    int pageSize = 100,
  }) async {
    final r = await client.dio.get('/schedules', queryParameters: {
      if (from != null) 'from': toApiDate(from),
      if (to != null) 'to': toApiDate(to),
      if (employeeId != null) 'employeeId': employeeId,
      'page': page,
      'pageSize': pageSize,
    });
    final items = r.data['items'] as List;
    return items.map((e) => WorkScheduleModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<List<WorkScheduleModel>> getMySchedules({required DateTime from, required DateTime to}) async {
    final r = await client.dio.get('/schedules/me', queryParameters: {
      'from': toApiDate(from),
      'to': toApiDate(to),
    });
    final items = r.data as List;
    return items.map((e) => WorkScheduleModel.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<WorkScheduleModel> createSchedule(Map<String, dynamic> body) async {
    final r = await client.dio.post('/schedules', data: body);
    return WorkScheduleModel.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<WorkScheduleModel> updateSchedule(int id, Map<String, dynamic> body) async {
    final r = await client.dio.put('/schedules/$id', data: body);
    return WorkScheduleModel.fromJson(Map<String, dynamic>.from(r.data as Map));
  }

  Future<void> deleteSchedule(int id) => client.dio.delete('/schedules/$id');
}

