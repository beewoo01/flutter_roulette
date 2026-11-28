part of 'roulette_wheel.dart';

abstract interface class _RouletteSpinner<T> {
  Future<RouletteOutcome<T>?> spin();
}

/// 버튼 탭 말고 바깥에서 룰렛을 돌릴 때 쓴다.
///
/// 하나의 RouletteWheel에만 연결할 수 있고, dispose는 만든 쪽에서 한다.
class RouletteController<T> extends ChangeNotifier {
  _RouletteSpinner<T>? _spinner;
  bool _isSpinning = false;

  /// RouletteWheel에 연결되어 있는지
  bool get isAttached => _spinner != null;

  bool get isSpinning => _isSpinning;

  /// 룰렛을 돌린다. 멈춘 결과로 완료된다.
  ///
  /// 연결 전, 비활성, 로딩 중, 이미 회전 중이면 즉시 null.
  /// 회전 중 위젯이 사라지면 null로 완료된다.
  Future<RouletteOutcome<T>?> spin() => _spinner?.spin() ?? Future.value();

  void _attach(_RouletteSpinner<T> spinner) {
    assert(
      _spinner == null || identical(_spinner, spinner),
      'RouletteController는 하나의 RouletteWheel에만 연결할 수 있습니다.',
    );
    _spinner = spinner;
  }

  void _detach(_RouletteSpinner<T> spinner) {
    if (!identical(_spinner, spinner)) return;
    _spinner = null;
    // 위젯 트리 정리 중일 수 있어 알림 없이 값만 되돌린다
    _isSpinning = false;
  }

  void _setSpinning(bool value) {
    if (_isSpinning == value) return;
    _isSpinning = value;
    notifyListeners();
  }
}
