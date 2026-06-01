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

  Stream<List<Report>> _getContributorReports() {
    return FirebaseFirestore.instance
        .collection('reports')
        .where('uid', isEqualTo: contributorUid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Report.fromFirestore(doc))
              .toList(),
        );
  }

  int _countThisWeek(List<Report> reports) {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    return reports.where((r) => r.timestamp.isAfter(sevenDaysAgo)).length;
  }

  String _getDominantArea(List<Report> reports) {
    if (reports.isEmpty) return '-';

    final counts = <String, int>{};

    for (final report in reports) {
      counts[report.areaName] = (counts[report.areaName] ?? 0) + 1;
    }

    String dominant = counts.keys.first;
    int maxCount = counts[dominant] ?? 0;

    counts.forEach((area, count) {
      if (count > maxCount) {
        dominant = area;
        maxCount = count;
      }
    });

    return dominant;
  }

  String _getJoinedText(List<Report> reports) {
    if (reports.isEmpty) return 'Kontributor komunitas';

    final oldest = reports
        .map((r) => r.timestamp)
        .reduce((a, b) => a.isBefore(b) ? a : b);

    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];

    return 'Mulai berkontribusi ${months[oldest.month - 1]} ${oldest.year}';
  }

  String _getBadgeLabel(int totalReports) {
    if (totalReports >= 50) return 'Pelapor Aktif';
    if (totalReports >= 10) return 'Kontributor Cuaca';
    return 'Kontributor Baru';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      body: SafeArea(
        child: StreamBuilder<List<Report>>(
          stream: _getContributorReports(),
          builder: (context, snapshot) {
            final reports = snapshot.data ?? [];
            final totalReports = reports.length;
            final reportsThisWeek = _countThisWeek(reports);
            final dominantArea = _getDominantArea(reports);
            final joinedText = _getJoinedText(reports);
            final badgeLabel = _getBadgeLabel(totalReports);

            final displayName = reports.isNotEmpty
                ? reports.first.displayName
                : displayNameFallback;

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
                          reportsThisWeek: reportsThisWeek,
                          dominantArea: dominantArea,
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
        ),
      ),
    );
  }
}