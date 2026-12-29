import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../schedules/data/schedule_models.dart'
    show formatDisplayDate;
import '../data/leave_api.dart';
import '../data/leave_models.dart';

class CreateLeaveScreen extends StatefulWidget {
  const CreateLeaveScreen({super.key});

  @override
  State<CreateLeaveScreen> createState() =>
      _CreateLeaveScreenState();
}

class _CreateLeaveScreenState extends State<CreateLeaveScreen> {
  final formKey = GlobalKey<FormState>();

  final reasonController = TextEditingController();

  late final LeaveApi api;

  LeaveType selectedType = LeaveType.annual;

  DateTime? startDate;
  DateTime? endDate;

  final Map<int, LeaveBalanceModel> balances = {};

  bool loadingBalance = true;
  bool submitting = false;

  String? balanceError;

  int balanceRequestId = 0;

  DateTime get today {
    final now = DateTime.now().toUtc().add(
      const Duration(hours: 7),
    );

    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();

    api = LeaveApi(
      context.read<AuthProvider>().client,
    );

    loadBalance();
  }

  @override
  void dispose() {
    reasonController.dispose();
    super.dispose();
  }

  int get totalDays {
    if (startDate == null || endDate == null) {
      return 0;
    }

    final start = DateTime.utc(
      startDate!.year,
      startDate!.month,
      startDate!.day,
    );

    final end = DateTime.utc(
      endDate!.year,
      endDate!.month,
      endDate!.day,
    );

    return end.difference(start).inDays + 1;
  }

  bool get isAnnual {
    return selectedType == LeaveType.annual;
  }

  Map<int, int> get requestedDaysByYear {
    final result = <int, int>{};

    if (startDate == null || endDate == null) {
      return result;
    }

    for (int year = startDate!.year;
    year <= endDate!.year;
    year++) {
      final start = year == startDate!.year
          ? DateTime.utc(
        year,
        startDate!.month,
        startDate!.day,
      )
          : DateTime.utc(year, 1, 1);

      final end = year == endDate!.year
          ? DateTime.utc(
        year,
        endDate!.month,
        endDate!.day,
      )
          : DateTime.utc(year, 12, 31);

      result[year] = end.difference(start).inDays + 1;
    }

    return result;
  }

  String? get insufficientBalanceMessage {
    if (!isAnnual || loadingBalance) {
      return null;
    }

    if (balanceError != null) {
      return balanceError;
    }

    for (final entry in requestedDaysByYear.entries) {
      final balance = balances[entry.key];

      if (balance == null) {
        return 'Chưa có số dư phép năm ${entry.key}.';
      }

      if (entry.value > balance.remainingDays) {
        return 'Không đủ ngày phép năm ${entry.key}. '
            'Bạn còn ${balance.remainingDays} ngày '
            'nhưng đang đăng ký ${entry.value} ngày.';
      }
    }

    return null;
  }

  Future<void> loadBalance() async {
    final requestId = ++balanceRequestId;

    if (!isAnnual) {
      setState(() {
        loadingBalance = false;
        balanceError = null;
      });

      return;
    }

    setState(() {
      loadingBalance = true;
      balanceError = null;
    });

    try {
      final firstYear = startDate?.year ?? today.year;
      final lastYear = endDate?.year ?? firstYear;

      final result = <int, LeaveBalanceModel>{};

      for (int year = firstYear; year <= lastYear; year++) {
        final data = await api.getBalance(year: year);

        result[year] = data;
      }

      if (!mounted || requestId != balanceRequestId) {
        return;
      }

      setState(() {
        balances
          ..clear()
          ..addAll(result);
      });
    } catch (e) {
      if (!mounted || requestId != balanceRequestId) {
        return;
      }

      setState(() {
        balances.clear();
        balanceError = ApiClient.message(e);
      });
    } finally {
      if (mounted && requestId == balanceRequestId) {
        setState(() {
          loadingBalance = false;
        });
      }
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

  Future<void> selectStartDate() async {
    FocusScope.of(context).unfocus();

    final picked = await showDatePicker(
      context: context,
      initialDate: startDate != null &&
          !startDate!.isBefore(today)
          ? startDate!
          : today,
      firstDate: today,
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Chọn ngày bắt đầu',
      cancelText: 'Hủy',
      confirmText: 'Xác nhận',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: C.navy,
              onPrimary: Colors.white,
              onSurface: C.navy,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    setState(() {
      startDate = picked;

      if (endDate == null || endDate!.isBefore(picked)) {
        endDate = picked;
      }
    });

    await loadBalance();
  }

  Future<void> selectEndDate() async {
    FocusScope.of(context).unfocus();

    if (startDate == null) {
      showMessage(
        'Vui lòng chọn ngày bắt đầu trước.',
        isError: true,
      );

      return;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: endDate ?? startDate!,
      firstDate: startDate!,
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Chọn ngày kết thúc',
      cancelText: 'Hủy',
      confirmText: 'Xác nhận',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: C.navy,
              onPrimary: Colors.white,
              onSurface: C.navy,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    setState(() {
      endDate = picked;
    });

    await loadBalance();
  }

  Future<bool> confirmSubmit() async {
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
                Icons.send_rounded,
                color: C.navy,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Xác nhận gửi đơn',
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
                  'Bạn có chắc chắn muốn gửi đơn nghỉ phép này?',
                ),
                const SizedBox(height: 18),

                buildConfirmRow(
                  'Loại nghỉ',
                  selectedType.label,
                ),

                buildConfirmRow(
                  'Từ ngày',
                  formatDisplayDate(startDate!),
                ),

                buildConfirmRow(
                  'Đến ngày',
                  formatDisplayDate(endDate!),
                ),

                buildConfirmRow(
                  'Tổng ngày',
                  '$totalDays ngày',
                ),

                buildConfirmRow(
                  'Trừ phép',
                  isAnnual ? '$totalDays ngày' : 'Không',
                ),

                const Divider(height: 24),

                const Text(
                  'Lý do nghỉ phép',
                  style: TextStyle(
                    color: C.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  reasonController.text.trim(),
                  style: const TextStyle(
                    color: Colors.blueGrey,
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
                backgroundColor: C.navy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Xác nhận'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Widget buildConfirmRow(
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.blueGrey,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: C.navy,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> submitLeave() async {
    if (submitting) return;

    FocusScope.of(context).unfocus();

    if (startDate == null || endDate == null) {
      showMessage(
        'Vui lòng chọn đầy đủ ngày nghỉ.',
        isError: true,
      );

      return;
    }

    if (startDate!.isBefore(today)) {
      showMessage(
        'Ngày bắt đầu không được trước ngày hiện tại.',
        isError: true,
      );

      return;
    }

    if (endDate!.isBefore(startDate!)) {
      showMessage(
        'Ngày kết thúc không được trước ngày bắt đầu.',
        isError: true,
      );

      return;
    }

    if (!formKey.currentState!.validate()) {
      return;
    }

    if (isAnnual && loadingBalance) {
      showMessage(
        'Đang kiểm tra số dư phép.',
        isError: true,
      );

      return;
    }

    final balanceMessage = insufficientBalanceMessage;

    if (balanceMessage != null) {
      showMessage(
        balanceMessage,
        isError: true,
      );

      return;
    }

    final confirmed = await confirmSubmit();

    if (!confirmed || !mounted) return;

    setState(() {
      submitting = true;
    });

    try {
      final request = CreateLeaveRequest(
        leaveType: selectedType,
        startDate: startDate!,
        endDate: endDate!,
        reason: reasonController.text.trim(),
      );

      final response = await api.createLeave(request);

      if (!mounted) return;

      showMessage(
        response['message'] as String? ??
            'Gửi đơn nghỉ phép thành công.',
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      showMessage(
        ApiClient.message(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  Widget buildSectionTitle(
      String title,
      IconData icon,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          color: C.navy,
          size: 21,
        ),
        const SizedBox(width: 8),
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
    );
  }

  Widget buildSection({
    required Widget child,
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
      child: child,
    );
  }

  Widget buildBalanceCard() {
    if (!isAnnual) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: C.violet.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: C.violet,
              size: 28,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Nghỉ không lương sẽ không bị trừ vào '
                    'số ngày phép năm của bạn.',
                style: TextStyle(
                  color: C.violet,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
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
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: C.navy.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: loadingBalance
          ? const Center(
        child: CircularProgressIndicator(
          color: Colors.white,
        ),
      )
          : balanceError != null
          ? Column(
        children: [
          const Icon(
            Icons.error_outline,
            color: C.amber,
            size: 30,
          ),
          const SizedBox(height: 10),
          Text(
            balanceError!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
            ),
          ),
          TextButton(
            onPressed: loadBalance,
            child: const Text(
              'Thử lại',
              style: TextStyle(
                color: C.amber,
              ),
            ),
          ),
        ],
      )
          : Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.beach_access_rounded,
                color: C.amber,
                size: 25,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Số dư phép năm',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          for (final data in balances.values) ...[
            Text(
              'Năm ${data.year}',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: buildBalanceItem(
                    'Tổng phép',
                    data.totalDays,
                  ),
                ),
                Container(
                  width: 1,
                  height: 38,
                  color: Colors.white24,
                ),
                Expanded(
                  child: buildBalanceItem(
                    'Đã dùng',
                    data.usedDays,
                  ),
                ),
                Container(
                  width: 1,
                  height: 38,
                  color: Colors.white24,
                ),
                Expanded(
                  child: buildBalanceItem(
                    'Còn lại',
                    data.remainingDays,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(
                value: data.remainingPercentage,
                minHeight: 8,
                backgroundColor: Colors.white24,
                valueColor:
                const AlwaysStoppedAnimation<Color>(
                  Color(0xFF55D6B5),
                ),
              ),
            ),

            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget buildBalanceItem(
      String label,
      int value,
      ) {
    return Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget buildLeaveTypeOption({
    required LeaveType type,
    required IconData icon,
    required String description,
    required Color color,
  }) {
    final selected = selectedType == type;

    return Material(
      color: selected
          ? color.withValues(alpha: 0.08)
          : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: submitting
            ? null
            : () {
          if (selectedType == type) return;

          setState(() {
            selectedType = type;
          });

          loadBalance();
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? color
                  : const Color(0xFFE1E5EF),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.label,
                      style: const TextStyle(
                        color: C.navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected
                    ? color
                    : Colors.blueGrey.shade200,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildDateField({
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: C.navy,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: 8),

        Material(
          color: C.bg,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: submitting ? null : onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 16,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_month_outlined,
                    color: C.violet,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      date == null
                          ? 'Chọn ngày'
                          : formatDisplayDate(date),
                      style: TextStyle(
                        color: date == null
                            ? Colors.blueGrey
                            : C.navy,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildTotalDays() {
    final error = insufficientBalanceMessage;

    final hasError = error != null;

    final color = hasError
        ? const Color(0xFFD32F2F)
        : C.teal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasError
                    ? Icons.warning_amber_rounded
                    : Icons.date_range_rounded,
                color: color,
              ),

              const SizedBox(width: 10),

              const Expanded(
                child: Text(
                  'Tổng số ngày nghỉ',
                  style: TextStyle(
                    color: C.navy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              Text(
                '$totalDays ngày',
                style: TextStyle(
                  color: color,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),

          if (hasError) ...[
            const SizedBox(height: 10),
            Text(
              error,
              style: TextStyle(
                color: color,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],

          if (isAnnual &&
              !hasError &&
              !loadingBalance &&
              totalDays > 0)
            for (final entry in requestedDaysByYear.entries)
              if (balances.containsKey(entry.key))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Phép năm ${entry.key} còn lại sau khi duyệt: '
                        '${balances[entry.key]!.remainingDays - entry.value} ngày',
                    style: const TextStyle(
                      color: C.teal,
                      fontSize: 13,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget buildReasonField() {
    return TextFormField(
      controller: reasonController,
      enabled: !submitting,
      maxLines: 5,
      minLines: 4,
      maxLength: 500,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText: 'Nhập lý do xin nghỉ phép...',
        hintStyle: const TextStyle(
          color: Colors.blueGrey,
          fontSize: 14,
        ),
        filled: true,
        fillColor: C.bg,
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: C.violet,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Colors.redAccent,
          ),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Vui lòng nhập lý do nghỉ phép.';
        }

        if (value.trim().length > 500) {
          return 'Lý do không được vượt quá 500 ký tự.';
        }

        return null;
      },
    );
  }

  Widget buildSubmitButton() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Color(0xFFE6EAF2),
            ),
          ),
        ),
        child: FilledButton.icon(
          onPressed: submitting ||
              (isAnnual && loadingBalance)
              ? null
              : submitLeave,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            backgroundColor: C.navy,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: submitting
              ? const SizedBox(
            height: 21,
            width: 21,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Icon(
            Icons.send_rounded,
            size: 20,
          ),
          label: Text(
            submitting
                ? 'Đang gửi đơn...'
                : 'Gửi đơn nghỉ phép',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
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
          'Tạo đơn nghỉ phép',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 19,
          ),
        ),
      ),

      body: Form(
        key: formKey,
        child: ListView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          children: [
            buildBalanceCard(),

            const SizedBox(height: 18),

            buildSection(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  buildSectionTitle(
                    'Loại nghỉ phép',
                    Icons.category_outlined,
                  ),

                  const SizedBox(height: 16),

                  buildLeaveTypeOption(
                    type: LeaveType.annual,
                    icon: Icons.beach_access_rounded,
                    description: 'Trừ vào số ngày phép năm',
                    color: C.teal,
                  ),

                  const SizedBox(height: 12),

                  buildLeaveTypeOption(
                    type: LeaveType.unpaid,
                    icon: Icons.event_busy_rounded,
                    description: 'Không trừ phép năm',
                    color: C.violet,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            buildSection(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  buildSectionTitle(
                    'Thời gian nghỉ',
                    Icons.calendar_month_rounded,
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: buildDateField(
                          label: 'Ngày bắt đầu',
                          date: startDate,
                          onTap: selectStartDate,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: buildDateField(
                          label: 'Ngày kết thúc',
                          date: endDate,
                          onTap: selectEndDate,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  buildTotalDays(),
                ],
              ),
            ),

            const SizedBox(height: 18),

            buildSection(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  buildSectionTitle(
                    'Lý do nghỉ phép',
                    Icons.description_outlined,
                  ),

                  const SizedBox(height: 16),

                  buildReasonField(),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFFB76E00),
                    size: 21,
                  ),

                  SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      'Đơn nghỉ phép sẽ được gửi đến người '
                          'có thẩm quyền phê duyệt. Bạn chỉ có thể '
                          'hủy đơn khi đơn đang chờ duyệt.',
                      style: TextStyle(
                        color: Color(0xFF8C600C),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),

      bottomNavigationBar: buildSubmitButton(),
    );
  }
}
