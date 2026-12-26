import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../providers/auth_provider.dart';
import 'auth_layout.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await context.read<AuthProvider>().login(email.text.trim(), password.text);
    } catch (e) {
      if (mounted) toast(context, ApiClient.message(e));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => AuthLayout(title: 'Đăng nhập', subtitle: 'Xem ca làm, chấm công và nghỉ phép của bạn.', children: [
        Form(
          key: form,
          child: Column(children: [
            Field(email, 'Email', Icons.mail_outline, type: TextInputType.emailAddress),
            Field(password, 'Mật khẩu', Icons.lock_outline, secret: true),
          ]),
        ),
        const SizedBox(height: 6),
        FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'Đang đăng nhập...' : 'Đăng nhập')),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
          child: const Text('Chưa có tài khoản? Đăng ký'),
        ),
      ]);
}
