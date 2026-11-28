import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'roulette_slot_painter.dart';
import 'slot_paths.dart';

/// 일반 부채꼴 칸 + 칸 사이 구분선
class SectorSlotPainter extends RouletteSlotPainter {
  const SectorSlotPainter({
    this.colors = const [Color(0xFF3949AB), Color(0xFF5C6BC0)],
    this.dividerColor = const Color(0x66FFFFFF),
    this.dividerWidth = 1.5,
  }) : assert(dividerWidth >= 0);

  final List<Color> colors;
  final Color dividerColor;
  final double dividerWidth;

  @override
  void paintSlot(Canvas canvas, RouletteSlotGeometry slot) {
    assert(colors.isNotEmpty, 'colors가 비어 있습니다.');
    canvas.drawPath(
      SlotPaths.sector(slot.radius, slot.sweepAngle),
      Paint()..color = colors[slot.index % colors.length],
    );
  }

  /// 구분선은 모든 칸을 칠한 뒤 한 번에 그린다 (다음 칸이 선을 덮지 않도록)
  @override
  void paintOverlay(Canvas canvas, double radius, int count) {
    if (count < 2 || dividerWidth == 0) return;

    final paint = Paint()
      ..color = dividerColor
      ..strokeWidth = dividerWidth
      ..style = PaintingStyle.stroke;
    final sweep = 2 * math.pi / count;

    for (var i = 0; i < count; i++) {
      final angle = i * sweep - sweep / 2; // i번 칸의 시작 경계 (0 = 위쪽, 시계 방향)
      canvas.drawLine(
        Offset.zero,
        Offset(math.sin(angle) * radius, -math.cos(angle) * radius),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SectorSlotPainter oldPainter) =>
      !listEquals(colors, oldPainter.colors) ||
          dividerColor != oldPainter.dividerColor ||
          dividerWidth != oldPainter.dividerWidth;
}