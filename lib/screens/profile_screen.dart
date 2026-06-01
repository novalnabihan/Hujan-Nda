import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/report.dart';
import '../services/auth_service.dart';
import '../widgets/profile_action_section.dart';
import '../widgets/profile_header_card.dart';
import '../widgets/profile_recent_reports.dart';
import '../widgets/profile_stats_grid.dart';

class ProfileScreen extends StatelessWidget {
  ProfileScreen({super.key});

  final AuthService _authService = AuthService();
  final User? _user = FirebaseAuth.instance.currentUser;

  Stream<List<Report>> _getMyReports() {
    final uid = _user?.uid;
    if (uid == null) return Stream.value([]);

    return FirebaseFirestore.instance
        .collection('reports')
        .where('uid', isEqualTo: uid)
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

  String _getJoinedText() {
    final createdAt = _user?.metadata.creationTime;
    if (createdAt == null) return 'Baru bergabung';

    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];

    return 'Bergabung ${months[createdAt.month - 1]} ${createdAt.year}';
  }

  String _getBadgeLabel(int totalReports) {
    if (totalReports >= 50) return 'Pelapor Aktif';
    if (totalReports >= 10) return 'Kontributor Cuaca';
    return 'Kontributor Baru';
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        (_user?.displayName != null && _user!.displayName!.trim().isNotEmpty)
            ? _user!.displayName!.trim()
            : 'Pengguna RainCheck';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      body: SafeArea(
        child: StreamBuilder<List<Report>>(
          stream: _getMyReports(),
          builder: (context, snapshot) {
            final reports = snapshot.data ?? [];
            final totalReports = reports.length;
            final reportsThisWeek = _countThisWeek(reports);
            final dominantArea = _getDominantArea(reports);
            final badgeLabel = _getBadgeLabel(totalReports);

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
                                'Profil saya',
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
                          joinedText: _getJoinedText(),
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
                        const SizedBox(height: 14),
                        ProfileActionSection(
                          onLogoutTap: () async {
                            await _authService.signOut();
                            if (context.mounted) {
                              Navigator.pop(context);
                            }
                          },
                        ),
                        const SizedBox(height: 20),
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