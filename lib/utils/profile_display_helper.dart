// lib/utils/profile_display_helper.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/report.dart';
import 'contributor_badge_helper.dart';

class ProfileDisplayHelper {
  static String getJoinedText(
    Map<String, dynamic>? data, {
    String fallback = 'Baru bergabung',
  }) {
    final createdAtRaw = data?['created_at'];
    final createdAt = createdAtRaw is Timestamp ? createdAtRaw.toDate() : null;

    if (createdAt == null) return fallback;

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];

    return 'Bergabung ${months[createdAt.month - 1]} ${createdAt.year}';
  }

  static String getBadgeLabel(List<Report> reports) {
    final featured = ContributorBadgeHelper.getFeaturedBadge(reports);
    if (featured == null) return 'Belum ada kontribusi';
    return '${featured.emoji} ${featured.label}';
  }
}