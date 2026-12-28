import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/leave_api.dart';
import '../data/leave_models.dart';
import 'leave_detail_screen.dart';

class LeaveManageScreen extends StatefulWidget {
  const LeaveManageScreen({super.key});

  @override
  State<LeaveManageScreen> createState() =>
      _LeaveManageScreenState();
}

class _LeaveManageScreenState extends State<LeaveManageScreen> {
  late final LeaveApi api;

  final searchController = TextEditingController();

  List<LeaveRequestModel> leaves = [];

  LeaveStatus? selectedStatus;

  String keyword = '';
  String? errorMessage;

  bool loading = true;
  bool refreshing = false;
  bool processing = false;

  int? processingId;

  @override
  void initState() {
    super.initState();

    api = LeaveApi(context.read<AuthProvider>().client);

    loadLeaves();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadLeaves() async {
    if (refreshing) return;

    setState(() {
      refreshing = true;
      errorMessage = null;
    });

    try {
      final result = await api.getAllLeaves();

      if (!mounted) return;

      result.sort((a, b) {
        if (a.isPending && !b.isPending) {
          return -1;
        }

        if (!a.isPending && b.isPending) {
          return 1;
        }

        return b.createdAt.compareTo(a.createdAt);
      });

      setState(() {
        leaves = result;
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

  List<LeaveRequestModel> get filteredLeaves {
    final search = keyword.trim().toLowerCase();

    return leaves.where((leave) {
      final matchStatus = selectedStatus == null ||
          leave.status == selectedStatus;

      final matchSearch = search.isEmpty ||
          leave.fullName.toLowerCase().contains(search) ||
          leave.employeeCode.toLowerCase().contains(search);

      return matchStatus && matchSearch;
    }).toList();
  }

  int get pendingCount {
    return leaves.where((e) => e.isPending).length;
  }

  int get approvedCount {
    return leaves.where((e) => e.isApproved).length;
  }

  int get rejectedCount {
    return leaves.where((e) => e.isRejected).length;
  }

  int get cancelledCount {
    return leaves.where((e) => e.isCancelled).length;
  }

  Color statusColor(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.pending:
        return const Color(0xFFB76E00);
      case LeaveStatus.approved:
        return C.teal;
      case LeaveStatus.rejected:
        return const Color(0xFFD32F2F);
      case LeaveStatus.cancelled:
        return Colors.blueGrey;
    }
  }

  IconData statusIcon(LeaveStatus status) {
    switch (status) {
      case LeaveStatus.pending:
        return Icons.access_time_rounded;
      case LeaveStatus.approved:
        return Icons.check_circle_outline_rounded;
      case LeaveStatus.rejected:
        return Icons.cancel_outlined;
      case LeaveStatus.cancelled:
        return Icons.block_rounded;
    }
  }

  void showMessage(
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? const Color(0xFFD32F2F)
            : C.teal,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> openDetail(
      LeaveRequestModel leave,
      ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LeaveDetailScreen(
          leave: leave,
          allowCancel: false,
        ),
      ),
    );

    if (!mounted) return;

    await loadLeaves();
  }

  Future<bool> confirmApprove(
      LeaveRequestModel leave,
      ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: C.teal,
                size: 30,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Xác nhận duyệt đơn',
                  style: TextStyle(
                    color: C.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bạn có chắc chắn muốn phê duyệt đơn này?',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 16),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        leave.fullName,
                        style: const TextStyle(
                          color: C.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        leave.employeeCode,
                        style: const TextStyle(
                          color: Colors.blueGrey,
                        ),
                      ),

                      const Divider(height: 24),

                      Text(
                        leave.leaveTypeLabel,
                        style: const TextStyle(
                          color: C.navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(leave.dateRange),

                      const SizedBox(height: 8),

                      Text(
                        leave.totalDaysText,
                        style: const TextStyle(
                          color: C.teal,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  leave.isAnnual
                      ? 'Hệ thống sẽ trừ ${leave.totalDays} ngày phép '
                      'và cập nhật lịch làm việc.'
                      : 'Đơn nghỉ không lương sẽ không trừ phép năm.',
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Quay lại'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: C.teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Phê duyệt'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<String?> showRejectDialog(
      LeaveRequestModel leave,
      ) async {
    final formKey = GlobalKey<FormState>();

    String reason = '';

    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.cancel_outlined,
                color: Color(0xFFD32F2F),
                size: 30,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Từ chối đơn nghỉ phép',
                  style: TextStyle(
                    color: C.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    leave.fullName,
                    style: const TextStyle(
                      color: C.navy,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    leave.dateRange,
                    style: const TextStyle(
                      color: Colors.blueGrey,
                    ),
                  ),

                  const SizedBox(height: 18),

                  const Text(
                    'Lý do từ chối *',
                    style: TextStyle(
                      color: C.navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 10),

                  TextFormField(
                    maxLines: 4,
                    minLines: 3,
                    maxLength: 500,
                    textCapitalization:
                    TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Nhập lý do từ chối...',
                      filled: true,
                      fillColor: C.bg,
                      border: OutlineInputBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: C.violet,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius:
                        BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null ||
                          value.trim().isEmpty) {
                        return 'Vui lòng nhập lý do từ chối.';
                      }

                      if (value.trim().length > 500) {
                        return 'Không được vượt quá 500 ký tự.';
                      }

                      return null;
                    },
                    onChanged: (value) {
                      reason = value;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Quay lại'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  reason.trim(),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD32F2F),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Từ chối'),
            ),
          ],
        );
      },
    );
  }

  Future<void> approveLeave(
      LeaveRequestModel leave,
      ) async {
    if (processing || refreshing || !leave.isPending) {
      return;
    }

    final confirmed = await confirmApprove(leave);

    if (!confirmed || !mounted) return;

    setState(() {
      processing = true;
      processingId = leave.id;
    });

    try {
      final message = await api.approveLeave(leave.id);

      if (!mounted) return;

      showMessage(message);
    } catch (e) {
      if (!mounted) return;

      showMessage(
        ApiClient.message(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          processing = false;
          processingId = null;
        });

        await loadLeaves();
      }
    }
  }

  Future<void> rejectLeave(
      LeaveRequestModel leave,
      ) async {
    if (processing || refreshing || !leave.isPending) {
      return;
    }

    final reason = await showRejectDialog(leave);

    if (reason == null ||
        reason.trim().isEmpty ||
        !mounted) {
      return;
    }

    setState(() {
      processing = true;
      processingId = leave.id;
    });

    try {
      final message = await api.rejectLeave(
        leave.id,
        reason,
      );

      if (!mounted) return;

      showMessage(message);
    } catch (e) {
      if (!mounted) return;

      showMessage(
        ApiClient.message(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          processing = false;
          processingId = null;
        });

        await loadLeaves();
      }
    }
  }

  Widget buildHeader() {
    final role = context.read<AuthProvider>().user?['role'];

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.15,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  color: C.amber,
                  size: 28,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quản lý nghỉ phép',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      role == 'Admin'
                          ? 'Đơn nghỉ phép của HR'
                          : 'Đơn nghỉ phép của nhân viên',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          const Text(
            'Đơn đang chờ xử lý',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 6),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$pendingCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),

              const SizedBox(width: 8),

              const Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text(
                  'đơn',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          const Divider(
            color: Colors.white24,
            height: 1,
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: buildHeaderItem(
                  'Tổng đơn',
                  leaves.length,
                ),
              ),

              Expanded(
                child: buildHeaderItem(
                  'Đã duyệt',
                  approvedCount,
                ),
              ),

              Expanded(
                child: buildHeaderItem(
                  'Từ chối',
                  rejectedCount,
                ),
              ),

              Expanded(
                child: buildHeaderItem(
                  'Đã hủy',
                  cancelledCount,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildHeaderItem(
      String label,
      int count,
      ) {
    return Column(
      children: [
        Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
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
        hintText: 'Tìm tên hoặc mã nhân viên...',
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
          icon: const Icon(Icons.close_rounded),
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

  Widget buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          buildFilterChip(
            'Tất cả (${leaves.length})',
            null,
          ),
          buildFilterChip(
            'Chờ duyệt ($pendingCount)',
            LeaveStatus.pending,
          ),
          buildFilterChip(
            'Đã duyệt ($approvedCount)',
            LeaveStatus.approved,
          ),
          buildFilterChip(
            'Từ chối ($rejectedCount)',
            LeaveStatus.rejected,
          ),
          buildFilterChip(
            'Đã hủy ($cancelledCount)',
            LeaveStatus.cancelled,
          ),
        ],
      ),
    );
  }

  Widget buildFilterChip(
      String label,
      LeaveStatus? status,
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

  Widget buildStatusBadge(
      LeaveRequestModel leave,
      ) {
    final color = statusColor(leave.status);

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
            statusIcon(leave.status),
            color: color,
            size: 15,
          ),

          const SizedBox(width: 5),

          Text(
            leave.statusLabel,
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

  Widget buildInfoRow(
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

  Widget buildActionButtons(
      LeaveRequestModel leave,
      ) {
    if (processing && processingId == leave.id) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: CircularProgressIndicator(
            color: C.navy,
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: processing || refreshing
                ? null
                : () => rejectLeave(leave),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 46),
              foregroundColor: const Color(0xFFD32F2F),
              side: const BorderSide(
                color: Color(0xFFD32F2F),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
              ),
            ),
            icon: const Icon(
              Icons.close_rounded,
              size: 20,
            ),
            label: const Text(
              'Từ chối',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: ElevatedButton.icon(
            onPressed: processing || refreshing
                ? null
                : () => approveLeave(leave),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 46),
              backgroundColor: C.teal,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
              ),
            ),
            icon: const Icon(
              Icons.check_rounded,
              size: 20,
            ),
            label: const Text(
              'Duyệt đơn',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildLeaveCard(LeaveRequestModel leave) {
    final name = leave.fullName.trim();

    final initial = name.isEmpty
        ? '?'
        : name.characters.first.toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: leave.isPending
              ? C.amber.withValues(alpha: 0.45)
              : const Color(0xFFE6EAF2),
        ),
        boxShadow: [
          BoxShadow(
            color: C.navy.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: C.violet.withValues(
                    alpha: 0.12,
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: C.violet,
                      fontWeight: FontWeight.w800,
                      fontSize: 19,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        leave.fullName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: C.navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        leave.employeeCode,
                        style: const TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 6),

                buildStatusBadge(leave),
              ],
            ),

            const SizedBox(height: 15),

            const Divider(
              height: 1,
              color: Color(0xFFEDF0F6),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: Text(
                    leave.leaveTypeLabel,
                    style: TextStyle(
                      color: leave.isAnnual
                          ? C.teal
                          : C.violet,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: C.bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    leave.totalDaysText,
                    style: const TextStyle(
                      color: C.navy,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            buildInfoRow(
              Icons.business_outlined,
              leave.departmentName ?? 'Chưa có phòng ban',
            ),

            buildInfoRow(
              Icons.calendar_month_outlined,
              leave.dateRange,
            ),

            buildInfoRow(
              Icons.description_outlined,
              leave.reason,
            ),

            if (leave.isRejected &&
                leave.rejectionReason != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Lý do từ chối: ${leave.rejectionReason}',
                  style: const TextStyle(
                    color: Color(0xFFD32F2F),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),

              const SizedBox(height: 8),
            ],

            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: processing
                    ? null
                    : () => openDetail(leave),
                icon: const Icon(
                  Icons.visibility_outlined,
                  size: 18,
                ),
                label: const Text('Xem chi tiết'),
                style: TextButton.styleFrom(
                  foregroundColor: C.violet,
                ),
              ),
            ),

            if (leave.isPending) ...[
              const Divider(
                height: 1,
                color: Color(0xFFEDF0F6),
              ),

              const SizedBox(height: 14),

              buildActionButtons(leave),
            ],
          ],
        ),
      ),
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
        borderRadius: BorderRadius.circular(18),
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
              Icons.assignment_outlined,
              size: 45,
              color: C.violet,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Không tìm thấy đơn nghỉ phép',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: C.navy,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Hiện chưa có đơn hoặc không có kết quả phù hợp.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.blueGrey,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 12),

          TextButton.icon(
            onPressed: () {
              searchController.clear();

              setState(() {
                keyword = '';
                selectedStatus = null;
              });
            },
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('Xóa bộ lọc'),
          ),
        ],
      ),
    );
  }

  Widget buildErrorState() {
    return Container(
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
            size: 48,
          ),

          const SizedBox(height: 12),

          Text(
            errorMessage ?? 'Không thể tải dữ liệu.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: C.navy,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 14),

          OutlinedButton.icon(
            onPressed: refreshing ? null : loadLeaves,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = filteredLeaves;

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Duyệt đơn nghỉ phép',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: refreshing || processing
                ? null
                : loadLeaves,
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
        color: C.navy,
        onRefresh: () async {
          if (!processing) {
            await loadLeaves();
          }
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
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
                          'Danh sách đơn',
                          style: TextStyle(
                            color: C.navy,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),

                      Text(
                        '${items.length} đơn',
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

            return buildLeaveCard(items[index - 1]);
          },
        ),
      ),
    );
  }
}
