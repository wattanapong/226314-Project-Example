import 'package:flutter/material.dart';

/// ดวงตราประทับแสดงความคืบหน้าของรอบปัจจุบัน
/// - pointsRequired ≤ 20 → วาดเป็นวงกลมทีละดวง (Wrap)
/// - มากกว่านั้น → แถบ LinearProgressIndicator
class StampProgress extends StatelessWidget {
  const StampProgress({super.key, required this.pointsInRound, required this.pointsRequired, this.size = 26});

  final int pointsInRound;
  final int pointsRequired;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (pointsRequired > 20) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(value: pointsInRound / pointsRequired, minHeight: 12),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < pointsRequired; i++)
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < pointsInRound ? scheme.primary : Colors.transparent,
              border: Border.all(color: scheme.primary, width: 2),
            ),
            child: i < pointsInRound ? Icon(Icons.check, size: size * 0.6, color: scheme.onPrimary) : null,
          ),
      ],
    );
  }
}
