import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/api_client.dart';
import 'core/theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/dashboard/screens/home_screen.dart';

void main() => runApp(ChangeNotifierProvider(create: (_) => AuthProvider(ApiClient()), child: const HrShiftApp()));

class HrShiftApp extends StatelessWidget {
  const HrShiftApp({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return MaterialApp(
      // Đổi phiên thì dựng lại Navigator, không còn màn hình cũ
      key: ValueKey(auth.user?['id']),
      title: 'HRShift',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: auth.loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : auth.user == null
              ? const LoginScreen()
              : const HomeScreen(),
    );
  }
}
