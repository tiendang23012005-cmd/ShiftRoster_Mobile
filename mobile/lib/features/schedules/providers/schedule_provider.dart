import 'package:flutter/foundation.dart';
import '../../../core/api_client.dart';
import '../data/schedule_api.dart';
import '../data/schedule_models.dart';

class ScheduleProvider extends ChangeNotifier {
  ScheduleProvider(ApiClient client) : api = ScheduleApi(client);

  final ScheduleApi api;
  bool _disposed = false;

  DateTime weekStart = mondayOf(DateTime.now());
  DateTime get weekEnd => weekStart.add(const Duration(days: 6));

  // Lịch cá nhân (Employee / HR / Admin)
  List<WorkScheduleModel> mySchedules = [];
  bool myLoading = false;
  String? myError;

  // Dữ liệu quản lý (HR / Admin)
  List<WorkScheduleModel> schedules = [];
  List<ShiftModel> shifts = [];
  List<WorkLocationModel> locations = [];
  List<EmployeeOption> employees = [];
  int? filterEmployeeId;
  bool manageLoading = false;
  String? manageError;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // --- Lịch cá nhân ---
  Future<void> loadMyWeek([DateTime? targetMonday]) async {
    if (targetMonday != null) weekStart = mondayOf(targetMonday);
    myLoading = true;
    myError = null;
    _notify();
    try {
      mySchedules = await api.getMySchedules(from: weekStart, to: weekEnd);
    } catch (e) {
      myError = ApiClient.message(e);
    }
    myLoading = false;
    _notify();
  }

  Future<void> prevMyWeek() => loadMyWeek(weekStart.subtract(const Duration(days: 7)));
  Future<void> nextMyWeek() => loadMyWeek(weekStart.add(const Duration(days: 7)));
  Future<void> currentMyWeek() => loadMyWeek(mondayOf(DateTime.now()));

  // --- Quản lý HR / Admin ---
  Future<void> loadManageAll() async {
    manageLoading = true;
    manageError = null;
    _notify();
    try {
      final results = await Future.wait([
        api.getShifts(),
        api.getLocations(),
        api.getEmployees(),
        api.getSchedules(from: weekStart, to: weekEnd, employeeId: filterEmployeeId),
      ]);
      shifts = results[0] as List<ShiftModel>;
      locations = results[1] as List<WorkLocationModel>;
      employees = results[2] as List<EmployeeOption>;
      schedules = results[3] as List<WorkScheduleModel>;
    } catch (e) {
      manageError = ApiClient.message(e);
    }
    manageLoading = false;
    _notify();
  }

  Future<void> loadManageSchedules() async {
    manageLoading = true;
    manageError = null;
    _notify();
    try {
      schedules = await api.getSchedules(from: weekStart, to: weekEnd, employeeId: filterEmployeeId);
    } catch (e) {
      manageError = ApiClient.message(e);
    }
    manageLoading = false;
    _notify();
  }

  Future<void> setManageWeek(DateTime targetMonday) {
    weekStart = mondayOf(targetMonday);
    return loadManageSchedules();
  }

  Future<void> prevManageWeek() => setManageWeek(weekStart.subtract(const Duration(days: 7)));
  Future<void> nextManageWeek() => setManageWeek(weekStart.add(const Duration(days: 7)));
  Future<void> currentManageWeek() => setManageWeek(mondayOf(DateTime.now()));

  Future<void> setFilterEmployee(int? employeeId) {
    filterEmployeeId = employeeId;
    return loadManageSchedules();
  }

  // --- CRUD Ca làm ---
  Future<void> createShift(Map<String, dynamic> body) async {
    await api.createShift(body);
    shifts = await api.getShifts();
    _notify();
  }

  Future<void> updateShift(int id, Map<String, dynamic> body) async {
    await api.updateShift(id, body);
    shifts = await api.getShifts();
    schedules = await api.getSchedules(from: weekStart, to: weekEnd, employeeId: filterEmployeeId);
    _notify();
  }

  Future<void> deleteShift(int id) async {
    await api.deleteShift(id);
    shifts = await api.getShifts();
    _notify();
  }

  // --- CRUD Địa điểm ---
  Future<void> createLocation(Map<String, dynamic> body) async {
    await api.createLocation(body);
    locations = await api.getLocations();
    _notify();
  }

  Future<void> updateLocation(int id, Map<String, dynamic> body) async {
    await api.updateLocation(id, body);
    locations = await api.getLocations();
    schedules = await api.getSchedules(from: weekStart, to: weekEnd, employeeId: filterEmployeeId);
    _notify();
  }

  Future<void> deleteLocation(int id) async {
    await api.deleteLocation(id);
    locations = await api.getLocations();
    _notify();
  }

  // --- CRUD Phân lịch ---
  Future<void> createSchedule(Map<String, dynamic> body) async {
    await api.createSchedule(body);
    schedules = await api.getSchedules(from: weekStart, to: weekEnd, employeeId: filterEmployeeId);
    _notify();
  }

  Future<void> updateSchedule(int id, Map<String, dynamic> body) async {
    await api.updateSchedule(id, body);
    schedules = await api.getSchedules(from: weekStart, to: weekEnd, employeeId: filterEmployeeId);
    _notify();
  }

  Future<void> deleteSchedule(int id) async {
    await api.deleteSchedule(id);
    schedules = await api.getSchedules(from: weekStart, to: weekEnd, employeeId: filterEmployeeId);
    _notify();
  }
}

