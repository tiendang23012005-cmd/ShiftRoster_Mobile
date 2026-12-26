import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../data/schedule_models.dart';

Future<bool> confirmDeleteDialog(BuildContext context, {required String title, required String message}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent, minimumSize: const Size(88, 42)),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Xóa'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

Widget _errorBanner(String? error) {
  if (error == null) return const SizedBox.shrink();
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.red.shade50,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.red.shade200),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 20),
      const SizedBox(width: 8),
      Expanded(child: Text(error, style: TextStyle(color: Colors.red.shade900, fontSize: 13))),
    ]),
  );
}

Future<bool> showShiftFormSheet(
  BuildContext context, {
  ShiftModel? initial,
  required Future<void> Function(Map<String, dynamic> body) onSubmit,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => _ShiftFormSheet(initial: initial, onSubmit: onSubmit),
  );
  return result ?? false;
}

class _ShiftFormSheet extends StatefulWidget {
  const _ShiftFormSheet({this.initial, required this.onSubmit});
  final ShiftModel? initial;
  final Future<void> Function(Map<String, dynamic> body) onSubmit;

  @override
  State<_ShiftFormSheet> createState() => _ShiftFormSheetState();
}

class _ShiftFormSheetState extends State<_ShiftFormSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late TimeOfDay _start = widget.initial != null ? parseApiTime(widget.initial!.startTime) : const TimeOfDay(hour: 8, minute: 0);
  late TimeOfDay _end = widget.initial != null ? parseApiTime(widget.initial!.endTime) : const TimeOfDay(hour: 12, minute: 0);
  late bool _isActive = widget.initial?.isActive ?? true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_start.hour == _end.hour && _start.minute == _end.minute) {
      setState(() => _error = 'Giờ bắt đầu và giờ kết thúc không được trùng nhau.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit({
        'name': _name.text.trim(),
        'startTime': toApiTime(_start),
        'endTime': toApiTime(_end),
        'isActive': _isActive,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiClient.message(e);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final overnight = isTimeOvernight(_start, _end);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 20),
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
              widget.initial == null ? 'Thêm ca làm việc' : 'Sửa ca làm việc',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.navy),
            ),
            const SizedBox(height: 14),
            _errorBanner(_error),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Tên ca làm', prefixIcon: Icon(Icons.badge_outlined)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên ca làm' : null,
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () => _pickTime(true),
                  icon: const Icon(Icons.login),
                  label: Text('Bắt đầu: ${shortTime(toApiTime(_start))}'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: () => _pickTime(false),
                  icon: const Icon(Icons.logout),
                  label: Text('Kết thúc: ${shortTime(toApiTime(_end))}'),
                ),
              ),
            ]),
            if (overnight) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: C.violet.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                child: const Row(children: [
                  Icon(Icons.nights_stay, color: C.violet, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ca qua đêm: giờ kết thúc rơi vào ngày hôm sau.',
                      style: TextStyle(color: C.violet, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ]),
              ),
            ],
            if (widget.initial != null) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Đang sử dụng'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Đang lưu...' : (widget.initial == null ? 'Tạo ca làm' : 'Lưu thay đổi')),
            ),
          ]),
        ),
      ),
    );
  }
}

Future<bool> showLocationFormSheet(
  BuildContext context, {
  WorkLocationModel? initial,
  required Future<void> Function(Map<String, dynamic> body) onSubmit,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => _LocationFormSheet(initial: initial, onSubmit: onSubmit),
  );
  return result ?? false;
}

class _LocationFormSheet extends StatefulWidget {
  const _LocationFormSheet({this.initial, required this.onSubmit});
  final WorkLocationModel? initial;
  final Future<void> Function(Map<String, dynamic> body) onSubmit;

  @override
  State<_LocationFormSheet> createState() => _LocationFormSheetState();
}

class _LocationFormSheetState extends State<_LocationFormSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _address = TextEditingController(text: widget.initial?.address ?? '');
  late final _lat = TextEditingController(text: widget.initial != null ? '${widget.initial!.latitude}' : '');
  late final _lng = TextEditingController(text: widget.initial != null ? '${widget.initial!.longitude}' : '');
  late final _radius = TextEditingController(text: widget.initial != null ? '${widget.initial!.radiusMeters}' : '150');
  late bool _isActive = widget.initial?.isActive ?? true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _address, _lat, _lng, _radius]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit({
        'name': _name.text.trim(),
        'address': _address.text.trim().isEmpty ? null : _address.text.trim(),
        'latitude': double.parse(_lat.text.trim().replaceAll(',', '.')),
        'longitude': double.parse(_lng.text.trim().replaceAll(',', '.')),
        'radiusMeters': int.parse(_radius.text.trim()),
        'isActive': _isActive,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiClient.message(e);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 20),
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
              widget.initial == null ? 'Thêm địa điểm làm việc' : 'Sửa địa điểm làm việc',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.navy),
            ),
            const SizedBox(height: 14),
            _errorBanner(_error),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Tên địa điểm', prefixIcon: Icon(Icons.business_outlined)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên địa điểm' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Địa chỉ (không bắt buộc)', prefixIcon: Icon(Icons.place_outlined)),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _lat,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(labelText: 'Vĩ độ (Lat)'),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                    if (n == null || n < -90 || n > 90) return '-90 đến 90';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _lng,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(labelText: 'Kinh độ (Lng)'),
                  validator: (v) {
                    final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                    if (n == null || n < -180 || n > 180) return '-180 đến 180';
                    return null;
                  },
                ),
              ),
            ]),
            const SizedBox(height: 10),
            TextFormField(
              controller: _radius,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Bán kính chấm công (mét)', prefixIcon: Icon(Icons.radar)),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null || n <= 0 || n > 50000) return 'Nhập số từ 1 đến 50000';
                return null;
              },
            ),
            if (widget.initial != null) ...[
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Đang sử dụng'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Đang lưu...' : (widget.initial == null ? 'Tạo địa điểm' : 'Lưu thay đổi')),
            ),
          ]),
        ),
      ),
    );
  }
}

Future<bool> showScheduleFormSheet(
  BuildContext context, {
  WorkScheduleModel? initial,
  required DateTime defaultDate,
  required List<EmployeeOption> employees,
  required List<ShiftModel> shifts,
  required List<WorkLocationModel> locations,
  required Future<void> Function(Map<String, dynamic> body) onSubmit,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => _ScheduleFormSheet(
      initial: initial,
      defaultDate: defaultDate,
      employees: employees,
      shifts: shifts,
      locations: locations,
      onSubmit: onSubmit,
    ),
  );
  return result ?? false;
}

class _ScheduleFormSheet extends StatefulWidget {
  const _ScheduleFormSheet({
    this.initial,
    required this.defaultDate,
    required this.employees,
    required this.shifts,
    required this.locations,
    required this.onSubmit,
  });

  final WorkScheduleModel? initial;
  final DateTime defaultDate;
  final List<EmployeeOption> employees;
  final List<ShiftModel> shifts;
  final List<WorkLocationModel> locations;
  final Future<void> Function(Map<String, dynamic> body) onSubmit;

  @override
  State<_ScheduleFormSheet> createState() => _ScheduleFormSheetState();
}

class _ScheduleFormSheetState extends State<_ScheduleFormSheet> {
  final _form = GlobalKey<FormState>();
  late int? _employeeId;
  late int? _shiftId;
  late int? _locationId;
  late DateTime _workDate;
  late String _status;
  late final _note = TextEditingController(text: widget.initial?.note ?? '');
  bool _busy = false;
  String? _error;

  late final List<ShiftModel> _availableShifts = widget.shifts
      .where((s) => s.isActive || s.id == widget.initial?.shiftId)
      .toList();
  late final List<WorkLocationModel> _availableLocations = widget.locations
      .where((l) => l.isActive || l.id == widget.initial?.workLocationId)
      .toList();

  @override
  void initState() {
    super.initState();
    _employeeId = widget.initial?.employeeId ?? (widget.employees.isNotEmpty ? widget.employees.first.employeeId : null);
    _shiftId = widget.initial?.shiftId ?? (_availableShifts.isNotEmpty ? _availableShifts.first.id : null);
    _locationId = widget.initial?.workLocationId ?? (_availableLocations.isNotEmpty ? _availableLocations.first.id : null);
    _workDate = widget.initial?.workDate ?? widget.defaultDate;
    _status = widget.initial?.status ?? 'Scheduled';
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _workDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _workDate = picked);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_employeeId == null || _shiftId == null || _locationId == null) {
      setState(() => _error = 'Vui lòng chọn đầy đủ nhân viên, ca làm và địa điểm.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final body = <String, dynamic>{
        'employeeId': _employeeId,
        'shiftId': _shiftId,
        'workLocationId': _locationId,
        'workDate': toApiDate(_workDate),
        'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
        if (widget.initial != null) 'status': _status,
      };
      await widget.onSubmit(body);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiClient.message(e);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 20),
        child: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
              widget.initial == null ? 'Phân lịch làm việc' : 'Sửa lịch làm việc',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: C.navy),
            ),
            const SizedBox(height: 14),
            _errorBanner(_error),
            DropdownButtonFormField<int>(
              initialValue: _employeeId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Nhân viên', prefixIcon: Icon(Icons.person_outline)),
              items: [
                for (final e in widget.employees)
                  DropdownMenuItem(value: e.employeeId, child: Text(e.displayLabel, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _employeeId = v),
              validator: (v) => v == null ? 'Chọn nhân viên' : null,
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Ngày làm việc', prefixIcon: Icon(Icons.calendar_today)),
                child: Text('${weekdayLabel(_workDate.weekday)}, ${formatDisplayDate(_workDate)}'),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _shiftId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Ca làm', prefixIcon: Icon(Icons.schedule)),
              items: [
                for (final s in _availableShifts)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      '${s.name} (${s.timeRange})${s.isOvernight ? ' · Qua đêm' : ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _shiftId = v),
              validator: (v) => v == null ? 'Chọn ca làm' : null,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _locationId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Địa điểm làm việc', prefixIcon: Icon(Icons.location_on_outlined)),
              items: [
                for (final l in _availableLocations)
                  DropdownMenuItem(value: l.id, child: Text('${l.name} (${l.radiusMeters}m)', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _locationId = v),
              validator: (v) => v == null ? 'Chọn địa điểm' : null,
            ),
            if (widget.initial != null) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Trạng thái', prefixIcon: Icon(Icons.flag_outlined)),
                items: const [
                  DropdownMenuItem(value: 'Scheduled', child: Text('Đã phân lịch')),
                  DropdownMenuItem(value: 'OnLeave', child: Text('Nghỉ phép')),
                  DropdownMenuItem(value: 'Cancelled', child: Text('Đã hủy')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),
            ],
            const SizedBox(height: 10),
            TextFormField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Ghi chú (không bắt buộc)', prefixIcon: Icon(Icons.notes)),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Đang lưu...' : (widget.initial == null ? 'Phân lịch' : 'Lưu thay đổi')),
            ),
          ]),
        ),
      ),
    );
  }
}

