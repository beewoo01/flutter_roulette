import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'roulette_slot_painter.dart';

/// 회전하지 않는 판 그림 (배경 + 칸들). 회전은 바깥에서 Transform으로 한다.
class RouletteFace extends StatelessWidget {
  const RouletteFace({super.key, required this.slotCount, required this.slotPainter}) : assert(slotCount > 0);

  final int slotCount;
  final RouletteSlotPainter slotPainter;

  @override
  Widget build(BuildContext context) {
    // 회전 중 매 프레임 다시 그리지 않도록 별도 레이어로 분리
    return RepaintBoundary(
      child: CustomPaint(
        painter: RouletteFacePainter(slotCount: slotCount, slotPainter: slotPainter),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class RouletteFacePainter extends CustomPainter {
  const RouletteFacePainter({required this.slotCount, required this.slotPainter});

  final int slotCount;
  final RouletteSlotPainter slotPainter;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final sweep = 2 * math.pi / slotCount;

    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2);

    slotPainter.paintBackground(canvas, radius);

    for (var i = 0; i < slotCount; i++) {
      canvas
        ..save()
        ..rotate(i * sweep);
      slotPainter.paintSlot(canvas, RouletteSlotGeometry(index: i, count: slotCount, radius: radius));
      canvas.restore();
    }

    slotPainter.paintOverlay(canvas, radius, slotCount);
    canvas.restore();
  }

  @override
  bool shouldRepaint(RouletteFacePainter oldDelegate) =>
      slotCount != oldDelegate.slotCount ||
      slotPainter.runtimeType != oldDelegate.slotPainter.runtimeType ||
      slotPainter.shouldRepaint(oldDelegate.slotPainter);
}
