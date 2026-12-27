import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';

/// Gradient welcome card at the top of the home screen.
class GreetingBanner extends StatelessWidget {
  const GreetingBanner({super.key, required this.name, required this.detail});
  final String name;
  final String detail;

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.deepBlue, AppColors.tealAccent],
        ),
        boxShadow: [
          BoxShadow(
              color: AppColors.deepBlue.withAlpha(70),
              blurRadius: 24,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: white.withAlpha(50),
          child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
              style: const TextStyle(
                  color: white, fontSize: 24, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(DateFormat('EEEE, d MMMM').format(DateTime.now()),
                  style: TextStyle(color: white.withAlpha(210))),
              Text('Hello, $name',
                  style: const TextStyle(
                      color: white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              Text(detail, style: TextStyle(color: white.withAlpha(210))),
            ],
          ),
        ),
      ]),
    );
  }
}
