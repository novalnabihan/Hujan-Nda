import '../models/contributor_badge.dart';
import '../models/report.dart';

class ContributorBadgeHelper {
  static const ContributorBadge kontributorBaru = ContributorBadge(
    type: ContributorBadgeType.kontributorBaru,
    label: 'Kontributor Baru',
    emoji: '🌱',
    priority: 4,
  );

  static const ContributorBadge kontributorAktif = ContributorBadge(
    type: ContributorBadgeType.pelaporAktif,
    label: 'Kontributor Aktif',
    emoji: '🏅',
    priority: 2,
  );

  static const ContributorBadge pelaporKonsisten = ContributorBadge(
    type: ContributorBadgeType.kontributorCuaca,
    label: 'Pelapor Konsisten',
    emoji: '✅',
    priority: 1,
  );

  static const ContributorBadge lokalMakassar = ContributorBadge(
    type: ContributorBadgeType.lokalMakassar,
    label: 'Lokal Makassar',
    emoji: '📍',
    priority: 3,
  );

  static List<ContributorBadge> evaluateBadges(
    List<Report> reports, {
    double consistencyRate = 0.0,
    int consistentReports = 0,
  }) {
    final badges = <ContributorBadge>[];
    final totalReports = reports.length;
    final dominantArea = _getDominantArea(reports);

    if (totalReports >= 1) {
      badges.add(kontributorBaru);
    }

    if (totalReports >= 20) {
      badges.add(kontributorAktif);
    }

    if (consistentReports >= 5 && consistencyRate >= 0.8) {
      badges.add(pelaporKonsisten);
    }

    if (dominantArea.toLowerCase().contains('makassar')) {
      badges.add(lokalMakassar);
    }

    badges.sort((a, b) => a.priority.compareTo(b.priority));
    return badges;
  }

  static ContributorBadge? getFeaturedBadge(
    List<Report> reports, {
    double consistencyRate = 0.0,
    int consistentReports = 0,
  }) {
    final badges = evaluateBadges(
      reports,
      consistencyRate: consistencyRate,
      consistentReports: consistentReports,
    );

    if (badges.isEmpty) return null;
    return badges.first;
  }

  static String _getDominantArea(List<Report> reports) {
    if (reports.isEmpty) return '-';

    final counts = <String, int>{};

    for (final report in reports) {
      final area = report.areaName.trim();
      if (area.isEmpty) continue;
      counts[area] = (counts[area] ?? 0) + 1;
    }

    if (counts.isEmpty) return '-';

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