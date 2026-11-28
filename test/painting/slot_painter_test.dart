import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_roulette/flutter_roulette.dart';
import 'package:flutter_roulette/src/painting/heart_petal_path.dart';
import 'package:flutter_roulette/src/painting/roulette_face.dart';
import 'package:flutter_test/flutter_test.dart';

/// 경로 위의 점들을 일정 간격으로 뽑는다
List<Offset> samplePoints(Path path, {double step = 0.25}) => [
  for (final metric in path.computeMetrics())
    for (var d = 0.0; d <= metric.length; d += step) metric.getTangentForOffset(d)!.position,
];

void main() {
  const radius = 100.0;
  const heart = HeartPetalSlotPainter();

  test('spreadRatio는 기존 코드의 0.5 / 0.7과 같다', () {
    expect(HeartPetalPath.spreadRatio, closeTo(0.5 / 0.7, 1e-12));
  });

  group('하트 꽃잎', () {
    for (var count = 3; count <= 12; count++) {
      final slot = RouletteSlotGeometry(index: 0, count: count, radius: radius);
      final points = samplePoints(heart.petalPath(slot));

      test('$count칸: 옆 칸을 침범하지 않는다', () {
        for (final p in points) {
          if (p.distance < 1e-3) continue; // 뾰족한 끝(원점)은 각도가 정의되지 않음
          final angle = math.atan2(p.dx, -p.dy).abs();
          expect(angle, lessThanOrEqualTo(slot.sweepAngle / 2 + 1e-4));
        }
      });

      test('$count칸: 판 밖으로 나가지 않는다', () {
        for (final p in points) {
          expect(p.distance, lessThanOrEqualTo(radius * (1 + 1e-3)));
        }
      });
    }

    test('5칸 이상은 기존 크기(반지름 × 0.9) 그대로', () {
      for (var count = 5; count <= 12; count++) {
        final slot = RouletteSlotGeometry(index: 0, count: count, radius: radius);
        final farthest = samplePoints(heart.petalPath(slot)).map((p) => p.distance).reduce(math.max);
        // 둥근 부분이 길이(90)보다 살짝 더 바깥까지 나오므로 90 이상이어야 축소되지 않은 것
        expect(farthest, greaterThan(radius * 0.9));
      }
    });

    test('2칸 이하는 예외 없이 부채꼴로 대체된다', () {
      for (final count in [1, 2]) {
        final slot = RouletteSlotGeometry(index: 0, count: count, radius: radius);
        expect(heart.petalPath(slot).getBounds().isEmpty, isFalse);
      }
    });
  });

  group('shouldRepaint', () {
    test('같은 설정이면 다시 그리지 않는다', () {
      expect(const HeartPetalSlotPainter().shouldRepaint(const HeartPetalSlotPainter()), isFalse);
      expect(
        HeartPetalSlotPainter(colors: [const Color(0xFF000000)])
            .shouldRepaint(HeartPetalSlotPainter(colors: [const Color(0xFF000000)])),
        isFalse,
      );
    });

    test('색이 바뀌면 다시 그린다', () {
      expect(
        const HeartPetalSlotPainter(colors: [Color(0xFF000000)]).shouldRepaint(const HeartPetalSlotPainter()),
        isTrue,
      );
    });

    test('모양 종류가 바뀌면 다시 그린다', () {
      const before = RouletteFacePainter(slotCount: 6, slotPainter: HeartPetalSlotPainter());
      const after = RouletteFacePainter(slotCount: 6, slotPainter: SectorSlotPainter());
      expect(after.shouldRepaint(before), isTrue);
    });
  });

  testWidgets('칸 수 1~12, 두 모양 모두 예외 없이 그려진다', (tester) async {
    for (final painter in const <RouletteSlotPainter>[HeartPetalSlotPainter(), SectorSlotPainter()]) {
      for (var count = 1; count <= 12; count++) {
        await tester.pumpWidget(
          Center(
            child: SizedBox.square(
              dimension: 300,
              child: RouletteFace(slotCount: count, slotPainter: painter),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    }
  });
}
