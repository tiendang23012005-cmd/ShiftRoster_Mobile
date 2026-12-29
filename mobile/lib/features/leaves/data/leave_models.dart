import '../../schedules/data/schedule_models.dart'
    show parseApiDate, toApiDate, formatDisplayDate;

enum LeaveType {
  annual,
  unpaid;

  String get value {
    switch (this) {
      case LeaveType.annual:
        return 'Annual';
      case LeaveType.unpaid:
        return 'Unpaid';
    }
  }

  String get label {
    switch (this) {
      case LeaveType.annual:
        return 'Nghỉ phép năm';
      case LeaveType.unpaid:
        return 'Nghỉ không lương';
    }
  }

  static LeaveType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'annual':
        return LeaveType.annual;
      case 'unpaid':
        return LeaveType.unpaid;
      default:
        throw FormatException('Loại nghỉ phép không hợp lệ: $value');
    }
  }
}

enum LeaveStatus {
  pending,
  approved,
  rejected,
  cancelled;

  String get value {
    switch (this) {
      case LeaveStatus.pending:
        return 'Pending';
      case LeaveStatus.approved:
        return 'Approved';
      case LeaveStatus.rejected:
        return 'Rejected';
      case LeaveStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get label {
    switch (this) {
      case LeaveStatus.pending:
        return 'Chờ duyệt';
      case LeaveStatus.approved:
        return 'Đã duyệt';
      case LeaveStatus.rejected:
        return 'Từ chối';
      case LeaveStatus.cancelled:
        return 'Đã hủy';
    }
  }

  static LeaveStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'pending':
        return LeaveStatus.pending;
      case 'approved':
        return LeaveStatus.approved;
      case 'rejected':
        return LeaveStatus.rejected;
      case 'cancelled':
        return LeaveStatus.cancelled;
      default:
        throw FormatException('Trạng thái đơn không hợp lệ: $value');
    }
  }
}

class LeaveRequestModel {
  final int id;
  final int employeeId;
  final String employeeCode;
  final String fullName;
  final String? departmentName;
  final String? position;
  final LeaveType leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final int totalDays;
  final String reason;
  final LeaveStatus status;
  final int? reviewedById;
  final String? reviewedByName;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final DateTime? cancelledAt;

  const LeaveRequestModel({
    required this.id,
    required this.employeeId,
    required this.employeeCode,
    required this.fullName,
    this.departmentName,
    this.position,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    required this.reason,
    required this.status,
    this.reviewedById,
    this.reviewedByName,
    this.rejectionReason,
    required this.createdAt,
    this.reviewedAt,
    this.cancelledAt,
  });

  factory LeaveRequestModel.fromJson(Map<String, dynamic> json) {
    return LeaveRequestModel(
      id: (json['id'] as num).toInt(),
      employeeId: (json['employeeId'] as num).toInt(),
      employeeCode: json['employeeCode'] as String,
      fullName: json['fullName'] as String,
      departmentName: json['departmentName'] as String?,
      position: json['position'] as String?,
      leaveType: LeaveType.fromString(
        json['leaveType'] as String,
      ),
      startDate: parseApiDate(json['startDate'] as String),
      endDate: parseApiDate(json['endDate'] as String),
      totalDays: (json['totalDays'] as num).toInt(),
      reason: json['reason'] as String,
      status: LeaveStatus.fromString(
        json['status'] as String,
      ),
      reviewedById: (json['reviewedById'] as num?)?.toInt(),
      reviewedByName: json['reviewedByName'] as String?,
      rejectionReason: json['rejectionReason'] as String?,
      createdAt: DateTime.parse(
        json['createdAt'] as String,
      ).toLocal(),
      reviewedAt: json['reviewedAt'] == null
          ? null
          : DateTime.parse(
        json['reviewedAt'] as String,
      ).toLocal(),
      cancelledAt: json['cancelledAt'] == null
          ? null
          : DateTime.parse(
        json['cancelledAt'] as String,
      ).toLocal(),
    );
  }

  bool get isPending => status == LeaveStatus.pending;

  bool get isApproved => status == LeaveStatus.approved;

  bool get isRejected => status == LeaveStatus.rejected;

  bool get isCancelled => status == LeaveStatus.cancelled;

  bool get isAnnual => leaveType == LeaveType.annual;

  bool get isUnpaid => leaveType == LeaveType.unpaid;

  String get statusLabel => status.label;

  String get leaveTypeLabel => leaveType.label;

  String get startDateText => formatDisplayDate(startDate);

  String get endDateText => formatDisplayDate(endDate);

  String get dateRange {
    if (startDate == endDate) {
      return formatDisplayDate(startDate);
    }

    return '${formatDisplayDate(startDate)} - '
        '${formatDisplayDate(endDate)}';
  }

  String get totalDaysText => '$totalDays ngày';
}

class LeaveBalanceModel {
  final int employeeId;
  final int year;
  final int totalDays;
  final int usedDays;
  final int remainingDays;

  const LeaveBalanceModel({
    required this.employeeId,
    required this.year,
    required this.totalDays,
    required this.usedDays,
    required this.remainingDays,
  });

  factory LeaveBalanceModel.fromJson(Map<String, dynamic> json) {
    return LeaveBalanceModel(
      employeeId: (json['employeeId'] as num).toInt(),
      year: (json['year'] as num).toInt(),
      totalDays: (json['totalDays'] as num).toInt(),
      usedDays: (json['usedDays'] as num).toInt(),
      remainingDays: (json['remainingDays'] as num).toInt(),
    );
  }

  double get usedPercentage {
    if (totalDays <= 0) {
      return 0;
    }

    return (usedDays / totalDays).clamp(0.0, 1.0).toDouble();
  }

  double get remainingPercentage {
    if (totalDays <= 0) {
      return 0;
    }

    return (remainingDays / totalDays).clamp(0.0, 1.0).toDouble();
  }

  bool get hasRemainingDays => remainingDays > 0;

  bool get isExhausted => remainingDays <= 0;
}

class CreateLeaveRequest {
  final LeaveType leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;

  const CreateLeaveRequest({
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    required this.reason,
  });

  int get totalDays {
    final start = DateTime.utc(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    final end = DateTime.utc(
      endDate.year,
      endDate.month,
      endDate.day,
    );

    return end.difference(start).inDays + 1;
  }

  Map<String, dynamic> toJson() {
    return {
      'leaveType': leaveType.value,
      'startDate': toApiDate(startDate),
      'endDate': toApiDate(endDate),
      'reason': reason.trim(),
    };
  }
}

class RejectLeaveRequest {
  final String rejectionReason;

  const RejectLeaveRequest({
    required this.rejectionReason,
  });

  Map<String, dynamic> toJson() {
    return {
      'rejectionReason': rejectionReason.trim(),
    };
  }
}