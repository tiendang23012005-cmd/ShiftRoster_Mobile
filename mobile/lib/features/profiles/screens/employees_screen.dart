import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/profile_api.dart';
import '../data/profile_models.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() =>
      _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  late final ProfileApi api;

  final searchController = TextEditingController();

  List<EmployeeModel> employees = [];

  String keyword = '';
  String? selectedStatus;
  String? errorMessage;

  bool loading = true;
  bool refreshing = false;

  @override
  void initState() {
    super.initState();

    api = ProfileApi(
      context.read<AuthProvider>().client,
    );

    loadEmployees();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadEmployees() async {
    if (refreshing) return;

    setState(() {
      refreshing = true;
      errorMessage = null;
    });

    try {
      final result = await api.getEmployees();

      if (!mounted) return;

      result.sort(
            (a, b) => a.employeeCode.compareTo(b.employeeCode),
      );

      setState(() {
        employees = result;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = ApiClient.message(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          refreshing = false;
        });
      }
    }
  }

  List<EmployeeModel> get filteredEmployees {
    final search = keyword.trim().toLowerCase();

    return employees.where((employee) {
      final matchStatus = selectedStatus == null ||
          employee.status == selectedStatus;

      final matchSearch = search.isEmpty ||
          employee.fullName.toLowerCase().contains(search) ||
          employee.employeeCode.toLowerCase().contains(search) ||
          employee.email.toLowerCase().contains(search) ||
          (employee.departmentName ?? '')
              .toLowerCase()
              .contains(search);

      return matchStatus && matchSearch;
    }).toList();
  }

  int get activeCount {
    return employees.where((e) => e.isActive).length;
  }

  int get pendingCount {
    return employees.where((e) => e.isPending).length;
  }

  int get lockedCount {
    return employees.where((e) => e.isLocked).length;
  }

  Color getStatusColor(EmployeeModel employee) {
    if (employee.isActive) {
      return C.teal;
    }

    if (employee.isPending) {
      return const Color(0xFFB76E00);
    }

    return const Color(0xFFD32F2F);
  }

  IconData getStatusIcon(EmployeeModel employee) {
    if (employee.isActive) {
      return Icons.check_circle_rounded;
    }

    if (employee.isPending) {
      return Icons.access_time_rounded;
    }

    return Icons.lock_outline_rounded;
  }

  Color getAvatarColor(int id) {
    const colors = [
      C.navy,
      C.teal,
      C.violet,
      Color(0xFF3976B8),
      Color(0xFFB76E00),
    ];

    return colors[id % colors.length];
  }

  void clearFilters() {
    searchController.clear();

    setState(() {
      keyword = '';
      selectedStatus = null;
    });
  }

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            C.navy,
            Color(0xFF33467F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: C.navy.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.groups_rounded,
                  size: 34,
                  color: C.amber,
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tổng số nhân viên',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      '${employees.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Divider(
            color: Colors.white24,
            height: 1,
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: buildStatistic(
                  'Hoạt động',
                  activeCount,
                  const Color(0xFF55D6B5),
                ),
              ),

              Container(
                height: 38,
                width: 1,
                color: Colors.white24,
              ),

              Expanded(
                child: buildStatistic(
                  'Chờ duyệt',
                  pendingCount,
                  C.amber,
                ),
              ),

              Container(
                height: 38,
                width: 1,
                color: Colors.white24,
              ),

              Expanded(
                child: buildStatistic(
                  'Đã khóa',
                  lockedCount,
                  const Color(0xFFFF9292),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildStatistic(
      String label,
      int count,
      Color color,
      ) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            color: color,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget buildSearchField() {
    return TextField(
      controller: searchController,
      onChanged: (value) {
        setState(() {
          keyword = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'Tìm tên, mã nhân viên, email...',
        hintStyle: const TextStyle(
          color: Colors.blueGrey,
          fontSize: 14,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: C.navy,
        ),
        suffixIcon: keyword.isEmpty
            ? null
            : IconButton(
          onPressed: () {
            searchController.clear();

            setState(() {
              keyword = '';
            });
          },
          icon: const Icon(
            Icons.close_rounded,
            color: Colors.blueGrey,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: Color(0xFFE1E5EF),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: C.violet,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget buildFilterChip(
      String label,
      String? status,
      ) {
    final selected = selectedStatus == status;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: C.navy,
        backgroundColor: Colors.white,
        side: BorderSide(
          color: selected
              ? C.navy
              : const Color(0xFFE1E5EF),
        ),
        labelStyle: TextStyle(
          color: selected ? Colors.white : C.navy,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        onSelected: (_) {
          setState(() {
            selectedStatus = status;
          });
        },
      ),
    );
  }

  Widget buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          buildFilterChip(
            'Tất cả (${employees.length})',
            null,
          ),

          buildFilterChip(
            'Hoạt động ($activeCount)',
            'Active',
          ),

          buildFilterChip(
            'Chờ duyệt ($pendingCount)',
            'Pending',
          ),

          buildFilterChip(
            'Đã khóa ($lockedCount)',
            'Locked',
          ),
        ],
      ),
    );
  }

  Widget buildAvatar(
      EmployeeModel employee, {
        double radius = 25,
      }) {
    final color = getAvatarColor(employee.employeeId);

    return CircleAvatar(
      radius: radius,
      backgroundColor: color.withValues(alpha: 0.12),
      child: Text(
        employee.initials,
        style: TextStyle(
          color: color,
          fontSize: radius * 0.65,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget buildStatusBadge(EmployeeModel employee) {
    final color = getStatusColor(employee);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            getStatusIcon(employee),
            color: color,
            size: 15,
          ),

          const SizedBox(width: 5),

          Text(
            employee.statusLabel,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmployeeInfo(
      IconData icon,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 19,
            color: C.violet,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF58657A),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmployeeCard(EmployeeModel employee) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            showEmployeeDetail(employee);
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFE6EAF2),
              ),
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    buildAvatar(employee),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            employee.fullName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: C.navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            employee.employeeCode,
                            style: const TextStyle(
                              color: Colors.blueGrey,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 6),

                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Colors.blueGrey,
                      size: 16,
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                const Divider(
                  height: 1,
                  color: Color(0xFFEDF0F6),
                ),

                const SizedBox(height: 15),

                buildEmployeeInfo(
                  Icons.work_outline_rounded,
                  employee.positionText,
                ),

                buildEmployeeInfo(
                  Icons.business_outlined,
                  employee.departmentText,
                ),

                buildEmployeeInfo(
                  Icons.email_outlined,
                  employee.email,
                ),

                buildEmployeeInfo(
                  Icons.phone_outlined,
                  employee.phoneText,
                ),

                const SizedBox(height: 4),

                Row(
                  children: [
                    Flexible(
                      child: buildStatusBadge(employee),
                    ),

                    const Spacer(),

                    const Text(
                      'Xem chi tiết',
                      style: TextStyle(
                        color: C.violet,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(width: 4),

                    const Icon(
                      Icons.chevron_right_rounded,
                      color: C.violet,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: C.violet.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 21,
              color: C.violet,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  value,
                  style: const TextStyle(
                    color: C.navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> showEmployeeDetail(
      EmployeeModel employee,
      ) async {
    FocusScope.of(context).unfocus();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.45,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                top: false,
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    12,
                    22,
                    24,
                  ),
                  children: [
                    Center(
                      child: Container(
                        width: 45,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.blueGrey.shade200,
                          borderRadius:
                          BorderRadius.circular(10),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Hồ sơ nhân viên',
                            style: TextStyle(
                              color: C.navy,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),

                        IconButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: C.navy,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Center(
                      child: buildAvatar(
                        employee,
                        radius: 43,
                      ),
                    ),

                    const SizedBox(height: 15),

                    Text(
                      employee.fullName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: C.navy,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      employee.employeeCode,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Center(
                      child: buildStatusBadge(employee),
                    ),

                    const SizedBox(height: 22),

                    const Divider(
                      color: Color(0xFFE6EAF2),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Thông tin cá nhân',
                      style: TextStyle(
                        color: C.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 18),

                    buildDetailRow(
                      icon: Icons.badge_outlined,
                      label: 'Mã nhân viên',
                      value: employee.employeeCode,
                    ),

                    buildDetailRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Họ và tên',
                      value: employee.fullName,
                    ),

                    buildDetailRow(
                      icon: Icons.email_outlined,
                      label: 'Email',
                      value: employee.email,
                    ),

                    buildDetailRow(
                      icon: Icons.phone_outlined,
                      label: 'Số điện thoại',
                      value: employee.phoneText,
                    ),

                    buildDetailRow(
                      icon: Icons.location_on_outlined,
                      label: 'Địa chỉ',
                      value: employee.addressText,
                    ),

                    const Divider(
                      color: Color(0xFFE6EAF2),
                    ),

                    const SizedBox(height: 16),

                    const Text(
                      'Thông tin công việc',
                      style: TextStyle(
                        color: C.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 18),

                    buildDetailRow(
                      icon: Icons.business_outlined,
                      label: 'Phòng ban',
                      value: employee.departmentText,
                    ),

                    buildDetailRow(
                      icon: Icons.work_outline_rounded,
                      label: 'Chức vụ',
                      value: employee.positionText,
                    ),

                    buildDetailRow(
                      icon: Icons.manage_accounts_outlined,
                      label: 'Vai trò',
                      value: employee.roleLabel,
                    ),

                    buildDetailRow(
                      icon: Icons.verified_user_outlined,
                      label: 'Trạng thái',
                      value: employee.statusLabel,
                    ),

                    const SizedBox(height: 10),

                    FilledButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: C.navy,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Đóng',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 40,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: C.violet.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_search_rounded,
              color: C.violet,
              size: 48,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Không tìm thấy nhân viên',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: C.navy,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Hãy thử thay đổi từ khóa hoặc bộ lọc.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.blueGrey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 14),

          TextButton.icon(
            onPressed: clearFilters,
            icon: const Icon(
              Icons.filter_alt_off_outlined,
            ),
            label: const Text('Xóa bộ lọc'),
          ),
        ],
      ),
    );
  }

  Widget buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 50,
          ),

          const SizedBox(height: 14),

          Text(
            errorMessage ?? 'Không thể tải danh sách nhân viên.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: C.navy,
              fontSize: 14,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: refreshing ? null : loadEmployees,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = filteredEmployees;

    return Scaffold(
      backgroundColor: C.bg,

      appBar: AppBar(
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Danh sách nhân viên',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: refreshing ? null : loadEmployees,
            icon: const Icon(
              Icons.refresh_rounded,
              color: Colors.white,
            ),
          ),
        ],
      ),

      body: loading
          ? const Center(
        child: CircularProgressIndicator(
          color: C.navy,
        ),
      )
          : RefreshIndicator(
        onRefresh: loadEmployees,
        color: C.navy,
        child: ListView.builder(
          physics:
          const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            16,
            18,
            16,
            30,
          ),
          itemCount: 1 +
              (errorMessage != null || items.isEmpty
                  ? 1
                  : items.length),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  buildHeader(),

                  const SizedBox(height: 18),

                  buildSearchField(),

                  const SizedBox(height: 14),

                  buildFilters(),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Nhân viên',
                          style: TextStyle(
                            color: C.navy,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),

                      Text(
                        '${items.length} nhân viên',
                        style: const TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),
                ],
              );
            }

            if (errorMessage != null) {
              return buildErrorState();
            }

            if (items.isEmpty) {
              return buildEmptyState();
            }

            return buildEmployeeCard(
              items[index - 1],
            );
          },
        ),
      ),
    );
  }
}
