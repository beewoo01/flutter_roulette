import 'package:flutter/foundation.dart';

/// itemBuilder에 전달되는 칸 정보
@immutable
class RouletteSlotDetails {
  const RouletteSlotDetails({
    required this.index,
    required this.count,
    required this.scale,
  });

  final int index;
  final int count;

  /// 판 크기 ÷ 300. 글자 크기 등을 판 크기에 비례시킬 때 쓴다.
  final double scale;
}

/// centerBuilder에 전달되는 가운데 버튼 정보
@immutable
class RouletteCenterDetails {
  const RouletteCenterDetails({
    required this.diameter,
    required this.scale,
    required this.enabled,
    required this.isSpinning,
    required this.isLoading,
  });

  final double diameter;

  /// 판 크기 ÷ 300
  final double scale;

  final bool enabled;
  final bool isSpinning;
  final bool isLoading;
}
