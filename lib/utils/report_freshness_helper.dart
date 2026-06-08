//lib/utils/report_freshness_helper.dart

import 'package:flutter/material.dart';

class ReportFreshnessHelper {
  static String getStatus(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);

    if (diff.inMinutes < 15) return 'fresh';
    if (diff.inMinutes < 60) return 'normal';
    return 'stale';
  }

  static String getLabel(DateTime timestamp) {
    final status = getStatus(timestamp);

    switch (status) {
      case 'fresh':
        return 'Fresh';
      case 'normal':
        return 'Normal';
      case 'stale':
        return 'Mulai basi';
      default:
        return 'Normal';
    }
  }

  static Color getColor(DateTime timestamp) {
    final status = getStatus(timestamp);

    switch (status) {
      case 'fresh':
        return Colors.green;
      case 'normal':
        return Colors.orange;
      case 'stale':
        return Colors.redAccent;
      default:
        return Colors.grey;
    }
  }

  static String formatRelativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);

    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }

  static Widget buildChip(DateTime timestamp) {
    final color = getColor(timestamp);
    final label = getLabel(timestamp);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}