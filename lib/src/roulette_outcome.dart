/// 룰렛이 멈춘 결과
sealed class RouletteOutcome<T> {
  const RouletteOutcome();
}

/// 결과와 같은 칸에 멈춤
final class RouletteLanded<T> extends RouletteOutcome<T> {
  const RouletteLanded(this.result, this.index);

  /// onSpinRequested가 돌려준 값
  final T result;

  /// 멈춘 칸 번호
  final int index;
}

/// 결과는 왔지만 칸 목록에 없음
final class RouletteUnmatched<T> extends RouletteOutcome<T> {
  const RouletteUnmatched(this.result, this.landedIndex);

  final T result;

  /// 실제로 멈춘 칸 번호. 칸 경계에 멈췄으면 null
  final int? landedIndex;
}

/// 결과가 null이거나, 요청이 예외·시간 초과로 끝남. 칸 경계에 멈춘다.
final class RouletteFailed<T> extends RouletteOutcome<T> {
  const RouletteFailed([this.error]);

  /// 예외·시간 초과면 그 오류, null 응답이면 null
  final Object? error;
}
