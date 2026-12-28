String profileRoleLabel(String role) {
  switch (role.toLowerCase()) {
    case 'admin':
      return 'Quản trị viên';

    case 'hr':
      return 'Nhân sự';

    case 'employee':
      return 'Nhân viên';

    default:
      return role;
  }
}

String profileStatusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'active':
      return 'Đang hoạt động';

    case 'pending':
      return 'Chờ duyệt';

    case 'locked':
      return 'Đã khóa';

    default:
      return status;
  }
}

String profileDisplayValue(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Chưa cập nhật';
  }

  return value;
}

class ProfileModel {
  final int userId;
  final int employeeId;
  final String employeeCode;
  final String fullName;
  final String email;
  final String? phone;
  final String? address;
  final String? position;
  final String? departmentName;
  final String role;
  final String status;
  final DateTime createdAt;

  const ProfileModel({
    required this.userId,
    required this.employeeId,
    required this.employeeCode,
    required this.fullName,
    required this.email,
    this.phone,
    this.address,
    this.position,
    this.departmentName,
    required this.role,
    required this.status,
    required this.createdAt,
  });

  factory ProfileModel.fromJson(
      Map<String, dynamic> json,
      ) {
    return ProfileModel(
      userId: (json['userId'] as num).toInt(),
      employeeId: (json['employeeId'] as num).toInt(),
      employeeCode: json['employeeCode'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      position: json['position'] as String?,
      departmentName: json['departmentName'] as String?,
      role: json['role'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(
        json['createdAt'] as String,
      ).toLocal(),
    );
  }

  String get roleLabel => profileRoleLabel(role);

  String get statusLabel => profileStatusLabel(status);

  String get phoneText => profileDisplayValue(phone);

  String get addressText => profileDisplayValue(address);

  String get positionText => profileDisplayValue(position);

  String get departmentText {
    return profileDisplayValue(departmentName);
  }

  bool get isAdmin => role == 'Admin';

  bool get isHR => role == 'HR';

  bool get isEmployee => role == 'Employee';

  bool get isActive => status == 'Active';

  bool get isPending => status == 'Pending';

  bool get isLocked => status == 'Locked';

  String get initials {
    final name = fullName.trim();

    if (name.isEmpty) {
      return '?';
    }

    final parts = name.split(RegExp(r'\s+'));

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'
        .toUpperCase();
  }

  String get formattedCreatedAt {
    final date = createdAt.toLocal();

    String two(int value) {
      return value.toString().padLeft(2, '0');
    }

    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }
}

class UpdateProfileRequest {
  final String? phone;
  final String? address;

  const UpdateProfileRequest({
    this.phone,
    this.address,
  });

  Map<String, dynamic> toJson() {
    return {
      'phone': phone == null || phone!.trim().isEmpty
          ? null
          : phone!.trim(),
      'address': address == null || address!.trim().isEmpty
          ? null
          : address!.trim(),
    };
  }
}

class ChangePasswordRequest {
  final String currentPassword;
  final String newPassword;
  final String confirmPassword;

  const ChangePasswordRequest({
    required this.currentPassword,
    required this.newPassword,
    required this.confirmPassword,
  });

  Map<String, dynamic> toJson() {
    return {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
      'confirmPassword': confirmPassword,
    };
  }
}

class EmployeeModel {
  final int employeeId;
  final int userId;
  final String employeeCode;
  final String fullName;
  final String email;
  final String? phone;
  final String? address;
  final String? position;
  final String? departmentName;
  final String role;
  final String status;

  const EmployeeModel({
    required this.employeeId,
    required this.userId,
    required this.employeeCode,
    required this.fullName,
    required this.email,
    this.phone,
    this.address,
    this.position,
    this.departmentName,
    required this.role,
    required this.status,
  });

  factory EmployeeModel.fromJson(
      Map<String, dynamic> json,
      ) {
    return EmployeeModel(
      employeeId: (json['employeeId'] as num).toInt(),
      userId: (json['userId'] as num).toInt(),
      employeeCode: json['employeeCode'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      position: json['position'] as String?,
      departmentName: json['departmentName'] as String?,
      role: json['role'] as String,
      status: json['status'] as String,
    );
  }

  String get roleLabel => profileRoleLabel(role);

  String get statusLabel => profileStatusLabel(status);

  String get phoneText => profileDisplayValue(phone);

  String get addressText => profileDisplayValue(address);

  String get positionText => profileDisplayValue(position);

  String get departmentText {
    return profileDisplayValue(departmentName);
  }

  bool get isActive => status == 'Active';

  bool get isPending => status == 'Pending';

  bool get isLocked => status == 'Locked';

  String get initials {
    final name = fullName.trim();

    if (name.isEmpty) {
      return '?';
    }

    final parts = name.split(RegExp(r'\s+'));

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'
        .toUpperCase();
  }
}
