import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/leave_api.dart';
import '../data/leave_models.dart';

class LeaveDetailScreen extends StatefulWidget {
  const LeaveDetailScreen({
    super.key,
    required this.leave,
    this.allowCancel = true,
  });

  final LeaveRequestModel leave;
  final bool allowCancel;

  @override
  State<LeaveDetailScreen> createState() =>
      _LeaveDetailScreenState();
}

class _LeaveDetailScreenState extends State<LeaveDetailScreen> {
  late final LeaveApi api;
  late LeaveRequestModel leave;

  bool loading = true;
  bool cancelling = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    api = LeaveApi(context.read<AuthProvider>().client);
    leave = widget.leave;

    loadDetail();
  }

  Future<void> loadDetail() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final result = await api.getLeaveById(widget.leave.id);

      if (!mounted) return;

      setState(() {
        leave = result;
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
        });
      }
    }
  }

  Color get statusColor {
    switch (leave.status) {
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

  IconData get statusIcon {
    switch (leave.status) {
      case LeaveStatus.pending:
        return Icons.access_time_rounded;
      case LeaveStatus.approved:
        return Icons.check_circle_rounded;
      case LeaveStatus.rejected:
        return Icons.cancel_rounded;
      case LeaveStatus.cancelled:
        return Icons.block_rounded;
    }
  }

  String get statusDescription {
    switch (leave.status) {
      case LeaveStatus.pending:
        return 'Đơn nghỉ phép đang chờ phê duyệt.';
      case LeaveStatus.approved:
        return 'Đơn nghỉ phép đã được phê duyệt.';
      case LeaveStatus.rejected:
        return 'Đơn nghỉ phép đã bị từ chối.';
      case LeaveStatus.cancelled:
        return 'Đơn nghỉ phép đã được hủy.';
    }
  }

  String formatDateTime(DateTime? date) {
    if (date == null) return 'Chưa có';

    final local = date.toLocal();

    String two(int value) {
      return value.toString().padLeft(2, '0');
    }

    return '${two(local.day)}/${two(local.month)}/${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  String displayValue(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Chưa cập nhật';
    }

    return value;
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        duration: const Duration(seconds: 3),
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

  Future<bool> confirmCancel() async {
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
                Icons.warning_amber_rounded,
                color: Colors.redAccent,
                size: 30,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Xác nhận hủy đơn',
                  style: TextStyle(
                    color: C.navy,
                    fontSize: 19,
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
                  'Bạn có chắc chắn muốn hủy đơn nghỉ phép này?',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        leave.leaveTypeLabel,
                        style: const TextStyle(
                          color: C.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        leave.dateRange,
                        style: const TextStyle(
                          color: Colors.blueGrey,
                        ),
                      ),
                      const SizedBox(height: 6),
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
                const Text(
                  'Sau khi hủy, bạn cần tạo đơn mới nếu muốn đăng ký nghỉ lại.',
                  style: TextStyle(
                    color: Colors.redAccent,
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
                backgroundColor: const Color(0xFFD32F2F),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Hủy đơn'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> cancelLeave() async {
    if (cancelling || loading) return;

    if (!widget.allowCancel || !leave.isPending) {
      showMessage(
        'Chỉ được hủy đơn đang chờ duyệt.',
        isError: true,
      );

      return;
    }

    final confirmed = await confirmCancel();

    if (!confirmed || !mounted) return;

    setState(() {
      cancelling = true;
    });

    try {
      final message = await api.cancelLeave(leave.id);

      if (!mounted) return;

      showMessage(message);

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      showMessage(
        ApiClient.message(e),
        isError: true,
      );

      await loadDetail();
    } finally {
      if (mounted) {
        setState(() {
          cancelling = false;
        });
      }
    }
  }

  Widget buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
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
          Container(
            width: 70,
            height: 70,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(
              statusIcon,
              size: 42,
              color: statusColor,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            leave.statusLabel,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            statusDescription,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Mã đơn #${leave.id}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE6EAF2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: C.violet.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: C.violet,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: C.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(
            height: 1,
            color: Color(0xFFEDF0F6),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget buildInfoRow({
    required String label,
    required String value,
    required IconData icon,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: Colors.blueGrey,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.blueGrey,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? C.navy,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmployeeCard() {
    return buildSection(
      title: 'Thông tin nhân viên',
      icon: Icons.person_outline_rounded,
      children: [
        buildInfoRow(
          label: 'Mã nhân viên',
          value: leave.employeeCode,
          icon: Icons.badge_outlined,
        ),
        buildInfoRow(
          label: 'Họ và tên',
          value: leave.fullName,
          icon: Icons.person_outline,
        ),
        buildInfoRow(
          label: 'Phòng ban',
          value: displayValue(leave.departmentName),
          icon: Icons.business_outlined,
        ),
        buildInfoRow(
          label: 'Chức vụ',
          value: displayValue(leave.position),
          icon: Icons.work_outline_rounded,
        ),
      ],
    );
  }

  Widget buildLeaveCard() {
    return buildSection(
      title: 'Thông tin nghỉ phép',
      icon: Icons.calendar_month_outlined,
      children: [
        buildInfoRow(
          label: 'Loại nghỉ',
          value: leave.leaveTypeLabel,
          icon: Icons.category_outlined,
          valueColor: leave.isAnnual ? C.teal : C.violet,
        ),
        buildInfoRow(
          label: 'Ngày bắt đầu',
          value: leave.startDateText,
          icon: Icons.event_outlined,
        ),
        buildInfoRow(
          label: 'Ngày kết thúc',
          value: leave.endDateText,
          icon: Icons.event_available_outlined,
        ),
        buildInfoRow(
          label: 'Tổng ngày nghỉ',
          value: leave.totalDaysText,
          icon: Icons.date_range_rounded,
          valueColor: C.teal,
        ),
        buildInfoRow(
          label: 'Trừ phép năm',
          value: leave.isUnpaid
              ? 'Không'
              : leave.isApproved
              ? '${leave.totalDays} ngày'
              : leave.isPending
              ? 'Dự kiến ${leave.totalDays} ngày'
              : '0 ngày',
          icon: Icons.beach_access_outlined,
          valueColor: C.violet,
        ),
        const Text(
          'Lý do nghỉ phép',
          style: TextStyle(
            color: C.navy,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: C.bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            leave.reason,
            style: const TextStyle(
              color: Color(0xFF58657A),
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }

  Widget buildProcessingCard() {
    return buildSection(
      title: 'Thông tin xử lý',
      icon: Icons.history_rounded,
      children: [
        buildInfoRow(
          label: 'Ngày tạo đơn',
          value: formatDateTime(leave.createdAt),
          icon: Icons.schedule_rounded,
        ),
        buildInfoRow(
          label: 'Trạng thái',
          value: leave.statusLabel,
          icon: statusIcon,
          valueColor: statusColor,
        ),

        if (leave.isApproved || leave.isRejected) ...[
          buildInfoRow(
            label: 'Người xử lý',
            value: displayValue(leave.reviewedByName),
            icon: Icons.person_pin_outlined,
          ),
          buildInfoRow(
            label: 'Ngày xử lý',
            value: formatDateTime(leave.reviewedAt),
            icon: Icons.event_available_rounded,
          ),
        ],

        if (leave.isCancelled)
          buildInfoRow(
            label: 'Ngày hủy',
            value: formatDateTime(leave.cancelledAt),
            icon: Icons.event_busy_rounded,
          ),

        if (leave.isRejected)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFFFCDD2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFFD32F2F),
                      size: 21,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Lý do từ chối',
                        style: TextStyle(
                          color: Color(0xFFD32F2F),
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  displayValue(leave.rejectionReason),
                  style: const TextStyle(
                    color: Color(0xFFB71C1C),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget buildPendingNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: C.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFFB76E00),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Bạn có thể hủy đơn trong thời gian chờ duyệt. '
                  'Sau khi đơn được xử lý, bạn sẽ không thể hủy đơn.',
              style: TextStyle(
                color: Color(0xFF8C600C),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCancelButton() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Color(0xFFE6EAF2),
            ),
          ),
        ),
        child: FilledButton.icon(
          onPressed: cancelling ? null : cancelLeave,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            backgroundColor: const Color(0xFFD32F2F),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: cancelling
              ? const SizedBox(
            width: 21,
            height: 21,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Icon(
            Icons.cancel_outlined,
            size: 22,
          ),
          label: Text(
            cancelling
                ? 'Đang hủy đơn...'
                : 'Hủy đơn nghỉ phép',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 55,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 16),
            const Text(
              'Không thể tải chi tiết đơn',
              style: TextStyle(
                color: C.navy,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              errorMessage ?? 'Đã xảy ra lỗi.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.blueGrey,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: loadDetail,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Chi tiết đơn nghỉ phép',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: loading || cancelling
                ? null
                : loadDetail,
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
          : errorMessage != null
          ? buildErrorState()
          : RefreshIndicator(
        onRefresh: loadDetail,
        color: C.navy,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            buildStatusCard(),
            const SizedBox(height: 18),
            buildEmployeeCard(),
            const SizedBox(height: 18),
            buildLeaveCard(),
            const SizedBox(height: 18),
            buildProcessingCard(),

            if (leave.isPending &&
                widget.allowCancel) ...[
              const SizedBox(height: 18),
              buildPendingNotice(),
            ],

            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: !loading &&
          errorMessage == null &&
          leave.isPending &&
          widget.allowCancel
          ? buildCancelButton()
          : null,
    );
  }
}