import 'package:flutter/material.dart';
import '../../../core/theme.dart';

class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.title, required this.subtitle, required this.children});
  final String title, subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.navy,
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (Navigator.canPop(context)) const BackButton(color: Colors.white),
                  const Icon(Icons.schedule, color: C.amber),
                  const SizedBox(width: 8),
                  const Text('HRShift', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
                ]),
                const SizedBox(height: 18),
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 16),
                const ShiftBand(),
              ]),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

class Field extends StatefulWidget {
  const Field(this.controller, this.label, this.icon, {super.key, this.secret = false, this.type, this.validator});
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool secret;
  final TextInputType? type;
  final String? Function(String?)? validator;
  @override
  State<Field> createState() => _FieldState();
}

class _FieldState extends State<Field> {
  late bool hidden = widget.secret;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: widget.controller,
          obscureText: hidden,
          keyboardType: widget.type,
          validator: widget.validator ?? (v) => (v == null || v.trim().isEmpty) ? 'Vui lòng nhập ${widget.label.toLowerCase()}' : null,
          decoration: InputDecoration(
            labelText: widget.label,
            prefixIcon: Icon(widget.icon),
            suffixIcon: widget.secret
                ? IconButton(tooltip: 'Hiện/ẩn mật khẩu', icon: Icon(hidden ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => hidden = !hidden))
                : null,
          ),
        ),
      );
}
