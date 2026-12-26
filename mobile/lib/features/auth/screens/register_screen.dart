import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../providers/auth_provider.dart';
import 'auth_layout.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController(), phone = TextEditingController(), password = TextEditingController(), confirm = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    for (final c in [name, email, phone, password, confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await context.read<AuthProvider>().api.register({'fullName': name.text.trim(), 'email': email.text.trim(), 'phone': phone.text.trim(), 'password': password.text});
      if (!mounted) return;
      toast(context, 'Đăng ký thành công. Vui lòng chờ HR duyệt.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      toast(context, ApiClient.message(e));
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthLayout(title: 'Tạo tài khoản', subtitle: 'HR sẽ duyệt trước khi bạn đăng nhập.', children: [
        Form(
          key: form,
          child: Column(children: [
            Field(name, 'Họ và tên', Icons.person_outline),
            Field(email, 'Email', Icons.mail_outline, type: TextInputType.emailAddress, validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '') ? null : 'Email chưa đúng định dạng'),
            Field(phone, 'Số điện thoại (không bắt buộc)', Icons.phone_outlined, type: TextInputType.phone, validator: (v) => (v ?? '').length > 20 ? 'Tối đa 20 ký tự' : null),
            Field(password, 'Mật khẩu', Icons.lock_outline, secret: true, validator: (v) => (v ?? '').length < 8 ? 'Ít nhất 8 ký tự' : null),
            Field(confirm, 'Nhập lại mật khẩu', Icons.lock_outline, secret: true, validator: (v) => v != password.text ? 'Mật khẩu không khớp' : null),
          ]),
        ),
        FilledButton(onPressed: busy ? null : submit, child: Text(busy ? 'Đang đăng ký...' : 'Đăng ký')),
      ]);
}
