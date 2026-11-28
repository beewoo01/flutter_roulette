import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_roulette/flutter_roulette.dart';
import 'package:flutter_test/flutter_test.dart';

const _items = ['A', 'B', 'C', 'D'];

/// 기본 설정에서 결과가 온 뒤 멈출 때까지 충분한 시간 (최소 회전 1.5초 + 감속 최대 4.5초)
const _untilStopped = Duration(seconds: 10);

Widget _harness(RouletteWheel<String> wheel) => Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: wheel),
    );

RouletteWheel<String> _wheel({
  required Future<String?> Function() onSpinRequested,
  ValueChanged<RouletteOutcome<String>>? onCompleted,
  VoidCallback? onTapDisabled,
  void Function(Object, StackTrace)? onError,
  RouletteController<String>? controller,
  bool enabled = true,
  RouletteSpinConfig spinConfig = const RouletteSpinConfig(),
}) {
  return RouletteWheel<String>(
    items: _items,
    itemBuilder: (context, item, slot) => Text(item),
    onSpinRequested: onSpinRequested,
    onCompleted: onCompleted,
    onTapDisabled: onTapDisabled,
    onError: onError,
    controller: controller,
    enabled: enabled,
    spinConfig: spinConfig,
  );
}

/// 현재 판 회전값(바퀴)
double _rotationOf(WidgetTester tester) =>
    tester.widget<RotationTransition>(find.byType(RotationTransition)).turns.value;

/// 회전값 rotation일 때 바늘이 가리키는 칸 번호
int _slotUnderNeedle(double rotation, int count) {
  final local = (-rotation) % 1;
  return ((local + 0.5 / count) * count).floor() % count;
}

/// 바늘과 가장 가까운 칸 중앙까지 거리 (바퀴)
double _distanceFromSlotCenter(double rotation, int count) {
  final slot = 1 / count;
  final offset = ((-rotation) % 1) % slot;
  return offset < slot - offset ? offset : slot - offset;
}

void main() {
  testWidgets('START 탭 → 결과 칸에 멈추고 onCompleted 호출', (tester) async {
    final completer = Completer<String?>();
    var requests = 0;
    RouletteOutcome<String>? outcome;

    await tester.pumpWidget(_harness(_wheel(
      onSpinRequested: () {
        requests++;
        return completer.future;
      },
      onCompleted: (o) => outcome = o,
    )));

    await tester.tap(find.text('START'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('START')); // 회전 중 중복 탭
    expect(requests, 1);

    completer.complete('C');
    await tester.pump(_untilStopped);
    await tester.pump(_untilStopped);

    expect(outcome, isA<RouletteLanded<String>>().having((o) => o.index, 'index', 2));
    expect(_slotUnderNeedle(_rotationOf(tester), _items.length), 2);
  });

  testWidgets('예외가 나면 onError 호출, 실패로 칸 경계에 멈춤', (tester) async {
    Object? reportedError;
    RouletteOutcome<String>? outcome;

    await tester.pumpWidget(_harness(_wheel(
      onSpinRequested: () async => throw StateError('network'),
      onError: (error, _) => reportedError = error,
      onCompleted: (o) => outcome = o,
    )));

    await tester.tap(find.text('START'));
    await tester.pump(_untilStopped);
    await tester.pump(_untilStopped);

    expect(reportedError, isA<StateError>());
    expect(outcome, isA<RouletteFailed<String>>());
    expect(_distanceFromSlotCenter(_rotationOf(tester), _items.length), closeTo(0.5 / _items.length, 1e-9));
  });

  testWidgets('null 응답도 실패로 처리', (tester) async {
    RouletteOutcome<String>? outcome;

    await tester.pumpWidget(_harness(_wheel(
      onSpinRequested: () async => null,
      onCompleted: (o) => outcome = o,
    )));

    await tester.tap(find.text('START'));
    await tester.pump(_untilStopped);
    await tester.pump(_untilStopped);

    expect(outcome, isA<RouletteFailed<String>>().having((o) => o.error, 'error', isNull));
  });

  testWidgets('응답이 제한 시간을 넘으면 시간 초과 실패', (tester) async {
    RouletteOutcome<String>? outcome;

    await tester.pumpWidget(_harness(_wheel(
      onSpinRequested: () => Completer<String?>().future, // 영원히 응답 없음
      spinConfig: const RouletteSpinConfig(requestTimeout: Duration(seconds: 3)),
      onCompleted: (o) => outcome = o,
    )));

    await tester.tap(find.text('START'));
    await tester.pump(_untilStopped);
    await tester.pump(_untilStopped);

    expect(
      outcome,
      isA<RouletteFailed<String>>().having((o) => o.error, 'error', isA<TimeoutException>()),
    );
  });

  testWidgets('목록에 없는 결과는 RouletteUnmatched', (tester) async {
    RouletteOutcome<String>? outcome;

    await tester.pumpWidget(_harness(_wheel(
      onSpinRequested: () async => 'Z',
      onCompleted: (o) => outcome = o,
    )));

    await tester.tap(find.text('START'));
    await tester.pump(_untilStopped);
    await tester.pump(_untilStopped);

    expect(
      outcome,
      isA<RouletteUnmatched<String>>()
          .having((o) => o.result, 'result', 'Z')
          .having((o) => o.landedIndex, 'landedIndex', isNotNull),
    );
  });

  testWidgets('비활성 상태에서 탭하면 onTapDisabled만 호출', (tester) async {
    var requests = 0;
    var disabledTaps = 0;

    await tester.pumpWidget(_harness(_wheel(
      enabled: false,
      onSpinRequested: () async {
        requests++;
        return 'A';
      },
      onTapDisabled: () => disabledTaps++,
    )));

    await tester.tap(find.text('START'));
    await tester.pump();

    expect(disabledTaps, 1);
    expect(requests, 0);
  });

  testWidgets('컨트롤러로 바깥에서 돌릴 수 있다', (tester) async {
    final controller = RouletteController<String>();
    addTearDown(controller.dispose);

    await tester.pumpWidget(_harness(_wheel(
      controller: controller,
      onSpinRequested: () async => 'B',
    )));
    expect(controller.isAttached, isTrue);

    final future = controller.spin();
    await tester.pump();
    expect(controller.isSpinning, isTrue);

    await tester.pump(_untilStopped);
    await tester.pump(_untilStopped);

    expect(controller.isSpinning, isFalse);
    expect(await future, isA<RouletteLanded<String>>().having((o) => o.index, 'index', 1));
  });

  testWidgets('회전 중 위젯이 사라져도 예외 없이 null로 끝난다', (tester) async {
    final controller = RouletteController<String>();
    addTearDown(controller.dispose);
    final completer = Completer<String?>();

    await tester.pumpWidget(_harness(_wheel(
      controller: controller,
      onSpinRequested: () => completer.future,
    )));

    final future = controller.spin();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.pumpWidget(const SizedBox.shrink());
    completer.complete('A');
    await tester.pump(_untilStopped);

    expect(tester.takeException(), isNull);
    expect(controller.isAttached, isFalse);
    expect(await future, isNull);
  });
}
