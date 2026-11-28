import 'package:flutter/widgets.dart';

import '../roulette_details.dart';

/// 기본 가운데 버튼: 검은 원 + START
///
/// 탭 처리는 RouletteWheel이 감싸서 하므로 여기서는 모양만 그린다.
class DefaultCenterButton extends StatelessWidget {
  const DefaultCenterButton({
    super.key,
    required this.details,
    this.label = 'START',
  });

  final RouletteCenterDetails details;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF161616),
        border: Border.all(color: const Color(0xFF3A3A3A), width: 4 * details.scale),
      ),
      child: Center(
        child: Text(
          label,
          maxLines: 1,
          style: TextStyle(
            color: const Color(0xFFFFFFFF),
            fontWeight: FontWeight.bold,
            fontSize: 14 * details.scale,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
