import 'dart:math' as math;

import 'package:flutter/painting.dart';

abstract final class SlotPaths {
  /// 원점에서 위쪽을 중심으로 sweepAngle만큼 벌어진 부채꼴
  static Path sector(double radius, double sweepAngle) {
    final circle = Rect.fromCircle(center: Offset.zero, radius: radius);
    if (sweepAngle >= 2 * math.pi - 1e-9) return Path()..addOval(circle);

    return Path()
      ..moveTo(0, 0)
      ..arcTo(circle, -math.pi / 2 - sweepAngle / 2, sweepAngle, false)
      ..close();
  }
}