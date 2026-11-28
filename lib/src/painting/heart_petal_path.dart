import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// 하트 꽃잎 모양. 뾰족한 끝은 원점(판 중심), 둥근 쪽은 위쪽(바깥).
///
/// 좌표는 모두 0 ~ 1 비율
/// - x: 0 = 왼쪽 끝, 0.5 = 가운데, 1 = 오른쪽 끝
/// - y: 0 = 바깥쪽 끝, 1 = 뾰족한 끝
/// 왼쪽 절반만 정의하고 오른쪽은 x를 (1 - x)로 뒤집어 그린다.
abstract final class HeartPetalPath {
  /// 위쪽 가운데 오목한 홈. y를 키우면 홈이 깊어진다.
  static const Offset _groove = Offset(0.5, 0.09);

  /// 볼록한 부분 제어점 1 (홈에서 나가는 방향)
  static const Offset _lobeControl1 = Offset(0.35, -0.08);

  /// 볼록한 부분 제어점 2 (왼쪽 끝으로 들어오는 방향)
  static const Offset _lobeControl2 = Offset(-0.1, -0.02);

  /// 볼록한 부분이 끝나는 왼쪽 끝 = 하트가 옆으로 가장 넓은 지점
  static const Offset _lobeEnd = Offset(0, 0.3);

  /// 뾰족한 끝
  static const Offset _tip = Offset(0.5, 1);

  /// 폭 = 길이일 때, 가장 넓은 지점의 (반폭 ÷ 중심까지 거리).
  /// 기존 코드의 0.5 / 0.7을 [_lobeEnd]에서 계산하도록 바꿔, 좌표를 고쳐도 자동으로 맞는다.
  static double get spreadRatio => 0.5 / (1 - _lobeEnd.dy);

  /// widthRatio(폭 ÷ 길이)일 때, 중심에서 가장 먼 점까지 거리 ÷ 길이.
  /// 아래쪽 직선은 중심에 가까워지기만 하므로 볼록한 곡선만 확인하면 된다.
  static double extentRatio(double widthRatio) {
    const steps = 128;
    var maxSquared = 0.0;
    for (var i = 0; i <= steps; i++) {
      final p = _lobePoint(i / steps);
      final dx = (0.5 - p.dx) * widthRatio;
      final dy = 1 - p.dy;
      maxSquared = math.max(maxSquared, dx * dx + dy * dy);
    }
    return math.sqrt(maxSquared);
  }

  static Path build({required double width, required double length}) {
    Offset p(Offset o) => Offset((o.dx - 0.5) * width, (o.dy - 1) * length);
    Offset mirror(Offset o) => Offset(1 - o.dx, o.dy);

    final groove = p(_groove);
    final c1 = p(_lobeControl1);
    final c2 = p(_lobeControl2);
    final lobeEnd = p(_lobeEnd);
    final tip = p(_tip);
    final c2Mirror = p(mirror(_lobeControl2));
    final c1Mirror = p(mirror(_lobeControl1));
    final lobeEndMirror = p(mirror(_lobeEnd));

    return Path()
      ..moveTo(groove.dx, groove.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, lobeEnd.dx, lobeEnd.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(lobeEndMirror.dx, lobeEndMirror.dy)
      ..cubicTo(c2Mirror.dx, c2Mirror.dy, c1Mirror.dx, c1Mirror.dy, groove.dx, groove.dy)
      ..close();
  }

  /// 홈 → 왼쪽 끝 3차 베지어 위의 점
  static Offset _lobePoint(double t) {
    final u = 1 - t;
    return _groove * (u * u * u) +
        _lobeControl1 * (3 * u * u * t) +
        _lobeControl2 * (3 * u * t * t) +
        _lobeEnd * (t * t * t);
  }
}