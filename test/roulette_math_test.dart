import 'dart:math';

import 'package:flutter_roulette/src/math/ease_out_curve.dart';
import 'package:flutter_roulette/src/math/roulette_math.dart';
import 'package:flutter_test/flutter_test.dart';

/// rotation일 때 바늘이 가리키는 칸 번호
int slotUnderNeedle(double rotation, int count) {
  final local = (-rotation) % 1;
  return ((local + 0.5 / count) * count).floor() % count;
}

/// rotation일 때 바늘과 가장 가까운 칸 중앙까지의 거리 (바퀴)
double distanceFromSlotCenter(double rotation, int count) {
  final slot = 1 / count;
  final local = (-rotation) % 1;
  final offset = local % slot;
  return min(offset, slot - offset);
}

void main() {
  group('landingTurn', () {
    test('모든 칸 수·칸 번호에서 정답 칸 안에 멈춘다', () {
      final random = Random(42);
      for (var count = 3; count <= 12; count++) {
        for (var index = 0; index < count; index++) {
          for (var i = 0; i < 200; i++) {
            final turn = RouletteMath.landingTurn(
              index: index,
              count: count,
              jitterRatio: 0.3,
              random: random,
            );
            expect(slotUnderNeedle(turn, count), index);
            expect(turn, inInclusiveRange(0, 1));
          }
        }
      }
    });

    test('흔들림은 칸 폭의 ±30%를 넘지 않는다', () {
      final random = Random(7);
      const count = 8;
      for (var i = 0; i < 1000; i++) {
        final turn = RouletteMath.landingTurn(
          index: i % count,
          count: count,
          jitterRatio: 0.3,
          random: random,
        );
        expect(distanceFromSlotCenter(turn, count), lessThanOrEqualTo(0.3 / count + 1e-12));
      }
    });
  });

  test('boundaryTurn은 칸 경계를 가리킨다', () {
    for (var count = 3; count <= 12; count++) {
      final turn = RouletteMath.boundaryTurn(count);
      expect(distanceFromSlotCenter(turn, count), closeTo(0.5 / count, 1e-12));
    }
  });

  group('stopRotation', () {
    test('최소 추가 바퀴 이상, +1바퀴 미만으로 돌고 목표 위치에 멈춘다', () {
      final random = Random(1);
      for (var i = 0; i < 1000; i++) {
        final current = random.nextDouble() * 50;
        final landing = random.nextDouble();
        final end = RouletteMath.stopRotation(
          current: current,
          landingTurn: landing,
          minExtraTurns: 1.5,
        );
        expect(end - current, greaterThanOrEqualTo(1.5));
        expect(end - current, lessThan(2.5));
        expect(end % 1, closeTo(landing, 1e-9));
      }
    });
  });

  group('decelerationDuration', () {
    test('감속 시작 속도가 등속 회전 속도와 같다', () {
      const curve = EaseOutCurve();
      const turnDuration = Duration(milliseconds: 600);
      const distance = 2.0;

      final duration = RouletteMath.decelerationDuration(
        distance: distance,
        turnDuration: turnDuration,
        initialSlope: curve.initialSlope,
      );

      final spinVelocity = 1 / (turnDuration.inMicroseconds / 1e6); // 바퀴/초
      const h = 1e-6;
      final decelStartVelocity =
          curve.transform(h) * distance / (h * duration.inMicroseconds / 1e6);

      expect(decelStartVelocity, closeTo(spinVelocity, spinVelocity * 1e-4));
    });

    test('기존 설정값(600ms, 1.5~2.5바퀴)이면 2.7~4.5초', () {
      Duration of(double d) => RouletteMath.decelerationDuration(
        distance: d,
        turnDuration: const Duration(milliseconds: 600),
        initialSlope: 3,
      );
      expect(of(1.5), const Duration(milliseconds: 2700));
      expect(of(2.5), const Duration(milliseconds: 4500));
    });
  });

  group('EaseOutCurve', () {
    test('0에서 시작해 1에서 끝나고, 시작 기울기가 power와 같다', () {
      for (final power in [3.0, 4.0, 5.0]) {
        final curve = EaseOutCurve(power: power);
        expect(curve.transform(0), 0);
        expect(curve.transform(1), 1);
        const h = 1e-7;
        expect(curve.transform(h) / h, closeTo(power, 1e-4));
      }
    });
  });

  group('matchIndex', () {
    test('같은 보상이 여러 칸이면 모두 선택될 수 있다', () {
      final random = Random(3);
      final items = ['A', 'B', 'A', 'C', 'A'];
      final picked = <int>{
        for (var i = 0; i < 300; i++)
          RouletteMath.matchIndex(
            items: items,
            result: 'A',
            equals: (a, b) => a == b,
            random: random,
          )!,
      };
      expect(picked, {0, 2, 4});
    });

    test('목록에 없으면 null', () {
      expect(
        RouletteMath.matchIndex(
          items: ['A', 'B'],
          result: 'Z',
          equals: (a, b) => a == b,
          random: Random(),
        ),
        isNull,
      );
    });

    test('equals로 비교 기준을 바꿀 수 있다 (== 미구현 엔티티 대응)', () {
      final items = [(id: 1, name: '포인트'), (id: 2, name: '쿠폰')];
      final index = RouletteMath.matchIndex(
        items: items,
        result: (id: 2, name: '다른 이름'),
        equals: (a, b) => a.id == b.id,
        random: Random(),
      );
      expect(index, 1);
    });
  });
}