//lib/widgets/area_summary_card.dart

import 'package:flutter/material.dart';
import '../models/report.dart';
import '../utils/report_freshness_helper.dart';

class AreaSummaryCard extends StatelessWidget {
  final List<Report> reports;
  final String selectedFilter;
  final String currentAreaLabel;
  final String majorityCondition;
  final String latestUpdateText;
  final Color summaryColor;
  final DateTime? latestTimestamp;

  const AreaSummaryCard({
    super.key,
    required this.reports,
    required this.selectedFilter,
    required this.currentAreaLabel,
    required this.majorityCondition,
    required this.latestUpdateText,
    required this.summaryColor,
    required this.latestTimestamp,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: reports.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedFilter == 'semua'
                      ? 'Belum ada laporan aktif di area $currentAreaLabel'
                      : 'Belum ada laporan ${WeatherCondition.getLabel(selectedFilter).toLowerCase()} di area $currentAreaLabel',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Coba filter lain, cari area lain, atau jadi yang pertama melaporkan.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        '${reports.length} laporan aktif di area $currentAreaLabel',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (latestTimestamp != null)
                      ReportFreshnessHelper.buildChip(latestTimestamp!),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: summaryColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${WeatherCondition.getEmoji(majorityCondition)} Mayoritas ${WeatherCondition.getLabel(majorityCondition)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: summaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Update terbaru $latestUpdateText',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[700],
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}