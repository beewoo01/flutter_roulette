import 'dart:math' as math;

import 'package:flutter/animation.dart';

/// 룰렛 감속에 쓰는 곡선.
///
/// 등속 회전에서 감속으로 넘어갈 때 속도가 튀지 않으려면
/// 곡선의 시작 기울기(t = 0에서의 미분값)를 알아야 한다.
abstract class RouletteDecelerationCurve extends Curve {
  const RouletteDecelerationCurve();

  /// t = 0에서의 기울기
  double get initialSlope;
}

/// `1 - (1 - t)^power` 형태의 감속 곡선.
///
/// - power 3: 정확한 easeOutCubic (`Curves.easeOutCubic`은 베지어 근사라 시작 기울기가 약 2.84)
/// - power 4: easeOutQuart, power 5: easeOutQuint
class EaseOutCurve extends RouletteDecelerationCurve {
  const EaseOutCurve({this.power = 3})
      : assert(power > 1, 'power가 1 이하면 끝에서 속도가 0이 되지 않습니다.');

  final double power;

  @override
  double transformInternal(double t) => 1 - math.pow(1 - t, power).toDouble();

  @override
  double get initialSlope => power;
}
