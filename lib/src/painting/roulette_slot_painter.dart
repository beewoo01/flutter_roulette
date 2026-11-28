import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// 칸 하나를 그릴 때 필요한 정보.
///
/// [RouletteSlotPainter.paintSlot]이 호출될 때 캔버스는
/// - 판 중심이 원점(0, 0)이고
/// - 이 칸의 중앙 방향이 위쪽(-y)이 되도록 회전되어 있다.
/// 즉 칸은 원점에서 위쪽으로 [sweepAngle]만큼 벌어진 부채꼴 영역이다.
@immutable
class RouletteSlotGeometry {
  const RouletteSlotGeometry({
    required this.index,
    required this.count,
    required this.radius,
  });

  final int index;
  final int count;
  final double radius;

  /// 칸 하나의 각도 (라디안)
  double get sweepAngle => 2 * math.pi / count;

  /// 판 기준 칸 중앙 방향 (라디안, 0 = 위쪽, 시계 방향)
  double get centerAngle => index * sweepAngle;
}

/// 룰렛 칸 모양을 그리는 방법. 구현해서 칸 모양을 바꿀 수 있다.
abstract class RouletteSlotPainter {
  const RouletteSlotPainter();

  /// 칸보다 먼저 그린다. 캔버스 원점 = 판 중심.
  void paintBackground(Canvas canvas, double radius) {}

  /// 칸 하나를 그린다. 캔버스 상태는 [RouletteSlotGeometry] 설명 참고.
  void paintSlot(Canvas canvas, RouletteSlotGeometry slot);

  /// 모든 칸을 그린 뒤 그린다 (구분선, 테두리 장식 등). 캔버스 원점 = 판 중심.
  void paintOverlay(Canvas canvas, double radius, int count) {}

  /// 설정값이 바뀌어 다시 그려야 하면 true
  bool shouldRepaint(covariant RouletteSlotPainter oldPainter);
}