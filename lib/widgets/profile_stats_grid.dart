import 'package:flutter/material.dart';

class ProfileStatsGrid extends StatelessWidget {
  final int consistentReports;
  final double consistencyRate;
  final String dominantArea;

  const ProfileStatsGrid({
    super.key,
    required this.consistentReports,
    required this.consistencyRate,
    required this.dominantArea,
  });

  String _formatConsistencyRate(double value) {
    final percentage = (value * 100).round();
    return '$percentage%';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Laporan konsisten',
            value: consistentReports.toString(),
            accent: const Color(0xFF34A853),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Tingkat konsistensi',
            value: _formatConsistencyRate(consistencyRate),
            accent: const Color(0xFF1A73E8),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Area utama',
            value: dominantArea,
            accent: const Color(0xFFF29900),
            isCompactText: true,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final bool isCompactText;

  const _StatCard({
    required this.label,
    required this.value,
    required this.accent,
    this.isCompactText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 108,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
            ),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isCompactText ? 13 : 20,
              fontWeight: FontWeight.w700,
              height: 1.1,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}