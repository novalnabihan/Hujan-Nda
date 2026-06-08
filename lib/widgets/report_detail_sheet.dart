//lib/widgets/report_detail_sheet.dart

import 'package:flutter/material.dart';
import '../models/report.dart';
import '../utils/report_freshness_helper.dart';

class ReportDetailSheet extends StatelessWidget {
  final Report report;
  final VoidCallback onContributorTap;

  const ReportDetailSheet({
    super.key,
    required this.report,
    required this.onContributorTap,
  });

  @override
  Widget build(BuildContext context) {
    final relativeTime = ReportFreshnessHelper.formatRelativeTime(
      report.timestamp,
    );

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                WeatherCondition.getEmoji(report.condition),
                style: const TextStyle(fontSize: 40),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      WeatherCondition.getLabel(report.condition),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      report.areaName,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              ReportFreshnessHelper.buildChip(report.timestamp),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Dilaporkan oleh: '),
              GestureDetector(
                onTap: onContributorTap,
                child: Text(
                  report.displayName,
                  style: const TextStyle(
                    color: Color(0xFF1A73E8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Text(relativeTime),
          const SizedBox(height: 8),
          Text(
            'Berlaku hingga: '
            '${report.expiresAt.hour.toString().padLeft(2, '0')}:'
            '${report.expiresAt.minute.toString().padLeft(2, '0')}',
            style: TextStyle(color: Colors.grey[500], fontSize: 12),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
