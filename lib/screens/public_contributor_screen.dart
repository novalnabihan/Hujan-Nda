import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/report.dart';
import '../widgets/profile_header_card.dart';
import '../widgets/profile_recent_reports.dart';
import '../widgets/profile_stats_grid.dart';

class PublicContributorScreen extends StatelessWidget {
  final String contributorUid;
  final String displayNameFallback;

  const PublicContributorScreen({
    super.key,
    required this.contributorUid,
    required this.displayNameFallback,
  });

  Stream<DocumentSnapshot<Map<String, dynamic>>> _getContributorProfile() {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(contributorUid)
        .snapshots();
  }

  Stream<List<Report>> _getContributorReports() {
    return FirebaseFirestore.instance
        .collection('reports')
        .where('user_id', isEqualTo: contributorUid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Report.fromFirestore(doc)).toList();
        });
  }

  String _getJoinedText(Map<String, dynamic>? data) {
    final createdAtRaw = data?['created_at'];
    final createdAt = createdAtRaw is Timestamp ? createdAtRaw.toDate() : null;

    if (createdAt == null) return 'Kontributor komunitas';

    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return 'Bergabung ${months[createdAt.month - 1]} ${createdAt.year}';
  }

  String _buildBadgeLabel(Map<String, dynamic>? data) {
    final consistencyRate = (data?['consistency_rate'] as num?)?.toDouble() ?? 0;
    final totalReports = (data?['total_reports'] as num?)?.toInt() ?? 0;

    if (totalReports == 0) {
      return 'Belum ada kontribusi';
    }

    if (consistencyRate >= 0.9) {
      return '🛡️ Sangat Konsisten';
    }

    if (consistencyRate >= 0.7) {
      return '✅ Kontributor Aktif';
    }

    return '🌱 Kontributor Baru';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _getContributorProfile(),
          builder: (context, profileSnapshot) {
            final profileData = profileSnapshot.data?.data();

            final displayName =
                (profileData?['display_name']?.toString().trim().isNotEmpty ==
                    true)
                ? profileData!['display_name'].toString().trim()
                : displayNameFallback;

            final joinedText = _getJoinedText(profileData);
            final badgeLabel = _buildBadgeLabel(profileData);

            final totalReports =
                (profileData?['total_reports'] as num?)?.toInt() ?? 0;

            final dominantArea =
                (profileData?['dominant_area']?.toString().trim().isNotEmpty ==
                    true)
                ? profileData!['dominant_area'].toString().trim()
                : '-';

            final consistencyRate =
                (profileData?['consistency_rate'] as num?)?.toDouble() ?? 0.0;

            return StreamBuilder<List<Report>>(
              stream: _getContributorReports(),
              builder: (context, reportsSnapshot) {
                final reports = reportsSnapshot.data ?? [];

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => Navigator.pop(context),
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black12,
                                          blurRadius: 12,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(Icons.arrow_back_rounded),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Text(
                                    'Kontributor',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            ProfileHeaderCard(
                              displayName: displayName,
                              joinedText: joinedText,
                              badgeLabel: badgeLabel,
                            ),
                            const SizedBox(height: 14),
                            ProfileStatsGrid(
                              totalReports: totalReports,
                              dominantArea: dominantArea,
                              consistencyRate: consistencyRate,
                            ),
                            const SizedBox(height: 14),
                            ProfileRecentReportsCard(reports: reports),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}