import 'package:flutter/material.dart';
import '../../../core/theme.dart';

DateTime mondayOf(DateTime date) {
  final d = DateTime(date.year, date.month, date.day);
  return d.subtract(Duration(days: d.weekday - 1));
}

String _two(int n) => n.toString().padLeft(2, '0');

String toApiDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

DateTime parseApiDate(String raw) {
  final parts = raw.split('T').first.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

String formatDisplayDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year}';

String formatShortDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}';

String weekdayLabel(int weekday) => switch (weekday) {
      1 => 'Thứ 2',
      2 => 'Thứ 3',
      3 => 'Thứ 4',
      4 => 'Thứ 5',
      5 => 'Thứ 6',
      6 => 'Thứ 7',
      _ => 'Chủ nhật',
    };

String shortTime(String raw) {
  final parts = raw.split(':');
  if (parts.length >= 2) return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
  return raw;
}

String toApiTime(TimeOfDay t) => '${_two(t.hour)}:${_two(t.minute)}:00';

TimeOfDay parseApiTime(String raw) {
  final parts = raw.split(':');
  return TimeOfDay(
    hour: int.tryParse(parts.isNotEmpty ? parts[0] : '8') ?? 8,
    minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
  );
}

bool isTimeOvernight(TimeOfDay start, TimeOfDay end) =>
    end.hour < start.hour || (end.hour == start.hour && end.minute < start.minute);

Color shiftAccentColor(String startTime, bool isOvernight) {
  if (isOvernight) return C.violet;
  final hour = parseApiTime(startTime).hour;
  if (hour < 12) return C.amber;
  if (hour < 18) return C.teal;
  return C.violet;
}

String scheduleStatusLabel(String status) => switch (status) {
      'Scheduled' => 'Đã phân lịch',
      'OnLeave' => 'Nghỉ phép',
      'Cancelled' => 'Đã hủy',
      _ => status,
    };

Color scheduleStatusColor(String status) => switch (status) {
      'Scheduled' => C.teal,
      'OnLeave' => C.amber,
      'Cancelled' => Colors.grey,
      _ => C.navy,
    };

class ShiftModel {
  const ShiftModel({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.isOvernight,
    required this.isActive,
  });

  final int id;
  final String name;
  final String startTime;
  final String endTime;
  final bool isOvernight;
  final bool isActive;

  String get timeRange => '${shortTime(startTime)} – ${shortTime(endTime)}';

  factory ShiftModel.fromJson(Map<String, dynamic> j) => ShiftModel(
        id: j['id'] as int,
        name: j['name'] as String,
        startTime: j['startTime'] as String,
        endTime: j['endTime'] as String,
        isOvernight: j['isOvernight'] as bool? ?? false,
        isActive: j['isActive'] as bool? ?? true,
      );
}

class WorkLocationModel {
  const WorkLocationModel({
    required this.id,
    required this.name,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.isActive,
  });

  final int id;
  final String name;
  final String? address;
  final double latitude;
  final double longitude;
  final int radiusMeters;
  final bool isActive;

  factory WorkLocationModel.fromJson(Map<String, dynamic> j) => WorkLocationModel(
        id: j['id'] as int,
        name: j['name'] as String,
        address: j['address'] as String?,
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        radiusMeters: (j['radiusMeters'] as num).toInt(),
        isActive: j['isActive'] as bool? ?? true,
      );
}

class EmployeeOption {
  const EmployeeOption({
    required this.employeeId,
    required this.employeeCode,
    required this.fullName,
    this.departmentName,
  });

  final int employeeId;
  final String employeeCode;
  final String fullName;
  final String? departmentName;

  String get displayLabel => '$fullName ($employeeCode)';

  factory EmployeeOption.fromJson(Map<String, dynamic> j) => EmployeeOption(
        employeeId: j['employeeId'] as int,
        employeeCode: j['employeeCode'] as String,
        fullName: j['fullName'] as String,
        departmentName: j['departmentName'] as String?,
      );
}

class WorkScheduleModel {
  const WorkScheduleModel({
    required this.id,
    required this.employeeId,
    required this.employeeCode,
    required this.employeeName,
    this.departmentName,
    required this.shiftId,
    required this.shiftName,
    required this.startTime,
    required this.endTime,
    required this.isOvernight,
    required this.workLocationId,
    required this.workLocationName,
    this.workLocationAddress,
    required this.workDate,
    required this.status,
    this.note,
  });

  final int id;
  final int employeeId;
  final String employeeCode;
  final String employeeName;
  final String? departmentName;
  final int shiftId;
  final String shiftName;
  final String startTime;
  final String endTime;
  final bool isOvernight;
  final int workLocationId;
  final String workLocationName;
  final String? workLocationAddress;
  final DateTime workDate;
  final String status;
  final String? note;

  String get timeRange => '${shortTime(startTime)} – ${shortTime(endTime)}';

  factory WorkScheduleModel.fromJson(Map<String, dynamic> j) => WorkScheduleModel(
        id: j['id'] as int,
        employeeId: j['employeeId'] as int,
        employeeCode: j['employeeCode'] as String,
        employeeName: j['employeeName'] as String,
        departmentName: j['departmentName'] as String?,
        shiftId: j['shiftId'] as int,
        shiftName: j['shiftName'] as String,
        startTime: j['startTime'] as String,
        endTime: j['endTime'] as String,
        isOvernight: j['isOvernight'] as bool? ?? false,
        workLocationId: j['workLocationId'] as int,
        workLocationName: j['workLocationName'] as String,
        workLocationAddress: j['workLocationAddress'] as String?,
        workDate: parseApiDate(j['workDate'] as String),
        status: j['status'] as String,
        note: j['note'] as String?,
      );
}

