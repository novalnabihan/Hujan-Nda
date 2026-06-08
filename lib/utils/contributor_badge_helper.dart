//lib/utils/contributor_badge_helper.dart

import '../models/contributor_badge.dart';
import '../models/report.dart';

class ContributorBadgeHelper {
  static const ContributorBadge kontributorBaru = ContributorBadge(
    type: ContributorBadgeType.kontributorBaru,
    label: 'Kontributor Baru',
    emoji: '🌱',
    priority: 5,
  );

  static const ContributorBadge kontributorCuaca = ContributorBadge(
    type: ContributorBadgeType.kontributorCuaca,
    label: 'Kontributor Cuaca',
    emoji: '🌦️',
    priority: 2,
  );

  static const ContributorBadge pelaporAktif = ContributorBadge(
    type: ContributorBadgeType.pelaporAktif,
    label: 'Pelapor Aktif',
    emoji: '🏅',
    priority: 1,
  );

  static const ContributorBadge aktifMingguan = ContributorBadge(
    type: ContributorBadgeType.aktifMingguan,
    label: 'Aktif Mingguan',
    emoji: '🔥',
    priority: 3,
  );

  static const ContributorBadge lokalMakassar = ContributorBadge(
    type: ContributorBadgeType.lokalMakassar,
    label: 'Lokal Makassar',
    emoji: '📍',
    priority: 4,
  );

  static List<ContributorBadge> evaluateBadges(List<Report> reports) {
    final badges = <ContributorBadge>[];
    final totalReports = reports.length;
    final reportsThisWeek = _countThisWeek(reports);
    final dominantArea = _getDominantArea(reports);

    if (totalReports >= 1) {
      badges.add(kontributorBaru);
    }

    if (totalReports >= 10) {
      badges.add(kontributorCuaca);
    }

    if (totalReports >= 50) {
      badges.add(pelaporAktif);
    }

    if (reportsThisWeek >= 3) {
      badges.add(aktifMingguan);
    }

    if (dominantArea.toLowerCase().contains('makassar')) {
      badges.add(lokalMakassar);
    }

    badges.sort((a, b) => a.priority.compareTo(b.priority));
    return badges;
  }

  static ContributorBadge? getFeaturedBadge(List<Report> reports) {
    final badges = evaluateBadges(reports);
    if (badges.isEmpty) return null;
    return badges.first;
  }

  static int _countThisWeek(List<Report> reports) {
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    return reports.where((r) => r.timestamp.isAfter(sevenDaysAgo)).length;
  }

  static String _getDominantArea(List<Report> reports) {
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
}