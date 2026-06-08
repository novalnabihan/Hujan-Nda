//lib/models/contributor_badge.dart
enum ContributorBadgeType {
  kontributorBaru,
  kontributorCuaca,
  pelaporAktif,
  aktifMingguan,
  lokalMakassar,
}

class ContributorBadge {
  final ContributorBadgeType type;
  final String label;
  final String emoji;
  final int priority;

  const ContributorBadge({
    required this.type,
    required this.label,
    required this.emoji,
    required this.priority,
  });
}