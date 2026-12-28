import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';

import '../../schedules/screens/my_schedule_screen.dart';
import '../../schedules/screens/schedule_manage_screen.dart';
import '../../users/screens/users_screen.dart';

import '../../leaves/data/leave_api.dart';
import '../../leaves/data/leave_models.dart';
import '../../leaves/screens/my_leaves_screen.dart';
import '../../leaves/screens/create_leave_screen.dart';
import '../../leaves/screens/leave_detail_screen.dart';
import '../../leaves/screens/leave_manage_screen.dart';

import '../../notifications/data/notification_api.dart';
import '../../notifications/screens/notifications_screen.dart';

import '../../profiles/screens/profile_screen.dart';
import '../../profiles/screens/change_password_screen.dart';
import '../../profiles/screens/employees_screen.dart';

typedef Item = (String, String, IconData, Color);

const roleNames = {
  'Employee': 'Nhân viên',
  'HR': 'Nhân sự',
  'Admin': 'Quản trị viên',
};

const stats = <String, List<Item>>{
  'Employee': [
    ('22', 'Ngày công tháng này', Icons.event_available, C.teal),
  ],
  'HR': [
    ('48', 'Nhân viên', Icons.groups, C.navy),
    ('41', 'Đi làm hôm nay', Icons.how_to_reg, C.teal),
    ('2', 'Yêu cầu đổi ca', Icons.swap_horiz, C.violet),
  ],
  'Admin': [
    ('52', 'Tài khoản', Icons.manage_accounts, C.navy),
    ('3', 'Chờ duyệt', Icons.person_add, C.amber),
    ('6', 'Phòng ban', Icons.apartment, C.teal),
    ('1', 'Tài khoản bị khóa', Icons.lock, C.violet),
  ],
};

const actions = <String, List<Item>>{
  'Employee': [
    ('Chấm công', '6', Icons.qr_code_scanner, C.teal),
    ('Lịch làm', 'schedule', Icons.calendar_month, C.navy),
    ('Nghỉ phép', 'leave', Icons.beach_access, C.amber),
    ('Đổi ca', '7', Icons.swap_horiz, C.violet),
    ('Phiếu lương', '8', Icons.payments, C.teal),
    ('Hỏi đáp', '9', Icons.chat_bubble, C.navy),
    ('Thông báo', 'notifications', Icons.notifications, C.amber),
    ('Hồ sơ', 'profile', Icons.person, C.teal),
  ],
  'HR': [
    ('Xếp lịch', 'schedule', Icons.calendar_month, C.navy),
    ('Nghỉ phép', 'leave', Icons.beach_access, C.amber),
    ('Duyệt nghỉ', 'manageLeave', Icons.task_alt, C.teal),
    ('Mã QR', '6', Icons.qr_code, C.teal),
    ('Bảng lương', '8', Icons.payments, C.violet),
    ('Tài liệu', '5', Icons.folder, C.navy),
    ('Nhân viên', 'employees', Icons.badge, C.teal),
    ('Thông báo', 'notifications', Icons.notifications, C.amber),
    ('Hồ sơ', 'profile', Icons.person, C.violet),
  ],
  'Admin': [
    ('Phân quyền', 'users', Icons.admin_panel_settings, C.navy),
    ('Xếp lịch', 'schedule', Icons.calendar_month, C.navy),
    ('Duyệt nghỉ', 'manageLeave', Icons.task_alt, C.amber),
    ('Tài liệu', '5', Icons.folder, C.teal),
    ('Bảng lương', '8', Icons.payments, C.violet),
    ('Báo cáo', '11', Icons.insights, C.amber),
    ('Thông báo', 'notifications', Icons.notifications, C.teal),
    ('Hồ sơ', 'profile', Icons.person, C.navy),
  ],
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    if (user == null) {
      return const SizedBox.shrink();
    }

    final role = user['role'] as String;
    final manager = role == 'HR' || role == 'Admin';

    final pages = <Widget>[
      Dashboard(
        user: user,
        openUsers: () {
          setState(() => tab = 1);
        },
      ),
      if (manager)
        UsersScreen(
          role: role,
          myId: user['id'],
        ),
      Account(user: user),
    ];

    final selectedTab = tab < pages.length ? tab : 0;

    return Scaffold(
      body: pages[selectedTab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() => tab = index);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Trang chủ',
          ),
          if (manager)
            const NavigationDestination(
              icon: Icon(Icons.group_outlined),
              selectedIcon: Icon(Icons.group),
              label: 'Tài khoản',
            ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Cá nhân',
          ),
        ],
      ),
    );
  }
}

Widget panel(Widget child) {
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

Widget heading(String title) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: C.navy,
      ),
    ),
  );
}

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    required this.user,
    required this.openUsers,
  });

  final Map<String, dynamic> user;
  final VoidCallback openUsers;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  int? remainingDays;
  int? pendingLeaves;
  int? pendingApproval;
  int? unreadCount;

  bool loading = true;
  bool loadFailed = false;

  int requestId = 0;

  String get role => widget.user['role'] as String;

  bool get employee => role == 'Employee';

  bool get hr => role == 'HR';

  bool get admin => role == 'Admin';

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    final currentRequest = ++requestId;

    final client = context.read<AuthProvider>().client;

    final leaveApi = LeaveApi(client);
    final notificationApi = NotificationApi(client);

    int? balance;
    int? personalPending;
    int? approvalPending;
    int? unread;

    bool failed = false;

    if (mounted) {
      setState(() {
        loading = true;
        loadFailed = false;
      });
    }

    Future<void> loadNotifications() async {
      try {
        unread = await notificationApi.getUnreadCount();
      } catch (_) {
        failed = true;
      }
    }

    Future<void> loadBalance() async {
      try {
        final result = await leaveApi.getBalance();
        balance = result.remainingDays;
      } catch (_) {
        failed = true;
      }
    }

    Future<void> loadMyLeaves() async {
      try {
        final leaves = await leaveApi.getMyLeaves();

        personalPending = leaves
            .where((leave) => leave.isPending)
            .length;
      } catch (_) {
        failed = true;
      }
    }

    Future<void> loadApproval() async {
      try {
        final leaves = await leaveApi.getAllLeaves(
          status: LeaveStatus.pending,
        );

        approvalPending = leaves.length;
      } catch (_) {
        failed = true;
      }
    }

    await Future.wait<void>([
      loadNotifications(),
      if (employee || hr) loadBalance(),
      if (employee || hr) loadMyLeaves(),
      if (hr || admin) loadApproval(),
    ]);

    if (!mounted || currentRequest != requestId) {
      return;
    }

    setState(() {
      remainingDays = balance;
      pendingLeaves = personalPending;
      pendingApproval = approvalPending;
      unreadCount = unread;
      loading = false;
      loadFailed = failed;
    });
  }

  Future<void> openPage(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => page,
      ),
    );

    if (!mounted) return;

    if (context.read<AuthProvider>().user == null) {
      return;
    }

    await loadDashboard();
  }

  Future<void> handleAction(Item action) async {
    switch (action.$2) {
      case 'users':
        if (admin) {
          widget.openUsers();
        }
        return;

      case 'schedule':
        await openPage(
          employee
              ? const MyScheduleScreen()
              : const ScheduleManageScreen(),
        );
        return;

      case 'leave':
        if (!employee && !hr) return;

        await openPage(
          MyLeavesScreen(
            createPage: (_) => const CreateLeaveScreen(),
            detailPage: (_, leave) {
              return LeaveDetailScreen(
                leave: leave,
              );
            },
          ),
        );
        return;

      case 'manageLeave':
        if (!hr && !admin) return;

        await openPage(
          const LeaveManageScreen(),
        );
        return;

      case 'employees':
        if (!hr) return;

        await openPage(
          const EmployeesScreen(),
        );
        return;

      case 'notifications':
        await openPage(
          const NotificationsScreen(),
        );
        return;

      case 'profile':
        await openPage(
          ProfileScreen(
            changePasswordPage: (_) =>
            const ChangePasswordScreen(),
          ),
        );
        return;

      default:
        toast(
          context,
          '${action.$1} sẽ có ở Lượt ${action.$2}.',
        );
    }
  }

  String displayNumber(int? value) {
    if (value != null) {
      return value.toString();
    }

    return loading ? '...' : '--';
  }

  Widget buildStatistics(List<Item> items) {
    final width = MediaQuery.sizeOf(context).width;

    return GridView.count(
      crossAxisCount: width > 700 ? 4 : 2,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.35,
      children: [
        for (final item in items)
          panel(
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.$3,
                    color: item.$4,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.$1,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: item.$4,
                    ),
                  ),
                  Text(item.$2),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget buildNotificationButton() {
    final count = unreadCount ?? 0;

    return IconButton(
      tooltip: 'Thông báo',
      onPressed: () {
        openPage(const NotificationsScreen());
      },
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: Colors.red,
        label: Text(
          count > 99 ? '99+' : '$count',
        ),
        child: const Icon(
          Icons.notifications_outlined,
          color: Colors.white,
          size: 30,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;

    final liveStats = <Item>[
      if (employee || hr)
        (
        displayNumber(remainingDays),
        'Ngày phép còn lại',
        Icons.beach_access,
        C.teal,
        ),
      if (employee || hr)
        (
        displayNumber(pendingLeaves),
        'Đơn của tôi chờ duyệt',
        Icons.hourglass_top,
        C.amber,
        ),
      if (hr || admin)
        (
        displayNumber(pendingApproval),
        'Đơn cần duyệt',
        Icons.pending_actions,
        C.violet,
        ),
      (
      displayNumber(unreadCount),
      'Thông báo chưa đọc',
      Icons.notifications,
      C.navy,
      ),
    ];

    final events = employee
        ? [
      (
      'Ca chiều ngày mai',
      '13:00 - 17:00, Văn phòng chính',
      ),
      (
      'Phiếu lương tháng 11',
      'Đã công bố',
      ),
    ]
        : hr
        ? [
      (
      'Lê Thị Bình xin đổi ca',
      'Ca sáng sang ca chiều',
      ),
      (
      'Lịch tuần sau',
      'Còn 4 ca chưa phân công',
      ),
    ]
        : [
      (
      'Tài khoản mới đăng ký',
      'Đang chờ duyệt',
      ),
      (
      'Sao lưu dữ liệu',
      'Hoàn tất lúc 02:00',
      ),
      (
      'Tài liệu nội quy',
      'Cần nạp lại chỉ mục',
      ),
    ];

    return RefreshIndicator(
      onRefresh: loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 20,
              20,
              20,
            ),
            decoration: const BoxDecoration(
              color: C.navy,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${roleNames[role]} · '
                                '${user['department'] ?? 'Chưa xếp phòng ban'}',
                            style: const TextStyle(
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Chào ${user['fullName']}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    buildNotificationButton(),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  employee
                      ? 'Ca hôm nay: 08:00 - 12:00 (minh họa)'
                      : 'Phân bổ ca hôm nay (minh họa)',
                  style: const TextStyle(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const ShiftBand(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading('Nghỉ phép và thông báo'),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(),
                  ),
                buildStatistics(liveStats),
                if (loadFailed)
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Không tải được một số dữ liệu.',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: loadDashboard,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                heading('Thao tác nhanh'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final action
                    in actions[role] ?? const <Item>[])
                      ActionChip(
                        avatar: Icon(
                          action.$3,
                          color: action.$4,
                          size: 20,
                        ),
                        label: Text(action.$1),
                        padding: const EdgeInsets.all(10),
                        backgroundColor: Colors.white,
                        onPressed: () {
                          handleAction(action);
                        },
                      ),
                  ],
                ),
                heading('Số liệu minh họa'),
                buildStatistics(
                  stats[role] ?? const <Item>[],
                ),
                heading(
                  employee
                      ? 'Sắp tới (minh họa)'
                      : 'Cần chú ý (minh họa)',
                ),
                panel(
                  Column(
                    children: [
                      for (final event in events)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.circle,
                            size: 12,
                            color: C.amber,
                          ),
                          title: Text(event.$1),
                          subtitle: Text(event.$2),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Account extends StatelessWidget {
  const Account({
    super.key,
    required this.user,
  });

  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 16),
          const CircleAvatar(
            radius: 44,
            backgroundColor: C.navy,
            child: Icon(
              Icons.person,
              size: 48,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${user['fullName']}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: C.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            roleNames[user['role']] ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 15,
            ),
          ),
          heading('Thông tin tài khoản'),
          panel(
            Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.email_outlined,
                    color: C.navy,
                  ),
                  title: const Text('Email'),
                  subtitle: Text('${user['email'] ?? ''}'),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.badge_outlined,
                    color: C.teal,
                  ),
                  title: const Text('Mã nhân viên'),
                  subtitle: Text(
                    '${user['employeeCode'] ?? 'Chưa có'}',
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: C.violet,
                  ),
                  title: const Text('Vai trò'),
                  subtitle: Text(
                    roleNames[user['role']] ?? '',
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.apartment,
                    color: C.amber,
                  ),
                  title: const Text('Phòng ban'),
                  subtitle: Text(
                    '${user['department'] ?? 'Chưa xếp'}',
                  ),
                ),
              ],
            ),
          ),
          heading('Quản lý cá nhân'),
          panel(
            Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.person_outline,
                    color: C.navy,
                  ),
                  title: const Text('Hồ sơ cá nhân'),
                  subtitle: const Text(
                    'Xem và cập nhật thông tin',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProfileScreen(
                          changePasswordPage: (_) =>
                          const ChangePasswordScreen(),
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.lock_outline,
                    color: C.teal,
                  ),
                  title: const Text('Đổi mật khẩu'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                        const ChangePasswordScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.notifications_outlined,
                    color: C.amber,
                  ),
                  title: const Text('Thông báo'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                        const NotificationsScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () {
              context.read<AuthProvider>().logout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Đăng xuất'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}