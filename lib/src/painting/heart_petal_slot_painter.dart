import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'heart_petal_path.dart';
import 'roulette_slot_painter.dart';
import 'slot_paths.dart';

/// 칸마다 하트 꽃잎을 그린다 (뾰족한 끝은 중심, 둥근 쪽은 바깥).
///
/// [colors]를 칸 순서대로 번갈아 쓴다. 칸 수가 홀수이고 색이 2개면
/// 마지막 칸과 0번 칸이 같은 색으로 붙는다. 이때는 색을 3개 이상 넘기면 된다.
class HeartPetalSlotPainter extends RouletteSlotPainter {
  const HeartPetalSlotPainter({
    this.backgroundColor = const Color(0xFFC2185B),
    this.colors = const [Color(0xFFFF8FB1), Color(0xFFFFC1D3)],
    this.petalLengthRatio = 0.9,
    this.fitFactor = 1.0,
  })  : assert(petalLengthRatio > 0 && petalLengthRatio <= 1),
        assert(fitFactor > 0 && fitFactor <= 1);

  final Color backgroundColor;
  final List<Color> colors;

  /// 판 반지름 대비 꽃잎 길이. 칸이 적어 꽃잎이 판 밖으로 나가면 자동으로 줄어든다.
  final double petalLengthRatio;

  /// 1.0 = 옆 꽃잎과 딱 맞닿음. 작을수록 사이가 벌어진다.
  final double fitFactor;

  @override
  void paintBackground(Canvas canvas, double radius) {
    canvas.drawCircle(Offset.zero, radius, Paint()..color = backgroundColor);
  }

  @override
  void paintSlot(Canvas canvas, RouletteSlotGeometry slot) {
    assert(colors.isNotEmpty, 'colors가 비어 있습니다.');
    final paint = Paint()..color = colors[slot.index % colors.length];
    canvas.drawPath(petalPath(slot), paint);
  }

  /// 칸 하나의 꽃잎 경로 (칸이 위를 향한 좌표계)
  Path petalPath(RouletteSlotGeometry slot) {
    // 칸이 2개 이하면 하트 폭 계산(tan)이 성립하지 않아 부채꼴로 대체
    if (slot.count < 3) {
      return SlotPaths.sector(slot.radius * petalLengthRatio, slot.sweepAngle);
    }

    final widthRatio = math.tan(slot.sweepAngle / 2) / HeartPetalPath.spreadRatio * fitFactor;
    final extent = HeartPetalPath.extentRatio(widthRatio);

    // 기본은 반지름 × petalLengthRatio. 칸이 적어 하트가 넓어지면 판 밖으로 나가지 않게 줄인다.
    final length = math.min(slot.radius * petalLengthRatio, slot.radius / extent);
    return HeartPetalPath.build(width: length * widthRatio, length: length);
  }

  @override
  bool shouldRepaint(HeartPetalSlotPainter oldPainter) =>
      backgroundColor != oldPainter.backgroundColor ||
          !listEquals(colors, oldPainter.colors) ||
          petalLengthRatio != oldPainter.petalLengthRatio ||
          fitFactor != oldPainter.fitFactor;
}