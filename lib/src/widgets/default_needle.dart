import 'package:flutter/widgets.dart';

/// 기본 바늘: 위쪽을 가리키는 핀 모양 (뾰족한 끝 위, 둥근 쪽 아래)
class DefaultNeedle extends StatelessWidget {
  const DefaultNeedle({
    super.key,
    this.color = const Color(0xFFFFFFFF),
    this.borderColor = const Color(0xFF161616),
  });

  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _NeedlePainter(color: color, borderColor: borderColor));
  }
}

class _NeedlePainter extends CustomPainter {
  const _NeedlePainter({required this.color, required this.borderColor});

  final Color color;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = w / 2;

    final path = Path()
      ..moveTo(r, 0) // 뾰족한 끝
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(0, h - r), radius: Radius.circular(r))
      ..close();

    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.12,
      );
  }

  @override
  bool shouldRepaint(_NeedlePainter oldDelegate) =>
      color != oldDelegate.color || borderColor != oldDelegate.borderColor;
}
