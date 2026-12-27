import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../schedules/screens/my_schedule_screen.dart';
import '../../schedules/screens/schedule_manage_screen.dart';
import '../../users/screens/users_screen.dart';

typedef Item = (String, String, IconData, Color);

/// Số liệu mẫu cho từng vai trò. Lượt 11 sẽ thay bằng API /dashboard.
const stats = <String, List<Item>>{
  'Employee': [('22', 'Ngày công tháng này', Icons.event_available, C.teal), ('12', 'Ngày phép còn lại', Icons.beach_access, C.amber), ('1', 'Đơn chờ duyệt', Icons.hourglass_top, C.violet), ('3', 'Thông báo mới', Icons.notifications, C.navy)],
  'HR': [('48', 'Nhân viên', Icons.groups, C.navy), ('41', 'Đi làm hôm nay', Icons.how_to_reg, C.teal), ('5', 'Đơn nghỉ chờ duyệt', Icons.pending_actions, C.amber), ('2', 'Yêu cầu đổi ca', Icons.swap_horiz, C.violet)],
  'Admin': [('52', 'Tài khoản', Icons.manage_accounts, C.navy), ('3', 'Chờ duyệt', Icons.person_add, C.amber), ('6', 'Phòng ban', Icons.apartment, C.teal), ('1', 'Tài khoản bị khóa', Icons.lock, C.violet)],
};
const actions = <String, List<Item>>{
  'Employee': [('Chấm công', '6', Icons.qr_code_scanner, C.teal), ('Lịch làm', '2', Icons.calendar_month, C.navy), ('Nghỉ phép', '3', Icons.beach_access, C.amber), ('Đổi ca', '7', Icons.swap_horiz, C.violet), ('Phiếu lương', '8', Icons.payments, C.teal), ('Hỏi đáp', '9', Icons.chat_bubble, C.navy)],
  'HR': [('Xếp lịch', '2', Icons.calendar_month, C.navy), ('Duyệt nghỉ', '3', Icons.task_alt, C.amber), ('Mã QR', '6', Icons.qr_code, C.teal), ('Bảng lương', '8', Icons.payments, C.violet), ('Tài liệu', '5', Icons.folder, C.navy), ('Nhân viên', '3', Icons.badge, C.teal)],
  'Admin': [('Phân quyền', '', Icons.admin_panel_settings, C.navy), ('Xếp lịch', '2', Icons.calendar_month, C.navy), ('Tài liệu', '5', Icons.folder, C.teal), ('Bảng lương', '8', Icons.payments, C.violet), ('Báo cáo', '11', Icons.insights, C.amber)],
};
const roleNames = {'Employee': 'Nhân viên', 'HR': 'Nhân sự', 'Admin': 'Quản trị viên'};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final role = user['role'] as String;
    final manager = role != 'Employee';
    final pages = <Widget>[
      Dashboard(user: user, openUsers: () => setState(() => tab = 1)),
      if (manager) UsersScreen(role: role, myId: user['id']),
      Account(user: user),
    ];
    return Scaffold(
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Trang chủ'),
          if (manager) const NavigationDestination(icon: Icon(Icons.group_outlined), selectedIcon: Icon(Icons.group), label: 'Tài khoản'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Cá nhân'),
        ],
      ),
    );
  }
}

Widget panel(Widget child) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: child);

Widget heading(String t) => Padding(padding: const EdgeInsets.fromLTRB(4, 22, 4, 10), child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: C.navy)));

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.user, required this.openUsers});
  final Map<String, dynamic> user;
  final VoidCallback openUsers;

  @override
  Widget build(BuildContext context) {
    final role = user['role'] as String;
    final employee = role == 'Employee';
    final events = employee
        ? [('Ca chiều ngày mai', '13:00 - 17:00, Văn phòng chính'), ('Đơn nghỉ phép', 'Đang chờ HR duyệt'), ('Phiếu lương tháng 11', 'Đã công bố')]
        : role == 'HR'
            ? [('Nguyễn Văn An xin nghỉ', '1 ngày phép năm'), ('Lê Thị Bình xin đổi ca', 'Ca sáng sang ca chiều'), ('Lịch tuần sau', 'Còn 4 ca chưa phân công')]
            : [('Tài khoản mới đăng ký', 'Đang chờ duyệt'), ('Sao lưu dữ liệu', 'Hoàn tất lúc 02:00'), ('Tài liệu nội quy', 'Cần nạp lại chỉ mục')];
    final width = MediaQuery.sizeOf(context).width;
    return ListView(padding: EdgeInsets.zero, children: [
      Container(
        padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 20),
        decoration: const BoxDecoration(color: C.navy, borderRadius: BorderRadius.vertical(bottom: Radius.circular(28))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${roleNames[role]} · ${user['department'] ?? ''}', style: const TextStyle(color: Colors.white70)),
          Text('Chào ${user['fullName']}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Text(employee ? 'Ca hôm nay: 08:00 - 12:00' : 'Phân bổ ca hôm nay', style: const TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          const ShiftBand(),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Số liệu minh họa', style: TextStyle(color: Colors.black54, fontSize: 12)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: width > 700 ? 4 : 2,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.35,
            children: [
              for (final s in stats[role]!)
                panel(FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(s.$3, color: s.$4),
                    Text(s.$1, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: s.$4)),
                    Text(s.$2),
                  ]),
                )),
            ],
          ),
          heading('Thao tác nhanh'),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final a in actions[role]!)
              ActionChip(
                avatar: Icon(a.$3, color: a.$4, size: 20),
                label: Text(a.$1),
                padding: const EdgeInsets.all(10),
                backgroundColor: Colors.white,
                onPressed: () {
                  if (a.$2.isEmpty) {
                    openUsers();
                  } else if (a.$2 == '2') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => employee ? const MyScheduleScreen() : const ScheduleManageScreen()),
                    );
                  } else {
                    toast(context, '${a.$1} sẽ có ở Lượt ${a.$2}.');
                  }
                },
              ),
          ]),
          heading(employee ? 'Sắp tới' : 'Cần chú ý'),
          panel(Column(children: [
            for (final e in events)
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.circle, size: 12, color: C.amber), title: Text(e.$1), subtitle: Text(e.$2)),
          ])),
        ]),
      ),
    ]);
  }
}

class Account extends StatelessWidget {
  const Account({super.key, required this.user});
  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const CircleAvatar(radius: 44, backgroundColor: C.navy, child: Icon(Icons.person, size: 48, color: Colors.white)),
          heading('${user['fullName']}'),
          panel(Column(children: [
            for (final r in [('Email', user['email']), ('Mã nhân viên', user['employeeCode']), ('Vai trò', roleNames[user['role']]), ('Phòng ban', user['department'] ?? 'Chưa xếp')])
              ListTile(title: Text(r.$1), subtitle: Text('${r.$2}')),
          ])),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: () => context.read<AuthProvider>().logout(), icon: const Icon(Icons.logout), label: const Text('Đăng xuất')),
        ]),
      );
}
