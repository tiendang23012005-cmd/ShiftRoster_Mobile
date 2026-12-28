import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/leave_api.dart';
import '../data/leave_models.dart';

class MyLeavesScreen extends StatefulWidget {
  const MyLeavesScreen({
    super.key,
    required this.createPage,
    required this.detailPage,
  });

  final WidgetBuilder createPage;

  final Widget Function(
      BuildContext context,
      LeaveRequestModel leave,
      ) detailPage;

  @override
  State<MyLeavesScreen> createState() => _MyLeavesScreenState();
}

class _MyLeavesScreenState extends State<MyLeavesScreen> {
  late final LeaveApi api;

  List<LeaveRequestModel> leaves = [];

  LeaveBalanceModel? balance;

  LeaveStatus? selectedStatus;

  bool loading = true;
  bool refreshing = false;

  String? errorMessage;
  String? balanceError;

  @override
  void initState() {
    super.initState();

    api = LeaveApi(
      context.read<AuthProvider>().client,
    );

    loadData();
  }

  Future<void> loadData() async {
    if (refreshing) return;

    setState(() {
      refreshing = true;
      errorMessage = null;
      balanceError = null;
    });

    try {
      final result = await api.getMyLeaves();

      result.sort(
            (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      if (!mounted) return;

      setState(() {
        leaves = result;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = ApiClient.message(e);
      });
    }

    try {
      final result = await api.getBalance();

      if (!mounted) return;

      setState(() {
        balance = result;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        balance = null;
        balanceError = ApiClient.message(e);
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
    if (selectedStatus == null) {
      return leaves;
    }

    return leaves
        .where((leave) => leave.status == selectedStatus)
        .toList();
  }

  int get pendingCount {
    return leaves.where((leave) => leave.isPending).length;
  }

  int get approvedCount {
    return leaves.where((leave) => leave.isApproved).length;
  }

  int get rejectedCount {
    return leaves.where((leave) => leave.isRejected).length;
  }

  int get cancelledCount {
    return leaves.where((leave) => leave.isCancelled).length;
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

  Future<void> openCreateLeave() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: widget.createPage,
      ),
    );

    if (!mounted) return;

    if (result == true) {
      setState(() {
        selectedStatus = null;
      });

      await loadData();
    }
  }

  Future<void> openLeaveDetail(
      LeaveRequestModel leave,
      ) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => widget.detailPage(
          context,
          leave,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await loadData();
    }
  }

  Widget buildBalanceCard() {
    final data = balance;

    if (data == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.event_busy_outlined,
              color: C.amber,
              size: 36,
            ),
            const SizedBox(height: 12),
            Text(
              balanceError ?? 'Chưa có dữ liệu phép năm.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: C.navy,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: refreshing ? null : loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Tải lại'),
            ),
          ],
        ),
      );
    }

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
            color: C.navy.withValues(alpha: 0.18),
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
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.beach_access_rounded,
                  color: C.amber,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Phép năm ${data.year}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          const Text(
            'Số ngày phép còn lại',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 4),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${data.remainingDays}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 5),
                child: Text(
                  'ngày',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: data.remainingPercentage,
              minHeight: 9,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(
                data.remainingDays <= 2
                    ? C.amber
                    : const Color(0xFF55D6B5),
              ),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: buildBalanceItem(
                  'Tổng phép',
                  '${data.totalDays} ngày',
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: Colors.white24,
              ),
              Expanded(
                child: buildBalanceItem(
                  'Đã sử dụng',
                  '${data.usedDays} ngày',
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: Colors.white24,
              ),
              Expanded(
                child: buildBalanceItem(
                  'Còn lại',
                  '${data.remainingDays} ngày',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildBalanceItem(
      String label,
      String value,
      ) {
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget buildSummary() {
    return Row(
      children: [
        Expanded(
          child: buildSummaryItem(
            title: 'Chờ duyệt',
            count: pendingCount,
            color: const Color(0xFFB76E00),
            icon: Icons.access_time_rounded,
            status: LeaveStatus.pending,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: buildSummaryItem(
            title: 'Đã duyệt',
            count: approvedCount,
            color: C.teal,
            icon: Icons.check_circle_outline,
            status: LeaveStatus.approved,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: buildSummaryItem(
            title: 'Từ chối',
            count: rejectedCount,
            color: const Color(0xFFD32F2F),
            icon: Icons.cancel_outlined,
            status: LeaveStatus.rejected,
          ),
        ),
      ],
    );
  }

  Widget buildSummaryItem({
    required String title,
    required int count,
    required Color color,
    required IconData icon,
    required LeaveStatus status,
  }) {
    final isSelected = selectedStatus == status;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            selectedStatus = isSelected ? null : status;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? color
                  : const Color(0xFFE8EBF2),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: color,
                size: 25,
              ),
              const SizedBox(height: 8),
              Text(
                '$count',
                style: TextStyle(
                  color: color,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: C.navy,
                ),
              ),
            ],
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
          fontSize: 13,
          fontWeight: FontWeight.w600,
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

  Widget buildLeaveCard(LeaveRequestModel leave) {
    final color = statusColor(leave.status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => openLeaveDetail(leave),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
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
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: (leave.isAnnual
                            ? C.teal
                            : C.violet)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        leave.isAnnual
                            ? Icons.beach_access_rounded
                            : Icons.event_busy_rounded,
                        color: leave.isAnnual
                            ? C.teal
                            : C.violet,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            leave.leaveTypeLabel,
                            style: const TextStyle(
                              color: C.navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mã đơn #${leave.id}',
                            style: const TextStyle(
                              color: Colors.blueGrey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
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
                            size: 14,
                            color: color,
                          ),
                          const SizedBox(width: 4),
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
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                const Divider(
                  height: 1,
                  color: Color(0xFFEDF0F6),
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      color: C.violet,
                      size: 19,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        leave.dateRange,
                        style: const TextStyle(
                          color: C.navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: C.bg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        leave.totalDaysText,
                        style: const TextStyle(
                          color: C.navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      size: 19,
                      color: Colors.blueGrey,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        leave.reason,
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

                if (leave.isRejected &&
                    leave.rejectionReason != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Lý do từ chối: ${leave.rejectionReason}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFC62828),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Text(
                      'Xem chi tiết',
                      style: TextStyle(
                        color: C.violet,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: C.violet,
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

  Widget buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 36,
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
              Icons.event_note_rounded,
              color: C.violet,
              size: 42,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            selectedStatus == null
                ? 'Bạn chưa có đơn nghỉ phép'
                : 'Không có đơn phù hợp',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: C.navy,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            selectedStatus == null
                ? 'Nhấn Tạo đơn để gửi yêu cầu nghỉ phép.'
                : 'Hãy thử chọn trạng thái khác.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 42,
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
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: refreshing ? null : loadData,
            icon: const Icon(Icons.refresh),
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
          'Nghỉ phép của tôi',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 19,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: refreshing ? null : loadData,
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
        onRefresh: loadData,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            16,
            18,
            16,
            110,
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
                  buildBalanceCard(),

                  const SizedBox(height: 18),

                  buildSummary(),

                  const SizedBox(height: 24),

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Đơn nghỉ phép',
                          style: TextStyle(
                            color: C.navy,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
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

                  const SizedBox(height: 12),

                  buildFilters(),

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

      floatingActionButton: FloatingActionButton.extended(
        onPressed: refreshing ? null : openCreateLeave,
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tạo đơn',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}