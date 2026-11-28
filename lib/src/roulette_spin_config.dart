import 'package:flutter/foundation.dart';

import 'math/ease_out_curve.dart';

/// 결과가 칸 목록에 없을 때 어디에 멈출지
enum UnmatchedResultPolicy {
  /// 아무 칸에나 멈춘다 (기존 동작). 화면에 보이는 칸과 실제 결과가 다를 수 있다.
  randomSlot,

  /// 칸 경계에 멈춘다. 어느 칸도 당첨처럼 보이지 않는다.
  boundary,
}

/// 회전·감속 설정
@immutable
class RouletteSpinConfig {
  const RouletteSpinConfig({
    this.turnDuration = const Duration(milliseconds: 600),
    this.minSpinDuration = const Duration(milliseconds: 1500),
    this.minExtraTurns = 1.5,
    this.landingJitter = 0.3,
    this.decelerationCurve = const EaseOutCurve(),
    this.requestTimeout,
    this.unmatchedPolicy = UnmatchedResultPolicy.randomSlot,
  })  : assert(minExtraTurns >= 0),
        assert(landingJitter >= 0 && landingJitter < 0.5);

  /// 결과를 기다리는 동안 한 바퀴 도는 시간
  final Duration turnDuration;

  /// 결과가 빨리 와도 최소한 도는 시간
  final Duration minSpinDuration;

  /// 감속하면서 최소한 더 도는 바퀴 수
  final double minExtraTurns;

  /// 칸 중앙에서 칸 폭의 ±이 비율 안으로 흔들려 멈춘다 (0.5 미만이어야 칸 안)
  final double landingJitter;

  /// 감속 곡선. 시작 기울기를 알아야 등속 회전과 끊김 없이 이어진다.
  final RouletteDecelerationCurve decelerationCurve;

  /// 결과 요청 제한 시간. 넘으면 실패로 처리한다. null이면 무제한.
  final Duration? requestTimeout;

  final UnmatchedResultPolicy unmatchedPolicy;
}
