import 'dart:math' as math;

/// 룰렛 각도 계산 (모두 순수 함수, 단위는 바퀴)
///
/// 좌표 규칙
/// - 바늘은 위쪽(0)에 고정
/// - i번 칸의 중앙은 판 기준 i / count 위치 (시계 방향)
/// - 판을 rotation만큼 돌리면 i번 칸 중앙은 i / count + rotation 으로 이동
///   → i번 칸이 바늘 아래 오려면 rotation ≡ -i / count
abstract final class RouletteMath {
  /// index 칸 중앙에서 칸 폭의 ±jitterRatio 안으로 흔들린 정지 위치 (0 이상 1 미만)
  static double landingTurn({
    required int index,
    required int count,
    required double jitterRatio,
    required math.Random random,
  }) {
    assert(count > 0 && index >= 0 && index < count);
    assert(jitterRatio >= 0 && jitterRatio < 0.5);

    final slot = 1 / count;
    final jitter = (random.nextDouble() * 2 - 1) * jitterRatio * slot;
    return (-index * slot + jitter) % 1;
  }

  /// 마지막 칸과 0번 칸의 경계 (실패 시 어느 칸도 당첨처럼 보이지 않게)
  static double boundaryTurn(int count) => (0.5 / count) % 1;

  /// 현재 회전값에서 최소 minExtraTurns 이상 더 돈 뒤 landingTurn에 멈추는 최종 회전값
  static double stopRotation({
    required double current,
    required double landingTurn,
    required double minExtraTurns,
  }) {
    final minEnd = current + minExtraTurns;
    var end = minEnd.floorToDouble() + landingTurn;
    if (end < minEnd) end += 1;
    return end;
  }

  /// 등속 회전 속도와 감속 시작 속도가 같아지는 감속 시간
  ///
  /// 등속 속도 v = 1 / turnDuration
  /// 감속 시작 속도 = initialSlope × distance / T
  /// 두 값을 같게 놓으면 T = initialSlope × distance × turnDuration
  static Duration decelerationDuration({
    required double distance,
    required Duration turnDuration,
    required double initialSlope,
  }) {
    final micros = initialSlope * distance * turnDuration.inMicroseconds;
    return Duration(microseconds: micros.round());
  }

  /// 결과와 같은 칸 중 하나를 무작위로 선택. 없으면 null
  static int? matchIndex<T>({
    required List<T> items,
    required T result,
    required bool Function(T a, T b) equals,
    required math.Random random,
  }) {
    final matches = [
      for (var i = 0; i < items.length; i++)
        if (equals(items[i], result)) i,
    ];
    if (matches.isEmpty) return null;
    return matches[random.nextInt(matches.length)];
  }
}