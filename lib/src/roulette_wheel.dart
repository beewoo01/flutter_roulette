import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'math/roulette_math.dart';
import 'painting/heart_petal_slot_painter.dart';
import 'painting/roulette_face.dart';
import 'painting/roulette_slot_painter.dart';
import 'roulette_details.dart';
import 'roulette_outcome.dart';
import 'roulette_spin_config.dart';
import 'widgets/default_center_button.dart';
import 'widgets/default_needle.dart';

part 'roulette_controller.dart';

typedef RouletteItemBuilder<T> = Widget Function(
  BuildContext context,
  T item,
  RouletteSlotDetails slot,
);

typedef RouletteCenterBuilder = Widget Function(
  BuildContext context,
  RouletteCenterDetails details,
);

typedef RouletteNeedleBuilder = Widget Function(BuildContext context, Size size);

/// 결과를 비동기로 받아, 기다리는 동안 돌다가 결과 칸에 감속해 멈추는 룰렛.
///
/// 회전 흐름
/// 1. 가운데 버튼 탭(또는 [RouletteController.spin]) → 즉시 일정 속도로 회전
/// 2. [onSpinRequested]로 결과 요청. 결과와 [RouletteSpinConfig.minSpinDuration]을 함께 기다림
/// 3. 결과 칸으로 감속해 멈춘 뒤 [onCompleted] 호출
///
/// 결과가 null이거나 요청이 실패하면 칸 경계에 멈춰 당첨으로 착각하지 않게 한다.
class RouletteWheel<T> extends StatefulWidget {
  const RouletteWheel({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.onSpinRequested,
    this.onCompleted,
    this.onTapDisabled,
    this.onError,
    this.controller,
    this.enabled = true,
    this.isLoading = false,
    this.size = referenceSize,
    this.spinConfig = const RouletteSpinConfig(),
    this.slotPainter = const HeartPetalSlotPainter(),
    this.centerBuilder,
    this.needleBuilder,
    this.itemEquals,
    this.placeholderSlotCount = 6,
    this.labelInset = 0.11,
    this.centerDiameterFactor = 0.267,
  })  : assert(size > 0),
        assert(placeholderSlotCount > 0);

  /// 글자 크기 등의 비율 기준이 되는 판 크기
  static const double referenceSize = 300;

  /// 칸 목록 (0번 칸이 처음에 바늘 아래, 시계 방향으로 이어짐)
  final List<T> items;

  /// 칸 안에 표시할 내용
  final RouletteItemBuilder<T> itemBuilder;

  /// 멈출 결과를 돌려준다. 실패하면 null을 돌려주거나 예외를 던진다.
  final Future<T?> Function() onSpinRequested;

  /// 멈춘 뒤 호출
  final ValueChanged<RouletteOutcome<T>>? onCompleted;

  /// [enabled]가 false일 때 가운데 버튼을 탭하면 호출
  final VoidCallback? onTapDisabled;

  /// 결과 요청이 예외·시간 초과로 끝나면 호출 (로그용)
  final void Function(Object error, StackTrace stackTrace)? onError;

  final RouletteController<T>? controller;

  /// 회전을 시작할 수 있는지
  final bool enabled;

  /// true면 자리 표시용 칸만 그리고 내용은 숨긴다
  final bool isLoading;

  final double size;
  final RouletteSpinConfig spinConfig;
  final RouletteSlotPainter slotPainter;

  /// 가운데 버튼 모양. 탭 처리는 RouletteWheel이 한다.
  final RouletteCenterBuilder? centerBuilder;

  /// 바늘 모양. 주어진 크기 안에 그린다.
  final RouletteNeedleBuilder? needleBuilder;

  /// 결과와 칸이 같은지 비교. 기본은 ==
  final bool Function(T a, T b)? itemEquals;

  /// 로딩 중 그릴 칸 수
  final int placeholderSlotCount;

  /// 판 가장자리에서 칸 내용까지 거리 (판 크기 대비 비율)
  final double labelInset;

  /// 가운데 버튼 지름 (판 크기 대비 비율)
  final double centerDiameterFactor;

  @override
  State<RouletteWheel<T>> createState() => _RouletteWheelState<T>();
}

class _RouletteWheelState<T> extends State<RouletteWheel<T>>
    with SingleTickerProviderStateMixin
    implements _RouletteSpinner<T> {
  /// 바늘 높이 ÷ 폭
  static const double _needleAspectRatio = 2.0;

  /// 판 크기 대비 바늘 폭
  static const double _needleWidthFactor = 0.07;

  /// 바늘 아래쪽이 가운데 버튼과 겹치는 비율 (바늘 높이 기준)
  static const double _needleOverlap = 0.3;

  /// 값의 단위는 바퀴(turns). 범위 제한 없이 누적된다.
  late final AnimationController _rotation = AnimationController.unbounded(vsync: this);
  final math.Random _random = math.Random();
  bool _isSpinning = false;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(this);
  }

  @override
  void didUpdateWidget(RouletteWheel<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach(this);
      widget.controller?._attach(this);
      widget.controller?._setSpinning(_isSpinning);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(this);
    _rotation.dispose();
    super.dispose();
  }

  void _onCenterTap() {
    if (!widget.enabled) {
      widget.onTapDisabled?.call();
      return;
    }
    spin();
  }

  @override
  Future<RouletteOutcome<T>?> spin() async {
    if (_isSpinning || !widget.enabled || widget.isLoading || widget.items.isEmpty) {
      return null;
    }

    // 회전 중 items가 바뀌어도 칸 번호가 어긋나지 않도록 시작 시점 목록으로 고정
    final items = List<T>.unmodifiable(widget.items);
    final config = widget.spinConfig;
    _updateSpinning(true);

    // 1) 결과를 기다리는 동안 등속 회전
    _rotation.animateWith(
      _ConstantVelocitySimulation(
        start: _rotation.value,
        velocity: Duration.microsecondsPerSecond / config.turnDuration.inMicroseconds,
      ),
    );

    // 2) 결과 요청 + 최소 회전 시간
    final response = await _requestResult(config);
    if (!mounted) return null;

    // 3) 현재 위치에서 감속해 멈춤
    final (landingTurn, outcome) = _resolve(items, response, config);
    final current = _rotation.value;
    _rotation.stop();

    final end = RouletteMath.stopRotation(
      current: current,
      landingTurn: landingTurn,
      minExtraTurns: config.minExtraTurns,
    );
    final duration = RouletteMath.decelerationDuration(
      distance: end - current,
      turnDuration: config.turnDuration,
      initialSlope: config.decelerationCurve.initialSlope,
    );

    try {
      await _rotation
          .animateTo(end, duration: duration, curve: config.decelerationCurve)
          .orCancel;
    } on TickerCanceled {
      // 위젯이 사라지며 애니메이션이 취소됨
      if (mounted) _updateSpinning(false);
      return null;
    }
    if (!mounted) return null;

    _updateSpinning(false);
    widget.onCompleted?.call(outcome);
    return outcome;
  }

  Future<({T? value, Object? error})> _requestResult(RouletteSpinConfig config) async {
    var request = Future<T?>.sync(widget.onSpinRequested);
    final timeout = config.requestTimeout;
    if (timeout != null) request = request.timeout(timeout);

    try {
      final results = await Future.wait<Object?>([
        request,
        Future<void>.delayed(config.minSpinDuration),
      ]);
      return (value: results.first as T?, error: null);
    } catch (error, stackTrace) {
      // 예외로 끝나도 판이 계속 돌지 않도록 실패로 처리
      widget.onError?.call(error, stackTrace);
      return (value: null, error: error);
    }
  }

  /// 멈출 위치(0 이상 1 미만 바퀴)와 결과
  (double, RouletteOutcome<T>) _resolve(
    List<T> items,
    ({T? value, Object? error}) response,
    RouletteSpinConfig config,
  ) {
    final count = items.length;
    final result = response.value;

    if (result == null) {
      return (RouletteMath.boundaryTurn(count), RouletteFailed<T>(response.error));
    }

    final index = RouletteMath.matchIndex(
      items: items,
      result: result,
      equals: widget.itemEquals ?? _defaultEquals,
      random: _random,
    );
    if (index != null) {
      return (_landingTurn(index, count, config), RouletteLanded<T>(result, index));
    }

    switch (config.unmatchedPolicy) {
      case UnmatchedResultPolicy.randomSlot:
        final landed = _random.nextInt(count);
        return (_landingTurn(landed, count, config), RouletteUnmatched<T>(result, landed));
      case UnmatchedResultPolicy.boundary:
        return (RouletteMath.boundaryTurn(count), RouletteUnmatched<T>(result, null));
    }
  }

  double _landingTurn(int index, int count, RouletteSpinConfig config) {
    return RouletteMath.landingTurn(
      index: index,
      count: count,
      jitterRatio: config.landingJitter,
      random: _random,
    );
  }

  static bool _defaultEquals(Object? a, Object? b) => a == b;

  void _updateSpinning(bool value) {
    setState(() => _isSpinning = value);
    widget.controller?._setSpinning(value);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final scale = size / RouletteWheel.referenceSize;
    final showItems = !widget.isLoading && widget.items.isNotEmpty;
    final slotCount = showItems ? widget.items.length : widget.placeholderSlotCount;

    final centerDiameter = size * widget.centerDiameterFactor;
    final needleWidth = size * _needleWidthFactor;
    final needleSize = Size(needleWidth, needleWidth * _needleAspectRatio);
    final needleOffset = centerDiameter / 2 + needleSize.height / 2 - needleSize.height * _needleOverlap;

    final centerDetails = RouletteCenterDetails(
      diameter: centerDiameter,
      scale: scale,
      enabled: widget.enabled,
      isSpinning: _isSpinning,
      isLoading: widget.isLoading,
    );

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 회전하는 판
          RotationTransition(
            turns: _rotation,
            child: RepaintBoundary(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RouletteFace(slotCount: slotCount, slotPainter: widget.slotPainter),
                  ),
                  if (showItems)
                    for (var i = 0; i < slotCount; i++)
                      _SlotLabel(
                        angle: i * 2 * math.pi / slotCount,
                        inset: size * widget.labelInset,
                        child: widget.itemBuilder(
                          context,
                          widget.items[i],
                          RouletteSlotDetails(index: i, count: slotCount, scale: scale),
                        ),
                      ),
                ],
              ),
            ),
          ),

          // 가운데 버튼
          Semantics(
            button: true,
            enabled: widget.enabled && !_isSpinning,
            child: GestureDetector(
              onTap: _onCenterTap,
              child: SizedBox.square(
                dimension: centerDiameter,
                child: widget.centerBuilder?.call(context, centerDetails) ??
                    DefaultCenterButton(details: centerDetails),
              ),
            ),
          ),

          // 고정 바늘 (버튼 위쪽에 걸치도록)
          IgnorePointer(
            child: Transform.translate(
              offset: Offset(0, -needleOffset),
              child: SizedBox.fromSize(
                size: needleSize,
                child: widget.needleBuilder?.call(context, needleSize) ?? const DefaultNeedle(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 칸 내용을 그 칸 방향으로 회전시켜 가장자리 쪽에 배치
class _SlotLabel extends StatelessWidget {
  const _SlotLabel({
    required this.angle,
    required this.inset,
    required this.child,
  });

  final double angle;
  final double inset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Transform.rotate(
        angle: angle,
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: inset),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 일정한 속도로 끝없이 움직이는 시뮬레이션
class _ConstantVelocitySimulation extends Simulation {
  _ConstantVelocitySimulation({required this.start, required this.velocity});

  final double start;
  final double velocity;

  @override
  double x(double time) => start + velocity * time;

  @override
  double dx(double time) => velocity;

  @override
  bool isDone(double time) => false;
}
