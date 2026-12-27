import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/schedule_models.dart';
import '../providers/schedule_provider.dart';
import 'my_schedule_screen.dart';
import 'schedule_dialogs.dart';

class ScheduleManageScreen extends StatelessWidget {
  const ScheduleManageScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => ScheduleProvider(c.read<AuthProvider>().client)..loadManageAll(),
        child: const _ScheduleManageView(),
      );
}

class _ScheduleManageView extends StatefulWidget {
  const _ScheduleManageView();

  @override
  State<_ScheduleManageView> createState() => _ScheduleManageViewState();
}

class _ScheduleManageViewState extends State<_ScheduleManageView> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _onFabPressed(ScheduleProvider p) async {
    if (_tabs.index == 0) {
      if (p.employees.isEmpty || p.shifts.where((s) => s.isActive).isEmpty || p.locations.where((l) => l.isActive).isEmpty) {
        toast(context, 'Cần có ít nhất 1 nhân viên, 1 ca làm và 1 địa điểm đang hoạt động.');
        return;
      }
      final ok = await showScheduleFormSheet(
        context,
        defaultDate: DateTime.now().isBefore(p.weekStart) || DateTime.now().isAfter(p.weekEnd) ? p.weekStart : DateTime.now(),
        employees: p.employees,
        shifts: p.shifts,
        locations: p.locations,
        onSubmit: p.createSchedule,
      );
      if (ok && mounted) toast(context, 'Đã phân lịch thành công.');
    } else if (_tabs.index == 1) {
      final ok = await showShiftFormSheet(context, onSubmit: p.createShift);
      if (ok && mounted) toast(context, 'Đã thêm ca làm mới.');
    } else {
      final ok = await showLocationFormSheet(context, onSubmit: p.createLocation);
      if (ok && mounted) toast(context, 'Đã thêm địa điểm mới.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ScheduleProvider>();
    final fabLabel = switch (_tabs.index) {
      0 => 'Phân lịch',
      1 => 'Thêm ca',
      _ => 'Thêm địa điểm',
    };

    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        title: const Text('Quản lý ca & lịch'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyScheduleScreen())),
            icon: const Icon(Icons.person_outline, color: C.amber, size: 18),
            label: const Text('Lịch của tôi', style: TextStyle(color: C.amber, fontWeight: FontWeight.w700)),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: C.amber,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.calendar_month), text: 'Phân lịch'),
            Tab(icon: Icon(Icons.schedule), text: 'Ca làm'),
            Tab(icon: Icon(Icons.location_on), text: 'Địa điểm'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        onPressed: p.manageLoading ? null : () => _onFabPressed(p),
        icon: const Icon(Icons.add),
        label: Text(fabLabel),
      ),
      body: p.manageLoading && p.shifts.isEmpty && p.locations.isEmpty && p.schedules.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : p.manageError != null && p.shifts.isEmpty && p.locations.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.error_outline, size: 44, color: Colors.redAccent),
                      const SizedBox(height: 10),
                      Text(p.manageError!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: p.loadManageAll, child: const Text('Thử lại')),
                    ]),
                  ),
                )
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _SchedulesTab(provider: p),
                    _ShiftsTab(provider: p),
                    _LocationsTab(provider: p),
                  ],
                ),
    );
  }
}

class _SchedulesTab extends StatelessWidget {
  const _SchedulesTab({required this.provider});
  final ScheduleProvider provider;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    final byDate = <String, List<WorkScheduleModel>>{};
    for (final s in p.schedules) {
      byDate.putIfAbsent(toApiDate(s.workDate), () => []).add(s);
    }

    return Column(children: [
      Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Column(children: [
          Row(children: [
            IconButton(tooltip: 'Tuần trước', onPressed: p.manageLoading ? null : p.prevManageWeek, icon: const Icon(Icons.chevron_left)),
            Expanded(
              child: Center(
                child: Text(
                  '${formatShortDate(p.weekStart)} – ${formatDisplayDate(p.weekEnd)}',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy, fontSize: 15),
                ),
              ),
            ),
            IconButton(tooltip: 'Tuần sau', onPressed: p.manageLoading ? null : p.nextManageWeek, icon: const Icon(Icons.chevron_right)),
            TextButton(onPressed: p.manageLoading ? null : p.currentManageWeek, child: const Text('Tuần này')),
          ]),
          const SizedBox(height: 6),
          DropdownButtonFormField<int?>(
            initialValue: p.filterEmployeeId,
            isExpanded: true,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              prefixIcon: Icon(Icons.filter_list, size: 20),
            ),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Tất cả nhân viên')),
              for (final e in p.employees)
                DropdownMenuItem<int?>(value: e.employeeId, child: Text(e.displayLabel, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: p.manageLoading ? null : p.setFilterEmployee,
          ),
        ]),
      ),
      if (p.manageLoading) const LinearProgressIndicator(minHeight: 2),
      Expanded(
        child: RefreshIndicator(
          onRefresh: p.loadManageAll,
          child: p.manageError != null
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    const SizedBox(height: 40),
                    Text(p.manageError!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: p.loadManageSchedules, child: const Text('Thử lại')),
                  ],
                )
              : p.schedules.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(32),
                      children: const [
                        SizedBox(height: 48),
                        Icon(Icons.event_note, size: 52, color: Colors.black26),
                        SizedBox(height: 12),
                        Text('Chưa có lịch nào trong tuần này', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: C.navy)),
                        SizedBox(height: 6),
                        Text('Nhấn "Phân lịch" bên dưới để tạo lịch mới.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                      children: [
                        for (int i = 0; i < 7; i++)
                          ..._buildDayGroup(context, p, p.weekStart.add(Duration(days: i)), byDate),
                      ],
                    ),
        ),
      ),
    ]);
  }

  List<Widget> _buildDayGroup(
    BuildContext context,
    ScheduleProvider p,
    DateTime day,
    Map<String, List<WorkScheduleModel>> byDate,
  ) {
    final items = byDate[toApiDate(day)];
    if (items == null || items.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
        child: Text(
          '${weekdayLabel(day.weekday)} · ${formatDisplayDate(day)} (${items.length} ca)',
          style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy),
        ),
      ),
      for (final item in items)
        Card(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(
                        '${item.employeeName} (${item.employeeCode})',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: scheduleStatusColor(item.status).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        scheduleStatusLabel(item.status),
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: scheduleStatusColor(item.status)),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    Text('${item.shiftName} · ${item.timeRange}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (item.isOvernight)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: C.violet.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
                        child: const Text('Qua đêm', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.violet)),
                      ),
                  ]),
                  const SizedBox(height: 4),
                  Text(item.workLocationName, style: const TextStyle(color: Colors.black54, fontSize: 13)),
                  if (item.note != null && item.note!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('Ghi chú: ${item.note}', style: const TextStyle(color: Colors.black45, fontSize: 12)),
                  ],
                ]),
              ),
              PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'edit') {
                    final ok = await showScheduleFormSheet(
                      context,
                      initial: item,
                      defaultDate: item.workDate,
                      employees: p.employees,
                      shifts: p.shifts,
                      locations: p.locations,
                      onSubmit: (body) => p.updateSchedule(item.id, body),
                    );
                    if (ok && context.mounted) toast(context, 'Đã cập nhật lịch làm việc.');
                  } else if (action == 'delete') {
                    final confirmed = await confirmDeleteDialog(
                      context,
                      title: 'Xóa lịch làm việc?',
                      message: 'Xóa ca ${item.shiftName} của ${item.employeeName} ngày ${formatDisplayDate(item.workDate)}?',
                    );
                    if (!confirmed || !context.mounted) return;
                    try {
                      await p.deleteSchedule(item.id);
                      if (context.mounted) toast(context, 'Đã xóa lịch làm việc.');
                    } catch (e) {
                      if (context.mounted) toast(context, ApiClient.message(e));
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                  PopupMenuItem(value: 'delete', child: Text('Xóa')),
                ],
              ),
            ]),
          ),
        ),
    ];
  }
}

class _ShiftsTab extends StatelessWidget {
  const _ShiftsTab({required this.provider});
  final ScheduleProvider provider;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    return RefreshIndicator(
      onRefresh: p.loadManageAll,
      child: p.shifts.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(32),
              children: const [
                SizedBox(height: 48),
                Icon(Icons.schedule, size: 52, color: Colors.black26),
                SizedBox(height: 12),
                Text('Chưa có ca làm nào', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: C.navy)),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: p.shifts.length,
              itemBuilder: (_, i) {
                final s = p.shifts[i];
                final accent = shiftAccentColor(s.startTime, s.isOvernight);
                return Card(
                  color: Colors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: accent.withValues(alpha: 0.16),
                      child: Icon(s.isOvernight ? Icons.nights_stay : Icons.wb_sunny_outlined, color: accent),
                    ),
                    title: Row(children: [
                      Flexible(child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy))),
                      if (s.isOvernight) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: C.violet.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
                          child: const Text('Qua đêm', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.violet)),
                        ),
                      ],
                    ]),
                    subtitle: Text('${s.timeRange}${s.isActive ? '' : ' · Tạm ngưng'}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        if (action == 'edit') {
                          final ok = await showShiftFormSheet(
                            context,
                            initial: s,
                            onSubmit: (body) => p.updateShift(s.id, body),
                          );
                          if (ok && context.mounted) toast(context, 'Đã cập nhật ca làm.');
                        } else if (action == 'delete') {
                          final confirmed = await confirmDeleteDialog(
                            context,
                            title: 'Xóa ca làm?',
                            message: 'Bạn có chắc muốn xóa "${s.name}"?',
                          );
                          if (!confirmed || !context.mounted) return;
                          try {
                            await p.deleteShift(s.id);
                            if (context.mounted) toast(context, 'Đã xóa ca làm.');
                          } catch (e) {
                            if (context.mounted) toast(context, ApiClient.message(e));
                          }
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                        PopupMenuItem(value: 'delete', child: Text('Xóa')),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _LocationsTab extends StatelessWidget {
  const _LocationsTab({required this.provider});
  final ScheduleProvider provider;

  @override
  Widget build(BuildContext context) {
    final p = provider;
    return RefreshIndicator(
      onRefresh: p.loadManageAll,
      child: p.locations.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(32),
              children: const [
                SizedBox(height: 48),
                Icon(Icons.location_off_outlined, size: 52, color: Colors.black26),
                SizedBox(height: 12),
                Text('Chưa có địa điểm làm việc nào', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, color: C.navy)),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: p.locations.length,
              itemBuilder: (_, i) {
                final l = p.locations[i];
                return Card(
                  color: Colors.white,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    isThreeLine: true,
                    leading: CircleAvatar(
                      backgroundColor: C.teal.withValues(alpha: 0.16),
                      child: const Icon(Icons.location_on, color: C.teal),
                    ),
                    title: Text(
                      '${l.name}${l.isActive ? '' : ' (Tạm ngưng)'}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: C.navy),
                    ),
                    subtitle: Text(
                      '${l.address ?? 'Chưa có địa chỉ'}\nTọa độ: ${l.latitude.toStringAsFixed(5)}, ${l.longitude.toStringAsFixed(5)} · Bán kính: ${l.radiusMeters}m',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        if (action == 'edit') {
                          final ok = await showLocationFormSheet(
                            context,
                            initial: l,
                            onSubmit: (body) => p.updateLocation(l.id, body),
                          );
                          if (ok && context.mounted) toast(context, 'Đã cập nhật địa điểm.');
                        } else if (action == 'delete') {
                          final confirmed = await confirmDeleteDialog(
                            context,
                            title: 'Xóa địa điểm?',
                            message: 'Bạn có chắc muốn xóa "${l.name}"?',
                          );
                          if (!confirmed || !context.mounted) return;
                          try {
                            await p.deleteLocation(l.id);
                            if (context.mounted) toast(context, 'Đã xóa địa điểm.');
                          } catch (e) {
                            if (context.mounted) toast(context, ApiClient.message(e));
                          }
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                        PopupMenuItem(value: 'delete', child: Text('Xóa')),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

