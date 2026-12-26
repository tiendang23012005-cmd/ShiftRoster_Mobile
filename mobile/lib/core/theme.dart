import 'package:flutter/material.dart';

class C {
  static const navy = Color(0xFF1E2A52);
  static const amber = Color(0xFFF2A93B);
  static const teal = Color(0xFF1B9C85);
  static const violet = Color(0xFF6A58C4);
  static const bg = Color(0xFFF4F6FB);
}

ThemeData buildTheme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: C.navy, primary: C.navy, surface: Colors.white),
      scaffoldBackgroundColor: C.bg,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: C.bg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );

/// Dải ba ca trong ngày: nhận diện chung của ứng dụng.
class ShiftBand extends StatelessWidget {
  const ShiftBand({super.key});
  @override
  Widget build(BuildContext context) => Row(children: [
        for (final s in const [('Sáng', C.amber), ('Chiều', C.teal), ('Tối', C.violet)])
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(height: 8, decoration: BoxDecoration(color: s.$2, borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 4),
                Text(s.$1, style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ),
      ]);
}

void toast(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
