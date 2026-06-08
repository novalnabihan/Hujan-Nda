//lib/widgets/home_top_bar.dart

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class HomeTopBar extends StatelessWidget {
  final String activeAreaLabel;
  final VoidCallback onProfileTap;
  final VoidCallback onLogoutTap;
  final ValueChanged<String>? onDebugSelected;

  const HomeTopBar({
    super.key,
    required this.activeAreaLabel,
    required this.onProfileTap,
    required this.onLogoutTap,
    this.onDebugSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pantau cuaca sekitar',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  activeAreaLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (kDebugMode) ...[
            PopupMenuButton<String>(
              tooltip: 'Debug menu',
              onSelected: onDebugSelected,
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'seed',
                  child: Text('Generate Seed Cuaca'),
                ),
                PopupMenuItem(
                  value: 'clear',
                  child: Text('Hapus Seed Dummy'),
                ),
                PopupMenuItem(
                  value: 'reset_cooldown',
                  child: Text('Reset Cooldown Saya'),
                ),
              ],
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bug_report_outlined, size: 20),
              ),
            ),
            const SizedBox(width: 8),
          ],
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: Color(0xFF1A73E8),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.person_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onLogoutTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.logout_rounded,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}