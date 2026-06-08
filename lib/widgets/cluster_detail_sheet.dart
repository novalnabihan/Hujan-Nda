//lib/widgets/cluster_detail_sheet.dart


import 'package:flutter/material.dart';
import '../models/report.dart';
import '../utils/report_freshness_helper.dart';

class ClusterDetailSheet extends StatelessWidget {
  final List<Report> reports;
  final String majorityCondition;
  final Color clusterColor;

  const ClusterDetailSheet({
    super.key,
    required this.reports,
    required this.majorityCondition,
    required this.clusterColor,
  });

  @override
  Widget build(BuildContext context) {
    final latestText =
        ReportFreshnessHelper.formatRelativeTime(reports.first.timestamp);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  WeatherCondition.getEmoji(majorityCondition),
                  style: const TextStyle(fontSize: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ringkasan area cluster',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${reports.length} laporan aktif • update terbaru $latestText',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                ReportFreshnessHelper.buildChip(reports.first.timestamp),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: clusterColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'Mayoritas ${WeatherCondition.getLabel(majorityCondition)}',
                style: TextStyle(
                  color: clusterColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Laporan terbaru',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: reports.length > 5 ? 5 : reports.length,
                separatorBuilder: (_, __) => const Divider(height: 16),
                itemBuilder: (context, index) {
                  final report = reports[index];
                  final timeText =
                      ReportFreshnessHelper.formatRelativeTime(report.timestamp);

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        WeatherCondition.getEmoji(report.condition),
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    WeatherCondition.getLabel(report.condition),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ReportFreshnessHelper.buildChip(
                                  report.timestamp,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              report.areaName,
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                            Text(
                              '$timeText • ${report.displayName}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}