//lib/widgets/cooldown_banner.dart

import 'package:flutter/material.dart';
import 'dart:async';
import '../services/cooldown_service.dart';

class CooldownBanner extends StatefulWidget {
  final Duration initialRemaining;
  final CooldownService cooldownService;
  final VoidCallback onCooldownEnd;

  const CooldownBanner({
    super.key,
    required this.initialRemaining,
    required this.cooldownService,
    required this.onCooldownEnd,
  });

  @override
  State<CooldownBanner> createState() => _CooldownBannerState();
}

class _CooldownBannerState extends State<CooldownBanner> {
  late Duration _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.initialRemaining;
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _remaining = _remaining - const Duration(seconds: 1);
      });

      if (_remaining <= Duration.zero) {
        timer.cancel();
        widget.onCooldownEnd();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.cooldownService.formatRemaining(_remaining);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        border: Border.all(color: Colors.orange.shade200),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, color: Colors.orange.shade700, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Bisa lapor lagi dalam $label',
              style: TextStyle(
                color: Colors.orange.shade800,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}