import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/schedule_models.dart';
import '../providers/schedule_provider.dart';

class MyScheduleScreen extends StatelessWidget {
  const MyScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => ScheduleProvider(c.read<AuthProvider>().client)..loadMyWeek(),
        child: const _MyScheduleView(),
      );
}

class _MyScheduleView extends StatelessWidget {
  const _MyScheduleView();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ScheduleProvider>();
    final today = DateTime.now();
    final todayKey = toApiDate(today);

    final byDate = <String, List<WorkScheduleModel>>{};
    for (final s in p.mySchedules) {
      byDate.putIfAbsent(toApiDate(s.workDate), () => []).add(s);
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        title: const Text('Lịch làm việc của tôi'),
        actions: [
          TextButton(
            onPressed: p.myLoading ? null : p.currentMyWeek,
            child: const Text('Tuần này', style: TextStyle(color: C.amber, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Column(children: [
        Container(
          color: C.navy,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(children: [
            IconButton(
              tooltip: 'Tuần trước',
              onPressed: p.myLoading ? null : p.prevMyWeek,
              icon: const Icon(Icons.chevron_left, color: Colors.white),
            ),
            Expanded(
              child: Column(children: [
                Text(
                  '${formatShortDate(p.weekStart)} – ${formatDisplayDate(p.weekEnd)}',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${p.mySchedules.length} ca trong tuần',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ]),
            ),
            IconButton(
              tooltip: 'Tuần sau',
              onPressed: p.myLoading ? null : p.nextMyWeek,
              icon: const Icon(Icons.chevron_right, color: Colors.white),
            ),
          ]),
        ),
        Expanded(
          child: p.myLoading
              ? const Center(child: CircularProgressIndicator())
              : p.myError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.error_outline, size: 44, color: Colors.redAccent),
                          const SizedBox(height: 10),
                          Text(p.myError!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(onPressed: () => p.loadMyWeek(), child: const Text('Thử lại')),
                        ]),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => p.loadMyWeek(),
                      child: p.mySchedules.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(32),
                              children: const [
                                SizedBox(height: 60),
                                Icon(Icons.event_busy, size: 56, color: Colors.black26),
                                SizedBox(height: 12),
                                Text(
                                  'Chưa có lịch làm việc trong tuần này',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: C.navy),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Kéo xuống để tải lại hoặc chuyển sang tuần khác.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.black54),
                                ),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(14),
                              itemCount: 7,
                              itemBuilder: (_, index) {
                                final day = p.weekStart.add(Duration(days: index));
                                final key = toApiDate(day);
                                final dayItems = byDate[key] ?? const [];
                                final isToday = key == todayKey;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isToday ? C.navy : Colors.white,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${weekdayLabel(day.weekday)} · ${formatShortDate(day)}${isToday ? ' (Hôm nay)' : ''}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: isToday ? Colors.white : C.navy,
                                          ),
                                        ),
                                      ),
                                    ]),
                                    const SizedBox(height: 6),
                                    if (dayItems.isEmpty)
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                        decoration: BoxDecoration(
                                          color: Colors.white70,
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: const Text('Nghỉ / không có ca', style: TextStyle(color: Colors.black45, fontSize: 13)),
                                      )
                                    else
                                      for (final item in dayItems) _MyScheduleCard(item: item),
                                  ]),
                                );
                              },
                            ),
                    ),
        ),
      ]),
    );
  }
}

class _MyScheduleCard extends StatelessWidget {
  const _MyScheduleCard({required this.item});
  final WorkScheduleModel item;

  @override
  Widget build(BuildContext context) {
    final accent = shiftAccentColor(item.startTime, item.isOvernight);
    final statusColor = scheduleStatusColor(item.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            width: 6,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(item.shiftName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: C.navy)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      scheduleStatusLabel(item.status),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: statusColor),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.access_time, size: 16, color: accent),
                    const SizedBox(width: 4),
                    Text(item.timeRange, style: const TextStyle(fontWeight: FontWeight.w600)),
                  ]),
                  if (item.isOvernight)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: C.violet.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.nights_stay, size: 13, color: C.violet),
                        SizedBox(width: 4),
                        Text('Ca qua đêm', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.violet)),
                      ]),
                    ),
                ]),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.location_on_outlined, size: 16, color: Colors.black54),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      item.workLocationAddress == null || item.workLocationAddress!.isEmpty
                          ? item.workLocationName
                          : '${item.workLocationName} · ${item.workLocationAddress}',
                      style: const TextStyle(color: Colors.black87, fontSize: 13),
                    ),
                  ),
                ]),
                if (item.note != null && item.note!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.notes, size: 15, color: Colors.black45),
                    const SizedBox(width: 4),
                    Expanded(child: Text(item.note!, style: const TextStyle(color: Colors.black54, fontSize: 12))),
                  ]),
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

