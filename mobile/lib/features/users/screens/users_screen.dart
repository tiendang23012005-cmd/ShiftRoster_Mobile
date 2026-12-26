import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.role, required this.myId});
  final String role;
  final int myId;
  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  List items = [];
  int page = 1, total = 0;
  bool loading = true;
  String? error;
  late final client = context.read<AuthProvider>().client;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load([int p = 1]) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await client.dio.get('/users', queryParameters: {'page': p});
      items = r.data['items'];
      total = r.data['total'];
      page = p;
    } catch (e) {
      error = ApiClient.message(e);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> change(int id, String field, String value) async {
    try {
      await client.dio.put('/users/$id/$field', data: {field: value});
      if (mounted) await load(page);
    } catch (e) {
      if (mounted) toast(context, ApiClient.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(error!), TextButton(onPressed: load, child: const Text('Thử lại'))]));
    }
    final admin = widget.role == 'Admin';
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => load(page),
        child: ListView(padding: const EdgeInsets.all(12), children: [
          Padding(padding: const EdgeInsets.all(8), child: Text('Tài khoản ($total)', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: C.navy))),
          for (final u in items)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: u['status'] == 'Active' ? C.teal : u['status'] == 'Pending' ? C.amber : C.violet,
                  child: Icon(u['status'] == 'Active' ? Icons.check : u['status'] == 'Pending' ? Icons.hourglass_top : Icons.lock, color: Colors.white),
                ),
                title: Text(u['fullName']),
                subtitle: Text('${u['email']}\n${u['role']} · ${u['status'] == 'Active' ? 'Đang hoạt động' : u['status'] == 'Pending' ? 'Chờ duyệt' : 'Đã khóa'}'),
                isThreeLine: true,
                trailing: u['id'] == widget.myId || (!admin && u['role'] != 'Employee')
                    ? null
                    : PopupMenuButton<(String, String)>(
                        onSelected: (v) => change(u['id'], v.$1, v.$2),
                        itemBuilder: (_) => [
                          if (u['status'] != 'Active') const PopupMenuItem(value: ('status', 'Active'), child: Text('Duyệt / mở khóa')),
                          if (u['status'] != 'Locked') const PopupMenuItem(value: ('status', 'Locked'), child: Text('Khóa tài khoản')),
                          if (admin)
                            for (final r in ['Employee', 'HR', 'Admin'])
                              if (r != u['role']) PopupMenuItem(value: ('role', r), child: Text('Đổi vai trò: $r')),
                        ],
                      ),
              ),
            ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(tooltip: 'Trang trước', onPressed: page > 1 ? () => load(page - 1) : null, icon: const Icon(Icons.chevron_left)),
            Text('Trang $page'),
            IconButton(tooltip: 'Trang sau', onPressed: page * 20 < total ? () => load(page + 1) : null, icon: const Icon(Icons.chevron_right)),
          ]),
        ]),
      ),
    );
  }
}
