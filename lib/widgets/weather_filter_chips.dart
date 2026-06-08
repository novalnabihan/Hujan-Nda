//lib/widgets/weather_filter_chips.dart

import 'package:flutter/material.dart';
import '../models/report.dart';

class WeatherFilterChips extends StatelessWidget {
  final List<String> options;
  final String selectedFilter;
  final ValueChanged<String> onSelected;

  const WeatherFilterChips({
    super.key,
    required this.options,
    required this.selectedFilter,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = options[index];
          final isSelected = selectedFilter == option;

          final String label;
          if (option == 'semua') {
            label = 'Semua';
          } else {
            label =
                '${WeatherCondition.getEmoji(option)} ${WeatherCondition.getLabel(option)}';
          }

          return ChoiceChip(
            label: Text(label),
            selected: isSelected,
            onSelected: (_) => onSelected(option),
            selectedColor: const Color(0xFF1A73E8).withOpacity(0.15),
            labelStyle: TextStyle(
              color: isSelected ? const Color(0xFF1A73E8) : Colors.black87,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
            side: BorderSide(
              color:
                  isSelected ? const Color(0xFF1A73E8) : Colors.grey.shade300,
            ),
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }
}