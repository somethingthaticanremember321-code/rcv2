import 'dart:math';
import 'package:flutter/material.dart';

class GaugePainter extends CustomPainter {
  final double progress; // 0.0 to 1.0
  final Color activeColor;
  final Color inactiveColor;

  GaugePainter({required this.progress, required this.activeColor, required this.inactiveColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2;
    
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 24
      ..strokeCap = StrokeCap.round;

    final int totalSegments = 8;
    final double gapAngle = 0.1; 
    final double totalSweep = pi; // 180 degrees
    final double segmentSweep = (totalSweep - (gapAngle * (totalSegments - 1))) / totalSegments;

    double startAngle = pi; // Start from left

    for (int i = 0; i < totalSegments; i++) {
      final double segmentEnd = (i + 1) / totalSegments;
      if (progress >= segmentEnd) {
        paint.color = activeColor;
      } else {
        paint.color = inactiveColor;
      }
      
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        segmentSweep,
        false,
        paint,
      );
      
      startAngle += segmentSweep + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
